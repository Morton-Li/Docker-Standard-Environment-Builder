#!/usr/bin/env bash
set -euo pipefail

grep -Fxq 'URIs: https://packages.sury.org/php/' /etc/apt/sources.list.d/php.sources
grep -Fxq 'Suites: trixie' /etc/apt/sources.list.d/php.sources

php <<'PHP'
<?php
function fail(string $message): never {
    file_put_contents("php://stderr", $message . "\n");
    exit(1);
}
if (PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION !== getenv("EXPECTED_RUNTIME_VERSION")) fail("Unexpected PHP version");
$required = [
    "bcmath", "curl", "dom", "exif", "fileinfo", "gd", "gmp", "iconv",
    "intl", "json", "libxml", "mbstring", "mysqli", "openssl", "pcntl",
    "pdo_mysql", "pdo_pgsql", "pdo_sqlite", "pgsql", "posix", "redis",
    "simplexml", "soap", "sockets", "sodium", "sqlite3", "xml", "xmlwriter", "zip",
];
foreach ($required as $extension) {
    if (!extension_loaded($extension)) fail("Missing PHP extension: $extension");
}

$capabilities = gd_info();
foreach (["PNG Support", "JPEG Support", "WebP Support", "FreeType Support"] as $format) {
    if (empty($capabilities[$format])) fail("Missing GD capability: $format");
}
$image = imagecreatetruecolor(2, 2);
if ($image === false) fail("GD could not create an image");
foreach (["imagepng", "imagejpeg", "imagewebp"] as $encoder) {
    ob_start();
    $encoded = $encoder($image);
    $bytes = ob_get_clean();
    $decoded = is_string($bytes) && $bytes !== "" ? imagecreatefromstring($bytes) : false;
    if (!$encoded || $decoded === false) fail("GD image round trip failed: $encoder");
    if (imagesx($decoded) !== 2 || imagesy($decoded) !== 2) fail("GD image dimensions changed: $encoder");
    unset($decoded);
}
unset($image);

foreach (["mysql", "pgsql", "sqlite"] as $driver) {
    if (!in_array($driver, PDO::getAvailableDrivers(), true)) fail("Missing PDO driver: $driver");
}
$db = new PDO("sqlite::memory:");
$db->exec("CREATE TABLE smoke_test (id INTEGER PRIMARY KEY)");
$db->exec("INSERT INTO smoke_test (id) VALUES (1)");
if ((int) $db->query("SELECT COUNT(*) FROM smoke_test")->fetchColumn() !== 1) fail("SQLite round trip failed");

if (gmp_strval(gmp_add("18446744073709551616", "1")) !== "18446744073709551617") fail("GMP large integer calculation failed");
$keypair = sodium_crypto_sign_keypair();
$signature = sodium_crypto_sign_detached("ci-smoke", sodium_crypto_sign_secretkey($keypair));
if (!sodium_crypto_sign_verify_detached($signature, "ci-smoke", sodium_crypto_sign_publickey($keypair))) fail("Sodium Ed25519 signature verification failed");
PHP

composer --version
printf 'Smoke test passed for %s on %s\n' "$(php -r 'echo PHP_VERSION;')" "$(uname -m)"
