
<?php
/**
 * Mr.Holmes Security Layer
 * PHP 7.4+
 *
 * Include this file before any output.
 */

declare(strict_types=1);

// Hide errors from visitors.
ini_set('display_errors', '0');
ini_set('log_errors', '1');

// Security headers.
if (!headers_sent()) {
    header('X-Content-Type-Options: nosniff');
    header('X-Frame-Options: DENY');
    header('Referrer-Policy: strict-origin-when-cross-origin');
    header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
    header(
        "Content-Security-Policy: frame-ancestors 'none'; object-src 'none'; base-uri 'self'"
    );
}

// Session configuration.
if (session_status() !== PHP_SESSION_ACTIVE) {
    $https = isset($_SERVER['HTTPS'])
        && strtolower((string) $_SERVER['HTTPS']) !== 'off';

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '1');
    ini_set('session.use_trans_sid', '0');

    session_name('MRHOLMES_SESSION');

    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'secure' => $https,
        'httponly' => true,
        'samesite' => 'Lax'
    ]);

    session_start();
}

// Generate CSRF token.
if (empty($_SESSION['csrf_token'])) {
    $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
}

/**
 * Get CSRF token.
 */
function csrf_token(): string
{
    return $_SESSION['csrf_token'];
}

/**
 * Validate CSRF token.
 */
function csrf_validate(?string $token): bool
{
    return is_string($token)
        && isset($_SESSION['csrf_token'])
        && hash_equals($_SESSION['csrf_token'], $token);
}

/**
 * Escape HTML output.
 */
function h(?string $value): string
{
    return htmlspecialchars(
        $value ?? '',
        ENT_QUOTES | ENT_SUBSTITUTE,
        'UTF-8'
    );
}

/**
 * Require authenticated user.
 */
function require_login(): void
{
    if (empty($_SESSION['user_id'])) {
        http_response_code(401);
        exit('Authentication required.');
    }
}

/**
 * Secure login.
 */
function secure_login(int $userId): void
{
    session_regenerate_id(true);

    $_SESSION['user_id'] = $userId;
    $_SESSION['authenticated_at'] = time();
}

/**
 * Secure logout.
 */
function secure_logout(): void
{
    $_SESSION = [];

    if (ini_get('session.use_cookies')) {
        $params = session_get_cookie_params();

        setcookie(session_name(), '', [
            'expires' => time() - 42000,
            'path' => $params['path'],
            'domain' => $params['domain'],
            'secure' => $params['secure'],
            'httponly' => $params['httponly'],
            'samesite' => 'Lax'
        ]);
    }

    session_destroy();
}

/**
 * Validate POST requests with CSRF.
 */
function require_csrf(): void
{
    $token = $_POST['csrf_token'] ?? null;

    if (!csrf_validate(is_string($token) ? $token : null)) {
        http_response_code(403);
        exit('Invalid CSRF token.');
    }
}
