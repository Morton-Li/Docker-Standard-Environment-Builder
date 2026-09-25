#!/usr/bin/env bash
set -euo pipefail

: "${EXPECTED_PHP_VERSION:?Set EXPECTED_PHP_VERSION}"
: "${EXPECTED_NODE_MAJOR:?Set EXPECTED_NODE_MAJOR}"
: "${EXPECTED_DEBIAN_MAJOR:?Set EXPECTED_DEBIAN_MAJOR}"

test "$(. /etc/os-release; printf '%s' "$VERSION_ID")" = "$EXPECTED_DEBIAN_MAJOR"
node -e 'if (process.versions.node.split(".")[0] !== process.env.EXPECTED_NODE_MAJOR) process.exit(1)'
php -r 'if (PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION !== getenv("EXPECTED_PHP_VERSION")) exit(1);'

for command in npm composer git unzip zip curl; do
    command -v "$command" >/dev/null
done

php -r '
$required = ["bcmath", "curl", "dom", "fileinfo", "intl", "mbstring", "mysqli", "pdo_mysql", "pdo_sqlite", "simplexml", "sqlite3", "xml", "xmlwriter", "zip", "pcntl"];
foreach ($required as $extension) {
    if (!extension_loaded($extension)) {
        fwrite(STDERR, "Missing PHP extension: $extension\n");
        exit(1);
    }
}
$db = new PDO("sqlite::memory:");
$db->exec("CREATE TABLE smoke_test (id INTEGER PRIMARY KEY)");
$db->exec("INSERT INTO smoke_test (id) VALUES (1)");
if ((int) $db->query("SELECT COUNT(*) FROM smoke_test")->fetchColumn() !== 1) exit(1);
'

composer --version
npm --version
printf 'Smoke test passed for %s on %s\n' "$(php -r 'echo PHP_VERSION;')" "$(uname -m)"
