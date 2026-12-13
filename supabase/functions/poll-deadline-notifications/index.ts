import { createClient } from "npm:@supabase/supabase-js@2";

type DueGroup = {
  id: string;
  name: string;
  invite_code: string;
};

type Participant = { user_id: string };
type PushToken = { token: string };
type FirebaseServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};
type PushResponse = {
  token: string;
  ok: boolean;
  status: number;
  code: string;
  message: string;
};

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const cronSecret = Deno.env.get("POLL_CRON_SECRET");
const firebaseServiceAccountJson = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "Method not allowed." }, { status: 405 });
  }
  if (!cronSecret || request.headers.get("x-poll-cron-secret") !== cronSecret) {
    return Response.json({ error: "Unauthorized." }, { status: 401 });
  }
  if (!supabaseUrl || !serviceRoleKey || !firebaseServiceAccountJson) {
    return Response.json(
      { error: "Server notification configuration is incomplete." },
      { status: 500 },
    );
  }

  try {
    const serviceAccount = JSON.parse(
      firebaseServiceAccountJson,
    ) as FirebaseServiceAccount;
    if (
      !serviceAccount.project_id ||
      !serviceAccount.client_email ||
      !serviceAccount.private_key
    ) {
      throw new Error(
        "Firebase service-account JSON is missing required fields.",
      );
    }

    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const staleClaimBefore = new Date(Date.now() - 15 * 60 * 1000)
      .toISOString();
    const { data: dueGroups, error: dueError } = await supabase
      .from("lunch_groups")
      .select("id, name, invite_code")
      .is("deadline_notification_sent_at", null)
      .or(
        `deadline_notification_claimed_at.is.null,deadline_notification_claimed_at.lt.${staleClaimBefore}`,
      )
      .lte("deadline", new Date().toISOString())
      .limit(100);
    if (dueError) throw dueError;

    const accessToken = dueGroups?.length
      ? await firebaseAccessToken(serviceAccount)
      : null;
    let completed = 0;
    for (const group of (dueGroups ?? []) as DueGroup[]) {
      const { data: claimed, error: claimError } = await supabase
        .from("lunch_groups")
        .update({ deadline_notification_claimed_at: new Date().toISOString() })
        .eq("id", group.id)
        .is("deadline_notification_sent_at", null)
        .or(
          `deadline_notification_claimed_at.is.null,deadline_notification_claimed_at.lt.${staleClaimBefore}`,
        )
        .select("id")
        .maybeSingle();
      if (claimError) throw claimError;
      if (!claimed) continue;

      try {
        const { data: participants, error: participantsError } = await supabase
          .from("lunch_participants")
          .select("user_id")
          .eq("group_id", group.id);
        if (participantsError) throw participantsError;
        const userIds = [
          ...new Set(
            ((participants ?? []) as Participant[]).map((participant) =>
              participant.user_id
            ),
          ),
        ];
        if (userIds.length > 0) {
          const notifications = userIds.map((userId) => ({
            user_id: userId,
            group_id: group.id,
            notification_type: "poll_closed",
            title: "Lunch poll closed",
            body: `Voting for ${group.name} has ended. Tap to see the results.`,
          }));
          const { error: insertError } = await supabase
            .from("lunch_notifications")
            .upsert(notifications, {
              onConflict: "user_id,group_id,notification_type",
              ignoreDuplicates: true,
            });
          if (insertError) throw insertError;

          const { data: pushTokens, error: tokenError } = await supabase
            .from("lunch_push_tokens")
            .select("token")
            .in("user_id", userIds);
          if (tokenError) throw tokenError;
          const tokens = [
            ...new Set(
              ((pushTokens ?? []) as PushToken[]).map((item) => item.token),
            ),
          ];

          for (let offset = 0; offset < tokens.length; offset += 50) {
            const batch = tokens.slice(offset, offset + 50);
            const responses = await Promise.all(
              batch.map((token) =>
                sendPushMessage(
                  token,
                  group,
                  serviceAccount.project_id,
                  accessToken!,
                )
              ),
            );
            const invalidTokens: string[] = [];
            const transientErrors: string[] = [];
            for (const response of responses) {
              if (response.ok) continue;
              if (response.code === "UNREGISTERED" || response.status === 404) {
                invalidTokens.push(response.token);
              } else {
                transientErrors.push(
                  `${response.code}: ${response.message}`,
                );
              }
            }
            if (invalidTokens.length > 0) {
              const { error: removeError } = await supabase
                .from("lunch_push_tokens")
                .delete()
                .in("token", invalidTokens);
              if (removeError) throw removeError;
            }
            if (transientErrors.length > 0) {
              throw new Error(transientErrors.join("; "));
            }
          }
        }

        const { error: completeError } = await supabase
          .from("lunch_groups")
          .update({
            deadline_notification_sent_at: new Date().toISOString(),
            deadline_notification_claimed_at: null,
          })
          .eq("id", group.id);
        if (completeError) throw completeError;
        completed += 1;
      } catch (error) {
        const { error: releaseError } = await supabase
          .from("lunch_groups")
          .update({ deadline_notification_claimed_at: null })
          .eq("id", group.id)
          .is("deadline_notification_sent_at", null);
        if (releaseError) {
          throw new Error(
            `${error}; failed to release poll notification claim: ${releaseError}`,
          );
        }
        throw error;
      }
    }

    return Response.json({ completed });
  } catch (error) {
    console.error("Poll deadline notification delivery failed:", error);
    return Response.json(
      {
        error: error instanceof Error
          ? error.message
          : "Notification delivery failed.",
      },
      { status: 500 },
    );
  }
});

async function firebaseAccessToken(
  serviceAccount: FirebaseServiceAccount,
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const base64Url = (value: string | Uint8Array) => {
    const bytes = typeof value === "string"
      ? new TextEncoder().encode(value)
      : value;
    return btoa(String.fromCharCode(...bytes))
      .replace(/=/g, "")
      .replace(/\+/g, "-")
      .replace(/\//g, "_");
  };
  const unsignedToken = [
    base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" })),
    base64Url(
      JSON.stringify({
        iss: serviceAccount.client_email,
        scope: "https://www.googleapis.com/auth/firebase.messaging",
        aud: "https://oauth2.googleapis.com/token",
        iat: now,
        exp: now + 3600,
      }),
    ),
  ].join(".");
  const privateKey = serviceAccount.private_key
    .replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");
  const keyBytes = Uint8Array.from(
    atob(privateKey),
    (character) => character.charCodeAt(0),
  );
  const signingKey = await crypto.subtle.importKey(
    "pkcs8",
    keyBytes,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      signingKey,
      new TextEncoder().encode(unsignedToken),
    ),
  );
  const assertion = `${unsignedToken}.${base64Url(signature)}`;
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const payload = (await response.json()) as {
    access_token?: string;
    error_description?: string;
  };
  if (!response.ok || !payload.access_token) {
    throw new Error(
      `Could not authorize FCM: ${
        payload.error_description ?? response.statusText
      }`,
    );
  }
  return payload.access_token;
}

async function sendPushMessage(
  token: string,
  group: DueGroup,
  projectId: string,
  accessToken: string,
): Promise<PushResponse> {
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title: "Lunch poll closed",
            body: `Voting for ${group.name} has ended. Tap to see the results.`,
          },
          data: {
            invite_code: group.invite_code,
            notification_type: "poll_closed",
          },
        },
      }),
    },
  );
  if (response.ok) {
    return {
      token,
      ok: true,
      status: response.status,
      code: "",
      message: "",
    };
  }

  const responseText = await response.text();
  let code = `HTTP_${response.status}`;
  let message = responseText;
  try {
    const payload = JSON.parse(responseText) as {
      error?: { status?: string; message?: string };
    };
    code = payload.error?.status ?? code;
    message = payload.error?.message ?? message;
  } catch {
    // Keep the response body as the failure detail when it is not JSON.
  }
  return { token, ok: false, status: response.status, code, message };
}
