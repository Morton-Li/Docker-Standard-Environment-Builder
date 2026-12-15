#!/usr/bin/env bash
set -euo pipefail

# Both images mount this directory for one build step. Extra arguments are
# runtime-specific Debian packages, installed with the same mirror policy.
sources=/etc/apt/sources.list.d/debian.sources
cp "$sources" /tmp/debian.sources

install_packages() {
    apt-get -o APT::Update::Error-Mode=any update &&
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
            build-essential ca-certificates curl gettext-base git jq openssh-client \
            pkg-config rsync unzip wget xz-utils zip "$@"
}
install_from_mirror() {
    local mirror=$1
    shift
    sed -E "s|https?://deb[.]debian[.]org/debian|https://$mirror/debian|g" \
        /tmp/debian.sources > "$sources" && install_packages "$@"
}
if ! install_from_mirror mirrors.ustc.edu.cn "$@" && ! install_from_mirror mirrors.aliyun.com "$@"; then
    cp /tmp/debian.sources "$sources"
    install_packages "$@"
fi
rm -f /tmp/debian.sources

pnpm_version=$(cat /ci-common/pnpm-version)
install_pnpm() {
    npm install --global --no-fund --no-audit --fetch-retries=1 --registry="$1" \
        --cache=/tmp/ci-npm-cache "pnpm@$pnpm_version"
}
install_pnpm https://registry.npmmirror.com || install_pnpm https://registry.npmjs.org
rm -rf /tmp/ci-npm-cache
test "$(pnpm --version)" = "$pnpm_version"
node --version
npm --version
