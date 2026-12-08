<?php
require_once __DIR__ . '/Security.php';
$usersFile = __DIR__ . '/../Credentials/Users.json';
$loginFile = __DIR__ . '/../Credentials/Login.json';

function mr_redirect_login(string $message = ''): void {
    $url = '../Login/Login.php';
    if ($message !== '') $url .= '?error=' . rawurlencode($message);
    header('Location: ' . $url, true, 303);
    exit;
}
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405); exit('Method not allowed.');
}
mr_verify_csrf();

if (isset($_POST['Button2'])) {
    mr_require_admin();
    $username = trim((string)($_POST['username'] ?? ''));
    $password = (string)($_POST['password'] ?? '');
    if (!preg_match('/^[A-Za-z0-9_.-]{3,32}$/', $username) || strlen($password) < 12) {
        http_response_code(400); exit('Username must be 3-32 safe characters; password must be at least 12 characters.');
    }
    $data = mr_json_read_users($usersFile);
    if (mr_migrate_passwords($data)) mr_save_users($usersFile, $data);
    foreach ($data['Users'] as $user) {
        if (strcasecmp((string)($user['Username'] ?? ''), $username) === 0) {
            http_response_code(409); exit('Username already exists.');
        }
    }
    $data['Users'][] = [
        'Username' => $username,
        'Password' => password_hash($password, PASSWORD_DEFAULT),
        'Role' => 'user'
    ];
    if (!mr_save_users($usersFile, $data)) {
        http_response_code(500); exit('Could not save user database.');
    }
    header('Location: ../Database/New_User.php?created=1', true, 303);
    exit;
}

if (isset($_POST['Button'])) {
    $username = trim((string)($_POST['username'] ?? ''));
    $password = (string)($_POST['password'] ?? '');
    $data = mr_json_read_users($usersFile);
    $changed = mr_migrate_passwords($data);
    $valid = false;
    $role = 'user';
    foreach ($data['Users'] as $user) {
        if (isset($user['Username']) && hash_equals((string)$user['Username'], $username)) {
            $stored = (string)($user['Password'] ?? '');
            // Legacy plaintext is accepted once, then immediately re-hashed.
            if (password_verify($password, $stored)) {
                $valid = true; $role = (string)($user['Role'] ?? 'user');
            } elseif (!preg_match('/^\$2y\$|^\$argon2/i', $stored) && hash_equals($stored, $password)) {
                $valid = true; $role = (string)($user['Role'] ?? 'user');
                foreach ($data['Users'] as &$u) {
                    if (($u['Username'] ?? '') === $username) {
                        $u['Password'] = password_hash($password, PASSWORD_DEFAULT);
                        if (!isset($u['Role'])) $u['Role'] = 'admin';
                    }
                }
                unset($u); $changed = true;
            }
            break;
        }
    }
    if ($changed) mr_save_users($usersFile, $data);
    if (!$valid) mr_redirect_login('invalid');
    session_regenerate_id(true);
    $_SESSION['mr_user'] = ['username' => $username, 'role' => $role];
    $_SESSION['mr_csrf'] = bin2hex(random_bytes(32));
    header('Location: ../Database/Main.php', true, 303);
    exit;
}
http_response_code(400);
exit('Unknown action.');
?>
