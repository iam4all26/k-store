# K-Store app - handoff
Repo: iam4all26/K-Store. Built by the K-Git workflow (never edit `.github/workflows/kgit_build.yml`). Package com.kainuwa.kstore (app_package.txt), name K-Store (app_name.txt). Icon: put YOUR icon at `assets/icon/app_icon.png` (the workflow uses it; it is not listed in pubspec on purpose).

## Server
Website: PHP + MySQL (separate project `kstore_php`). API: `https://store.kainuwa.africa/api/index.php?r=<route>`; JSON; header `X-Auth-Token: <token>`. Address is set in `assets/config/api_url.txt`.
Routes: ping, apps, app, comments, register, login, logout, me, change_password, delete_account, favorites, favorite, comment, comment_delete, feedback, admin_overview, admin_feedback, admin_feedback_resolve, admin_comments, admin_apps, admin_app, admin_app_save, admin_app_delete, admin_users, admin_user_role, admin_user_ban.
The server checks the role on every admin route. Hiding the Manage tab in the app is only a convenience.

## App layout
lib/main.dart, app/app.dart, config.dart, services/{api,session,update_checker}.dart, models/models.dart, theme/*, widgets/{common,ui}.dart,
screens/{splash,shell,store,app_detail,favorites,account,auth,feedback,admin_home}_screen.dart.
Only dependency: local plugin `packages/kstore_native` (saved settings, open link, app version). No pub.dev packages.

## Status
- Delivery 1 (this): store, app pages, favorites, comments, feedback, accounts, theme, update check. NOT compiled anywhere yet.
- Delivery 2 (done, not compiled): Manage tab (overview, feedback inbox, comments, apps editor, users and roles).
- Not planned yet: uploading APK/icons from the phone (use the web admin for files).

## Delivery 3 - mock-up restyle (phase 1)
Design source: the user's mock-up (dark navy + purple, orange/yellow accents, logo bag). Theme: system / light / dark (Profile -> Appearance).
Tabs: Home, Categories, Favorites, Profile (+ Manage for staff). Home = header, search, welcome banner, Popular Apps, Categories, Latest.
Logo = user's own image: assets/icon/app_icon.png (launcher icon, used by the workflow) and assets/images/logo.png (512 px, in-app).
Phase 2 (not built): Downloads tab (Android DownloadManager with progress) and Updates tab (installed vs store version; needs package name + version code per app on the server). Premium/VIP banner from the mock-up is NOT built (no premium feature exists). Notification bell not built.
