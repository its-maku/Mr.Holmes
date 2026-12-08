# Mr.Holmes security hardening patch

This patch changes the supplied source archive. It is not a guarantee of security.

## Applied in this patch
- Removed Firefox/User-Agent authorization bypass from all GUI/Database pages.
- Added PHP session cookies with HttpOnly, SameSite=Strict, strict mode and session ID regeneration on login.
- Added role-aware administrator checks; New_User.php and user creation require an authenticated admin.
- Migrates legacy plaintext user passwords to password_hash() on successful login and stores new passwords hashed.
- Adds CSRF token fields to database/login forms and validates tokens in credential and upload handlers.
- Replaced four upload handlers with authentication, CSRF, size limit, filename validation and canonical destination checks.
- Bound the GUI PHP development server to 127.0.0.1 only and use a managed subprocess; no longer kills unrelated php.exe processes.
- Added a token-protected, loopback-only file transfer server.
- Disabled automatic updater until a trusted upstream signing key is configured; this avoids silently installing unverified code.
- Fixed Install.cmd path and removed ExecutionPolicy Bypass.
- Removed the documented default Admin/Qwerty123 credentials and weak automatic update password.

## Important limitations / required manual work
1. HTTPS cannot be enabled by editing PHP alone. Put the GUI behind Apache/Nginx with a valid TLS certificate; do not expose PHP's development server to the Internet. This patch binds both the GUI development server and file transfer to 127.0.0.1; remote-device access is intentionally disabled.
2. SMTP password is still written to the legacy INI format because the original application expects it there. Restrict NTFS permissions on Configuration/Configuration.ini and rotate any password previously stored there. A future change should migrate SMTP secrets to Windows Credential Manager/environment variables.
3. Existing PHP pages contain many legacy output paths. This patch removes unsafe username interpolation from the credential handler, but a full contextual XSS audit of every PHP/JS output site still requires manual review.
4. Existing JavaScript upload callers must send `csrf_token` as a form field or `X-CSRF-Token` header. The database forms now render a hidden token; verify any custom AJAX upload flow.
5. The first legacy user is migrated to administrator role when its password is migrated. Review GUI/Credentials/Users.json before enabling network access.
6. Existing plaintext passwords should be considered compromised. Change them after migration.
7. Run on a test copy first. Back up `GUI/Credentials/Users.json`, reports, maps and graphs before upgrading.

## Deployment
- Keep the database disabled unless needed.
- Bind the web application to localhost or a trusted LAN only.
- Configure TLS at the web server/reverse proxy and redirect HTTP to HTTPS.
- Set filesystem ACLs so the web-server account can write only to required data folders.
- Run PHP 8.1+ and audit dependencies before exposing the application.
- The updater intentionally refuses to update until signed upstream releases/commits can be verified against a trusted key.
