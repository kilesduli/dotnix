#!/usr/bin/env bash

set -euo pipefail

name=tdesktop-rust
version=${1:-1.2.15}

# Pinned revisions from 64Gram 1.2.15 (Telegram/build/prepare/prepare.py)
TLOTTIE_REV=92df98dc209bc39b1e567ec74a8c86a0af5239de
WALLET_ENGINE_REV=e59e0d89d7ee90c388bf36e3334c5b276f396697
TINYASR_REV=e034289132667fa8e87dd8d474a4dc59d447b2dc
TINYLID_REV=dc720ee2289ff0cbf5959a888294be1b928ac072
TMATH_REV=07d318749f99f6fb876d94191fb816595eb32eb3
TMARKDOWN_REV=dd7cf4866be733acc1e22becc257143f4720c198

TOPDIR=$(pwd)
WORKDIR="$TOPDIR/$name-$version"

export GIT_LFS_SKIP_SMUDGE=1

fetch_repo() {
    local dir=$1
    local url=$2
    local rev=$3
    local sparse=${4:-}

    mkdir -p "$dir"
    pushd "$dir" >/dev/null
    git init -q
    git remote add origin "$url"
    if [[ -n "$sparse" ]]; then
        git sparse-checkout set --cone $sparse
        git fetch --depth=1 --filter=blob:none origin "$rev"
        git -c advice.detachedHead=false checkout "$rev"
    else
        git fetch --depth=1 origin "$rev"
        git reset --hard FETCH_HEAD
    fi
    rm -rf .git
    popd >/dev/null
}

rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"

echo "Fetching 6 pinned Rust repositories for $name-$version..."
fetch_repo "$WORKDIR/tlottie"       "https://github.com/dkaraush/tlottie.git"       "$TLOTTIE_REV"
fetch_repo "$WORKDIR/wallet-engine" "https://github.com/i582/wallet-engine.git"     "$WALLET_ENGINE_REV"
fetch_repo "$WORKDIR/tinyasr"       "https://github.com/dkaraush/tinyasr.git"       "$TINYASR_REV" "include src"
fetch_repo "$WORKDIR/tinylid"       "https://github.com/dkaraush/tinylid.git"       "$TINYLID_REV"
fetch_repo "$WORKDIR/tmath"         "https://github.com/desktop-app/tmath.git"      "$TMATH_REV"
fetch_repo "$WORKDIR/tmarkdown"     "https://github.com/desktop-app/tmarkdown.git"  "$TMARKDOWN_REV"

echo "Generating umbrella crate tdesktop_rust..."
pushd "$WORKDIR" >/dev/null
mkdir -p tdesktop_rust/src
pushd tdesktop_rust >/dev/null
cat > src/lib.rs <<'EOF'
pub use ::tlottie;
pub use ::wallet_engine;
pub use ::tinyasr;
pub use ::tinylid;
pub use ::tmath_c;
pub use ::tmarkdown_c;
EOF

cat > Cargo.toml <<'EOF'
[package]
name = "tdesktop_rust"
version = "0.1.0"
edition = "2024"

[lib]
crate-type = ["staticlib", "cdylib"]

[dependencies]
tlottie = { path = "../tlottie", features = ["c-api"] }
wallet-engine = { path = "../wallet-engine" }
tinyasr = { path = "../tinyasr", features = ["c-api"] }
tinylid = { path = "../tinylid", features = ["c-api"] }
tmath-c = { path = "../tmath/ffi" }
tmarkdown-c = { path = "../tmarkdown/ffi" }
EOF

# Seed Cargo.lock from wallet-engine so exact pinned versions (including yanked serde 1.0.229) resolve cleanly
cp ../wallet-engine/Cargo.lock Cargo.lock

echo "Vendoring dependencies for tdesktop_rust..."
cargo vendor-filterer \
    --platform=x86_64-unknown-linux-gnu \
    --platform=aarch64-unknown-linux-gnu \
    --format=tar.gz \
    "$TOPDIR/$name-vendor-$version.tar.gz"
popd >/dev/null

echo "Vendoring dependencies for wallet-engine bindgen..."
pushd wallet-engine/bindgen/cpp >/dev/null
cargo vendor-filterer \
    --platform=x86_64-unknown-linux-gnu \
    --platform=aarch64-unknown-linux-gnu \
    --format=tar.gz \
    "$TOPDIR/wallet-bindgen-vendor-$version.tar.gz"
popd >/dev/null
popd >/dev/null

TARFLAGS=(
  --exclude .git
  --sort=name
  --format=posix
  --pax-option=delete=atime,delete=ctime
  --clamp-mtime
  --mtime='1970-01-01 00:00:00 UTC'
  --numeric-owner
  --owner=0
  --group=0
  --mode=go+u,go-w
)

echo "Creating source tarball $name-$version.tar.gz..."
tar "${TARFLAGS[@]}" -czf "$TOPDIR/$name-$version.tar.gz" -C "$TOPDIR" "$name-$version"

rm -rf "$WORKDIR"
ls -lh "$TOPDIR/$name-$version.tar.gz" \
       "$TOPDIR/$name-vendor-$version.tar.gz" \
       "$TOPDIR/wallet-bindgen-vendor-$version.tar.gz"
