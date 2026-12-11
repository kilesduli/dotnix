#!/usr/bin/env bash

set -euo pipefail

tarball=${1:-}
if [[ -z "$tarball" ]]; then
    echo "Usage: $0 <64gram-desktop-VERSION.tar.gz>"
    exit 1
fi

base=$(basename "$tarball" .tar.gz)
version=${base#64gram-desktop-}
TOPDIR=$(pwd)
WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

tar -xaf "$tarball" -C "$WORKDIR" \
    "$base/Telegram/ThirdParty/twidget" \
    "$base/Telegram/ThirdParty/widget-sandbox" \
    "$base/Telegram/ThirdParty/nova-safe"

pushd "$WORKDIR/$base/Telegram/ThirdParty/twidget/rust" >/dev/null
SOURCE_DATE_EPOCH=0 cargo vendor-filterer \
    --platform=x86_64-unknown-linux-gnu \
    --platform=aarch64-unknown-linux-gnu \
    --format=tar.gz \
    "$TOPDIR/twidget-vendor-$version.tar.gz"
popd >/dev/null

ls -lh "$TOPDIR/twidget-vendor-$version.tar.gz"
