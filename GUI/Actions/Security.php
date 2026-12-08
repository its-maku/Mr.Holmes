
<?php
/* Security hardening layer for Mr.Holmes.
 * Include before any output. PHP 7.4+ recommended.
 */

if (session_status() !== PHP_SESSION_ACTIVE) {
    $https = (
        !empty($_SERVER['HTTPS']) &&
        strtolower((string)$_SERVER['HTTPS']) !== 'off'
    );

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');

    session_name('MRHOLMESSESSID');
    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'secure' => $https,
        'httponly' => true,
        'samesite' => 'Strict'
    ]);

    session_start();
}

function mr_login_enabled(): bool {
    $path = __DIR__ . '/../Credentials/Login.json';

    if (!is_file($path)) {
        return true;
    }

    $data = json_decode((string)file_get_contents($path), true);

    return (($data['Database']['Status'] ?? 'Active') === 'Active');
}

function mr_is_authenticated(): bool {
    return isset($_SESSION['mr_user'])
        && is_array($_SESSION['mr_user'])
        && !empty($_SESSION['mr_user']['username']);
}

function mr_require_login(): void {
    if (mr_login_enabled() && !mr_is_authenticated()) {
        header('Location: ../Login/Login.php', true, 302);
        exit;
    }
}

/* Administrative actions always require an authenticated admin,
 * even when ordinary database login is disabled.
 */
function mr_require_admin(): void {
    if (
        !mr_is_authenticated() ||
        (($_SESSION['mr_user']['role'] ?? '') !== 'admin')
    ) {
        http_response_code(403);
        exit('Forbidden: administrator authentication required.');
    }
}

function mr_csrf_token(): string {
    if (empty($_SESSION['mr_csrf'])) {
        $_SESSION['mr_csrf'] = bin2hex(random_bytes(32));
    }

    return $_SESSION['mr_csrf'];
}

function mr_verify_csrf(): void {
    $sent = $_POST['csrf_token'] ?? ($_SERVER['HTTP_X_CSRF_TOKEN'] ?? '');

    if (
        !is_string($sent) ||
        empty($_SESSION['mr_csrf']) ||
        !hash_equals($_SESSION['mr_csrf'], $sent)
    ) {
        http_response_code(403);
        exit('Invalid CSRF token.');
    }
}

function mr_h($value): string {
    return htmlspecialchars(
        (string)$value,
        ENT_QUOTES | ENT_SUBSTITUTE,
        'UTF-8'
    );
}

function mr_json_read_users(string $path): array {
    if (!is_file($path)) {
        return ['Users' => []];
    }

    $contents = file_get_contents($path);
    if ($contents === false) {
        return ['Users' => []];
    }

    $data = json_decode($contents, true);

    return (
        is_array($data) &&
        isset($data['Users']) &&
        is_array($data['Users'])
    ) ? $data : ['Users' => []];
}

/* Migrate legacy plaintext passwords.
 * Only the first legacy account receives the admin role.
 */
function mr_migrate_passwords(array &$data): bool {
    $changed = false;

    if (!isset($data['Users']) || !is_array($data['Users'])) {
        return false;
    }

    foreach ($data['Users'] as $index => &$user) {
        if (!is_array($user)) {
            continue;
        }

        if (isset($user['Password'])) {
            $password = (string)$user['Password'];

            if (
                !preg_match('/^\$2y\$|^\$argon2/i', $password)
            ) {
                $user['Password'] = password_hash(
                    $password,
                    PASSWORD_DEFAULT
                );
                $changed = true;
            }
        }

        if (!isset($user['Role'])) {
            $user['Role'] = ($index === 0) ? 'admin' : 'user';
            $changed = true;
        }
    }

    unset($user);

    return $changed;
}

function mr_save_users(string $path, array $data): bool {
    $json = json_encode(
        $data,
        JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES
    );

    if ($json === false) {
        return false;
    }

    $tmp = $path . '.tmp';

    if (file_put_contents($tmp, $json, LOCK_EX) === false) {
        return false;
    }

    @chmod($tmp, 0600);

    if (!rename($tmp, $path)) {
        @unlink($tmp);
        return false;
    }

    @chmod($path, 0600);

    return true;
}
