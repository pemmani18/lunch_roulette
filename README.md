# Lunch Roulette

A Flutter app for helping a group decide where to eat. Restaurant options have
a name, a short description, and an optional picture. A group poll has a
deadline; participants can change their vote until it closes and view results
from their participated-poll history. Supabase provides email/password
authentication, shared poll storage, and the in-app notification center.

## Backend architecture

- Flutter UI depends on the `GroupRepository` interface. `SupabaseGroupRepository`
  is the production implementation; `MockGroupStore` keeps widget/unit tests local.
- Supabase Auth identifies each account. A user's vote is unique per group and
  tied to the authenticated user ID. Recasting updates the same poll-specific
  vote ID, so changing a display name cannot create another vote.
- PostgreSQL stores groups, restaurants, votes, poll deadlines, and in-app
  notifications. Group creation, poll edits, and vote changes are transactional
  database functions; one vote per account/group is enforced by a primary key.
- The app includes versioned privacy, terms, community, user-content,
  acceptable-use, safety, copyright, children/age, account/data deletion,
  tracking, accessibility, and payments notices. Account creation
  requires an unchecked-by-default consent checkbox; accepted versions are
  recorded per account and updated policies must be accepted before continued
  use. Keep the document versions in `LegalPolicies` aligned with the policy
  version rows in the Supabase migration.
- Row Level Security is enabled for every table. The client cannot query or
  mutate tables directly; authenticated clients can execute only the narrow
  functions used by the app. Group lookup returns vote totals, not voter names
  or email addresses.
- Invite codes are 10 hexadecimal characters. Anyone who has a code can view its
  options and aggregate results, so share codes only with the intended group.

The forward migrations are
[`supabase/migrations/20261213000000_lunch_groups.sql`](supabase/migrations/20261213000000_lunch_groups.sql),
[`supabase/migrations/20261214000000_lunch_roulette_v2.sql`](supabase/migrations/20261214000000_lunch_roulette_v2.sql),
[`supabase/migrations/20261214000100_remove_push_notification_support.sql`](supabase/migrations/20261214000100_remove_push_notification_support.sql),
[`supabase/migrations/20261215000000_policies_and_poll_management.sql`](supabase/migrations/20261215000000_policies_and_poll_management.sql).

Before deploying the app, apply all pending migrations with `supabase db push`.
The policy copy identifies Anjaneyulu (Sai) Pemmani, uses
`pemmani18@gmail.com` for privacy/support requests, and names India / Andhra
Pradesh as the intended jurisdiction. The minimum age and age-verification
approach remain undecided; have the policy wording reviewed and settle those
requirements before public release.

The interface follows [`docs/design.md`](docs/design.md), adapted as a dark
blue aurora theme for Lunch Roulette. The local lunch-bowl image is from
[Unsplash](https://images.unsplash.com/photo-1546069901-ba9599a7e63c).

## Configure Supabase

1. Create a Supabase project, enable **Email** authentication, and require email
   confirmation so account-based vote identities are verified. The app asks
   users to confirm before signing in.
2. Link this repository to that project and apply the migration:

   ```sh
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase db push
   ```

   The v2 migration creates the public `restaurant-images` Storage bucket. Poll
   creators upload JPG, PNG, or WebP images (up to 5 MB); only the uploader can
   create or remove objects in their own storage folder.

3. The app includes this project's public URL and publishable key as defaults,
   so local and hosted builds work without hosting-specific build variables.
   These client values are public by design; database safety comes from RLS and
   the restricted database functions. Never put a `service_role` or other
   secret in the Flutter app. For local overrides, `.supabase.env.json` is
   git-ignored:

   ```sh
   flutter run
   flutter build web
   ```

To override the defaults, pass `--dart-define-from-file=.supabase.env.json` to
either command. The publishable key is not a substitute for database policies.

## Account and poll setup

- Configure the Supabase Auth **Site URL** and allowed redirect URLs for the
  hosted web app and any app deep-link URLs used by your mobile builds. Password
  recovery sends an email through Supabase Auth and displays the new-password
  form when the recovery link returns to the app.
- Deadline notifications are in-app only. Deploy the notification processor:

  ```sh
  supabase functions deploy poll-deadline-notifications
  ```

  Set a long random secret for the function with
  `supabase secrets set POLL_CRON_SECRET=YOUR_RANDOM_SECRET`. Enable the
  Supabase `pg_cron`, `pg_net`, and Vault extensions. Store the same value in
  Vault as `poll_cron_secret`, then schedule the function every minute:

  ```sql
  select cron.schedule(
    'lunch-poll-deadline-notifications',
    '* * * * *',
    $job$
      select net.http_post(
        url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/poll-deadline-notifications',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'x-poll-cron-secret', (
            select decrypted_secret
            from vault.decrypted_secrets
            where name = 'poll_cron_secret'
          )
        ),
        body := '{}'::jsonb
      );
    $job$
  );
  ```

  Create the Vault secret with the same value configured as
  `POLL_CRON_SECRET`, using the Supabase SQL editor:

  ```sql
  select vault.create_secret('YOUR_RANDOM_SECRET', 'poll_cron_secret');
  ```

  The database closes voting at each deadline. The scheduled job writes an
  in-app notification for every poll participant; no Firebase configuration,
  device permission, or push service is needed.

## Run and test

```sh
flutter pub get
flutter test
flutter analyze
```

## Vercel deployment

VS Code can connect to Vercel through the workspace MCP server configured in
[`.vscode/mcp.json`](.vscode/mcp.json). Start the Vercel server from VS Code's
MCP server controls and complete the Vercel sign-in prompt.

The `lunch-roulette` Vercel project is configured for Flutter web in
[`vercel.json`](vercel.json). Add a Vercel access token as the GitHub Actions
repository secret `VERCEL_TOKEN`. The project and team IDs are already set in
the workflow. GitHub Actions validates pull requests and pushes to `main`;
same-repository pull requests also receive Vercel preview deployments, and
pushes to `main` deploy to production. Fork pull requests run validation only.
The workflow uses Flutter 3.50.3 to match the project's Dart SDK constraint.
