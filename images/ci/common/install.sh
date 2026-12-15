#!/usr/bin/env bash
set -euo pipefail

# Keep the official Debian sources supplied by the Node image.
apt-get -o APT::Update::Error-Mode=any update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential ca-certificates curl gettext-base git jq openssh-client \
    pkg-config rsync unzip wget xz-utils zip "$@"

pnpm_version=$(cat /ci-common/pnpm-version)
npm install --global --no-fund --no-audit --registry=https://registry.npmjs.org \
    --cache=/tmp/ci-npm-cache "pnpm@$pnpm_version"
rm -rf /tmp/ci-npm-cache
test "$(pnpm --version)" = "$pnpm_version"
node --version
npm --version
