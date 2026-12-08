<?php
require_once __DIR__ . '/Security.php';
mr_require_login();
if ($_SERVER['REQUEST_METHOD'] !== 'POST') { http_response_code(405); exit('Method not allowed'); }
mr_verify_csrf();
if (!isset($_FILES['upFile']) || $_FILES['upFile']['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($_FILES['upFile']['tmp_name'])) {
    http_response_code(400); exit('Invalid upload');
}
$base = realpath(__DIR__ . '/../Graphs');
if ($base === false) { http_response_code(500); exit('Upload directory missing'); }
$tempFile = __DIR__ . '/../Graphs/TempEncode.txt';
$raw = is_file($tempFile) ? trim((string)file_get_contents($tempFile)) : '';
if ($raw === '' || strpos($raw, "\0") !== false) { http_response_code(400); exit('Invalid destination'); }
$raw = str_replace('\\', '/', $raw);
$targetName = basename($raw);
$parent = realpath(dirname($raw));
if ($parent === false || !str_starts_with($parent . DIRECTORY_SEPARATOR, $base . DIRECTORY_SEPARATOR)) {
    http_response_code(400); exit('Destination outside allowed directory');
}
if ($targetName === '.' || $targetName === '..' || !preg_match('/^[A-Za-z0-9_. -]{1,120}$/', $targetName)) {
    http_response_code(400); exit('Invalid filename');
}
$target = $parent . DIRECTORY_SEPARATOR . $targetName;
if (is_link($target) || is_dir($target)) { http_response_code(400); exit('Invalid target'); }
if (($_FILES['upFile']['size'] ?? 0) > 10 * 1024 * 1024) { http_response_code(413); exit('File too large (10 MB max)'); }
if (!move_uploaded_file($_FILES['upFile']['tmp_name'], $target)) { http_response_code(500); exit('Upload failed'); }
@chmod($target, 0600);
echo 'OK';
?>