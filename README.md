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
  tied to the authenticated user ID, so changing the display name cannot create
  another vote.
- PostgreSQL stores groups, restaurants, votes, poll deadlines, and in-app
  notifications. Group creation and vote changes are transactional database
  functions; one vote per account/group is enforced by a primary key.
- Row Level Security is enabled for every table. The client cannot query or
  mutate tables directly; authenticated clients can execute only the narrow
  functions used by the app. Group lookup returns vote totals, not voter names
  or email addresses.
- Invite codes are 10 hexadecimal characters. Anyone who has a code can view its
  options and aggregate results, so share codes only with the intended group.

The forward migrations are
[`supabase/migrations/20261213000000_lunch_groups.sql`](supabase/migrations/20261213000000_lunch_groups.sql)
and
[`supabase/migrations/20261214000000_lunch_roulette_v2.sql`](supabase/migrations/20261214000000_lunch_roulette_v2.sql).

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
- The app requests notification permission on Android and iOS. To enable push,
  create a Firebase project, add an Android app with package ID
  `com.example.lunch_roulette` and an iOS app with bundle ID
  `com.example.lunchRoulette`, then run `flutterfire configure` from the
  repository root and select the platforms you build (currently Android, iOS,
  macOS, web, and Windows). This generates the native app
  configuration and `lib/firebase_options.dart`; the app initializes Firebase
  from those options at startup on supported platforms. If your production app
  uses different application IDs, update them in the Flutter platform projects
  and register those exact IDs in Firebase instead. Push setup is optional for
  local/web use; in-app notifications are available on every platform. Without
  Firebase app configuration, push is skipped and the app continues to work
  with in-app notifications.
- On macOS, if FlutterFire fails with `cannot load such file -- xcodeproj`, run
  `gem install --user-install xcodeproj` and rerun `flutterfire configure`.
- For iOS push delivery, also enable the Push Notifications and Background
  Modes capabilities for the Runner target in Xcode, and upload an APNs
  authentication key in Firebase Console under Project settings > Cloud
  Messaging. Without APNs credentials, Firebase app initialization may work but
  iOS push messages will not be delivered.
- Deploy the deadline sender after Firebase has been configured:

  ```sh
  supabase functions deploy poll-deadline-notifications
  supabase secrets set --env-file path/to/private-function-secrets.env
  ```

  The private env file must define `POLL_CRON_SECRET` as a long random value
  and `FIREBASE_SERVICE_ACCOUNT` as the complete Firebase service-account JSON.
  Keep the file outside the repository and delete it securely after deployment.
  The service-account JSON is a server secret; never add it to the Flutter app
  or repository. Enable the Supabase `pg_cron`, `pg_net`, and Vault extensions.
  Store the same random cron secret in Vault as `poll_cron_secret`, then create
  a Supabase Cron job that runs every minute and invokes the function:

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

  The database closes voting at the deadline itself. The scheduled job checks
  for closed polls every minute, writes each participant's in-app notification,
  and sends Android/iOS push messages. The sender retries failed delivery and
  reports misconfiguration in its function logs.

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
