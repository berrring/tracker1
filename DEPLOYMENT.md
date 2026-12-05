# SafeTrack Web on Vercel

The Git repository contains a production Flutter release in `public/`. Vercel serves that directory as-is. Android, iOS, Flutter source and Arduino firmware stay in Git and are outside the served directory.

## Import on an iPhone

1. Open [New Project on Vercel](https://vercel.com/new) in Safari and sign in.
2. Under **Import Git Repository**, select [berrring/tracker1](https://github.com/berrring/tracker1). Grant the Vercel GitHub integration access to this repository if it is missing from the list.
3. Import with these settings. The committed `vercel.json` supplies the build and routing settings.

| Setting | Value |
| --- | --- |
| Framework Preset | Other |
| Root Directory | Repository root, shown as `./` |
| Install Command | Override enabled, leave empty |
| Build Command | Override enabled, leave empty |
| Output Directory | `public` |
| Production Branch | `main` |
| Environment Variables | None |

4. Tap **Deploy**. Copy the URL from the finished deployment. Keep the GitHub connection enabled so pushes to `main` trigger production deployments.

Support for this import and static output configuration is documented by Vercel. [Configure a build](https://vercel.com/docs/builds/configure-a-build) · [Git deployments](https://vercel.com/docs/git)

## Regenerate the web release

Build on a development machine that has Flutter. The Git deployment path serves the checked-in `public/` bundle. For a CLI deployment, stage the verified release in an ignored directory and link that directory to the existing Vercel project.

```sh
flutter pub get
flutter gen-l10n
flutter build web --release --no-web-resources-cdn
python tools/prepare_public.py
python -m http.server 8394 --bind 127.0.0.1 --directory public
```

Visit `http://127.0.0.1:8394/`. To open hardware setup directly, use `/#/hardware`. Flutter keeps this route in the hash so browser reload retains it. Vercel serves existing assets first and rewrites extensionless paths to the app. Requests for missing files with extensions retain normal 404 behavior.

## Family account configuration

For an accounts-enabled build, create `build/supabase-client.local.json` with `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from the project's Connect panel. The client accepts a publishable key or legacy anonymous key. Keep secret and service-role keys outside Flutter. The local tracker preview works with these values omitted.

```sh
flutter build web --release --no-web-resources-cdn --dart-define-from-file=build/supabase-client.local.json
flutter build apk --release --dart-define-from-file=build/supabase-client.local.json
```

Apply the versioned migrations in `supabase/migrations/` in order to an isolated test project before connecting the build. The sample-tracker migration adds an owner-only action to provision one fictional tracker per family. The owner and approved members can read its sample status. The regular tracker screens continue to use local sample data.

In [Supabase Auth URL Configuration](https://supabase.com/dashboard/project/wbtugwsqvqjifblkkjmp/auth/url-configuration), set the Site URL to `https://tracker1-six.vercel.app` and allow these exact callback URLs:

- Web: `https://tracker1-six.vercel.app/?account=1`
- Android and iOS: `com.safetrack.family://account`
- For a web preview on another origin, allow that origin with `/?account=1`. Use a fixed port during local testing so the redirect and stored session use the same origin.

Enable email confirmation for the Email provider and use test inboxes dedicated to fictional accounts. Confirm signup, sign in, reload, create a family and add a sample tracker. Accept the in-app invitation from a second account and verify that it can read the sample but cannot invite or add trackers. Revoke membership as owner, then verify that the second account loses access. Open the reset email on the browser or device that requested it so the stored PKCE verifier is available. Confirm the link opens the password-change form, then verify sign out and sign in with the replacement password. Use an authorized SMTP test setup for email delivery.

For an authenticated CLI deployment, prepare an ignored directory such as `build/vercel-release`. Copy `vercel.json` into it and put the verified `build/web/` contents in its `public/` subdirectory. Then run these commands from that staging directory.

```sh
npx vercel whoami
npx vercel link --yes --scope berrrings-projects --project tracker1
npx vercel deploy --prod
```

If `whoami` reports missing credentials, use the Safari import above or authenticate locally with `npx vercel login`.

## After deployment

Open the Vercel URL and reload the app and `/#/hardware`. Check the four demo tabs on phone and desktop and verify that demo preferences survive reload in the same browser. Compare the deployed `main.dart.js` SHA-256 with the verified build to confirm the release is current. Device contact details are entered only at runtime and sent to the locally selected serial port. The USB workflow requires a compatible desktop browser or the local utility.

Supabase's Security Advisor reports whether leaked-password protection is enabled. The feature requires an eligible plan. Review it in the Supabase dashboard before enabling hosted access for real accounts. [Supabase password security](https://supabase.com/docs/guides/auth/password-security)
