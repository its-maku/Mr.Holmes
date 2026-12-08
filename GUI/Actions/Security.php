<?php
/* Security hardening layer for Mr.Holmes.
 * Include before any output. PHP 7.4+ recommended.
 */
if (session_status() !== PHP_SESSION_ACTIVE) {
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off');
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
    $p = __DIR__ . '/../Credentials/Login.json';
    if (!is_file($p)) return true; // fail closed
    $d = json_decode((string)file_get_contents($p), true);
    return (($d['Database']['Status'] ?? 'Active') === 'Active');
}
function mr_is_authenticated(): bool {
    return isset($_SESSION['mr_user']) && is_array($_SESSION['mr_user'])
        && !empty($_SESSION['mr_user']['username']);
}
function mr_require_login(): void {
    if (mr_login_enabled() && !mr_is_authenticated()) {
        header('Location: ../Login/Login.php', true, 302);
        exit;
    }
}
function mr_require_admin(): void {
    mr_require_login();
    if (mr_login_enabled() && (($_SESSION['mr_user']['role'] ?? '') !== 'admin')) {
        http_response_code(403);
        exit('Forbidden: administrator role required.');
    }
}
function mr_csrf_token(): string {
    if (empty($_SESSION['mr_csrf'])) $_SESSION['mr_csrf'] = bin2hex(random_bytes(32));
    return $_SESSION['mr_csrf'];
}
function mr_verify_csrf(): void {
    $sent = $_POST['csrf_token'] ?? ($_SERVER['HTTP_X_CSRF_TOKEN'] ?? '');
    if (!is_string($sent) || empty($_SESSION['mr_csrf']) || !hash_equals($_SESSION['mr_csrf'], $sent)) {
        http_response_code(403);
        exit('Invalid CSRF token.');
    }
}
function mr_h($value): string {
    return htmlspecialchars((string)$value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}
function mr_json_read_users(string $path): array {
    if (!is_file($path)) return ['Users' => []];
    $data = json_decode((string)file_get_contents($path), true);
    return (is_array($data) && isset($data['Users']) && is_array($data['Users']))
        ? $data : ['Users' => []];
}
function mr_migrate_passwords(array &$data): bool {
    $changed = false;
    foreach ($data['Users'] as &$user) {
        if (!isset($user['Password'])) continue;
        $pw = (string)$user['Password'];
        if (!preg_match('/^\$2y\$|^\$argon2/i', $pw)) {
            $user['Password'] = password_hash($pw, PASSWORD_DEFAULT);
            $changed = true;
        }
        if (!isset($user['Role'])) {
            $user['Role'] = empty($data['Users'][0]['Role']) && $user === $data['Users'][0] ? 'admin' : 'user';
            $changed = true;
        }
    }
    unset($user);
    return $changed;
}
function mr_save_users(string $path, array $data): bool {
    $json = json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);
    if ($json === false) return false;
    $tmp = $path . '.tmp';
    if (file_put_contents($tmp, $json, LOCK_EX) === false) return false;
    @chmod($tmp, 0600);
    return rename($tmp, $path);
}
