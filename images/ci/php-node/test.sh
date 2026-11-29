#!/usr/bin/env bash
set -euo pipefail

: "${EXPECTED_PHP_VERSION:?Set EXPECTED_PHP_VERSION}"
: "${EXPECTED_NODE_MAJOR:?Set EXPECTED_NODE_MAJOR}"
: "${EXPECTED_DEBIAN_MAJOR:?Set EXPECTED_DEBIAN_MAJOR}"

test "$(. /etc/os-release; printf '%s' "$VERSION_ID")" = "$EXPECTED_DEBIAN_MAJOR"
node -e 'if (process.versions.node.split(".")[0] !== process.env.EXPECTED_NODE_MAJOR) process.exit(1)'
php -r 'if (PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION !== getenv("EXPECTED_PHP_VERSION")) exit(1);'

for command in npm composer git unzip zip curl jq envsubst rsync; do
    if ! command -v "$command" >/dev/null; then
        printf 'Missing command: %s\n' "$command" >&2
        exit 1
    fi
done

test "$(printf '{"ready":true}' | jq -r '.ready')" = true
test "$(printf '%s' '${CI_SMOKE_VALUE}' | CI_SMOKE_VALUE=ready envsubst)" = ready

php -r '
function fail(string $message): never {
    fwrite(STDERR, $message . "\n");
    exit(1);
}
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
'

composer --version
npm --version
printf 'Smoke test passed for %s on %s\n' "$(php -r 'echo PHP_VERSION;')" "$(uname -m)"
