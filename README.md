# FOP Newsroom

Staff app for FOP Radio: **reporters** write and submit stories (with a free AI
writer), **editors** review and publish for their desks, **DJs** manage the splash
pop-ups and news ticker. Android, iOS and PWA from one Flutter codebase.

Staff sign in with their **staff number and PIN** (set by the admin in the CMS
`staff` collection). The app talks only to the newsroom gateway
(`https://newsroom.fopradios.top`), which enforces every permission. Nothing
secret is built into the app.

## Builds (GitHub Actions)

Every push to `main`:
- **Android**: Actions → latest run → artifact `android-apk`:
  - `fop-newsroom-universal.apk`: works on every phone (share this one)
  - `fop-newsroom-arm64-v8a.apk` etc.: smaller, per phone type
- **PWA**: deployed to GitHub Pages: `https://<org>.github.io/<repo>/`

iOS: Actions → Build & Deploy → Run workflow → tick *Build iOS* (unsigned).

### Repository variables (Settings → Secrets and variables → Actions → Variables)

| Variable | Value |
|---|---|
| `NEWSROOM_API` | `https://newsroom.fopradios.top` |
| `CMS_BASE_URL` | `https://cms.fopradios.top` |
| `APP_ORG` | `org.fopradio` (optional) |

Settings → Pages → Source: **GitHub Actions**.

The gateway's `NEWSROOM_CORS_ORIGINS` must contain the PWA origin
(`https://fop-radio.github.io`).

## Layout

```
lib/
  main.dart            app + sign-in gate
  api.dart             gateway client
  models.dart          Staff, Article, Note, SplashItem, TickerItem…
  providers.dart       session (token kept on the device), lists
  screens/
    login_screen.dart
    home_shell.dart    tabs by role
    story_list.dart    My stories / Review / My desks
    story_screen.dart  write, edit, review, publish, send back, notes
    ai_writer_screen.dart
    splash_admin_screen.dart, ticker_admin_screen.dart   (DJs)
    account_screen.dart  change PIN, sign out
scripts/               icon (station logo + NEWSROOM band), signing
```
