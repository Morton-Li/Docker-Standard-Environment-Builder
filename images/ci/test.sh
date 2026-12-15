#!/usr/bin/env bash
set -euo pipefail

: "${EXPECTED_RUNTIME_VERSION:?Set EXPECTED_RUNTIME_VERSION}"
: "${EXPECTED_NODE_MAJOR:?Set EXPECTED_NODE_MAJOR}"
: "${EXPECTED_DEBIAN_MAJOR:?Set EXPECTED_DEBIAN_MAJOR}"

test "$PWD" = /workspace
test "$CI" = true
test "$(sed -n 's/^VERSION_ID=//p' /etc/os-release | tr -d '"')" = "$EXPECTED_DEBIAN_MAJOR"
test "$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release | tr -d '"')" = trixie
grep -Eq '^URIs: https?://deb\.debian\.org/debian/?$' /etc/apt/sources.list.d/debian.sources
test "$(npm config get registry)" = https://registry.npmjs.org/
node -e 'if (process.versions.node.split(".")[0] !== process.env.EXPECTED_NODE_MAJOR) process.exit(1)'
for tool in npm npx pnpm git ssh curl wget unzip zip xz jq envsubst rsync gcc g++ make pkg-config; do
    command -v "$tool" >/dev/null || { echo "Missing command: $tool" >&2; exit 1; }
done
test -s /etc/ssl/certs/ca-certificates.crt
test "$(pnpm --version)" = "$(cat /ci/common/pnpm-version)"
test "$(printf '{"ready":true}' | jq -r '.ready')" = true
test "$(printf '%s' "\${CI_SMOKE_VALUE}" | CI_SMOKE_VALUE=ready envsubst)" = ready

# Each manager installs a real local dependency from its own lockfile.
for manager in npm pnpm; do
    (
        cd "$(mktemp -d)"
        mkdir dep
        echo '{"name":"smoke-dep","version":"1.0.0"}' > dep/package.json
        echo 'module.exports = "ok"' > dep/index.js
        echo '{"name":"smoke","scripts":{"build":"node build.js"},"dependencies":{"smoke-dep":"file:./dep"}}' > package.json
        echo 'require("node:assert").strictEqual(require("smoke-dep"), "ok")' > build.js
        if [ "$manager" = npm ]; then
            npm install --package-lock-only --offline --no-fund --no-audit
            npm ci --offline --no-fund --no-audit
        else
            pnpm install --lockfile-only --no-frozen-lockfile --offline
            pnpm install --frozen-lockfile --offline
        fi
        "$manager" run build
    )
done

printf 'Node %s, npm %s, pnpm %s\n' "$(node --version)" "$(npm --version)" "$(pnpm --version)"
bash "/ci/$1/test.sh"
