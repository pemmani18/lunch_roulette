import { createClient } from "npm:@supabase/supabase-js@2";

type DueGroup = {
  id: string;
  name: string;
};

type Participant = { user_id: string };

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const cronSecret = Deno.env.get("POLL_CRON_SECRET");

Deno.serve(async (request: Request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "Method not allowed." }, { status: 405 });
  }
  if (!cronSecret || request.headers.get("x-poll-cron-secret") !== cronSecret) {
    return Response.json({ error: "Unauthorized." }, { status: 401 });
  }
  if (!supabaseUrl || !serviceRoleKey) {
    return Response.json(
      { error: "Server notification configuration is incomplete." },
      { status: 500 },
    );
  }

  try {
    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const staleClaimBefore = new Date(Date.now() - 15 * 60 * 1000)
      .toISOString();
    const { data: dueGroups, error: dueError } = await supabase
      .from("lunch_groups")
      .select("id, name")
      .is("deadline_notification_sent_at", null)
      .or(
        `deadline_notification_claimed_at.is.null,deadline_notification_claimed_at.lt.${staleClaimBefore}`,
      )
      .lte("deadline", new Date().toISOString())
      .limit(100);
    if (dueError) throw dueError;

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
