# Combined Rust static library for Telegram Desktop / 64Gram (1.2.15+)
# Bundles: tlottie, wallet-engine, tinyasr, tinylid, tmath, tmarkdown
%global debug_package %{nil}
%global rustflags_debuginfo 0
%global patches_commit cb0462cbe5e54f7db94d91a5986ecd32ce65943b

Name:           tdesktop-rust
Version:        1.2.15
Release:        2%{?dist}
Summary:        Unified Rust static library for Telegram Desktop and 64Gram

License:        MIT AND (MIT OR Apache-2.0) AND GPL-3.0-or-later
URL:            https://github.com/TDesktop-x64/tdesktop

Source0:        %{name}-%{version}.tar.gz
Source1:        %{name}-vendor-%{version}.tar.gz
Source2:        wallet-bindgen-vendor-%{version}.tar.gz
Source600:      source-tarball.sh

Patch0:         https://raw.githubusercontent.com/desktop-app/patches/%{patches_commit}/wallet-engine.patch

ExclusiveArch:  x86_64 aarch64

BuildRequires:  cargo-rpm-macros
BuildRequires:  gcc

%description
Combined Rust static archive (libtdesktop_rust.a) and C/C++ headers/bindings
for Telegram Desktop and 64Gram, including tlottie, wallet-engine, tinyasr,
tinylid, tmath, and tmarkdown.

%package static
Summary:        Static library and headers for tdesktop-rust
Provides:       %{name}-devel = %{version}-%{release}
Provides:       %{name}-devel%{?_isa} = %{version}-%{release}

%description static
Static library (libtdesktop_rust.a) and generated C/C++ headers/sources for
building Telegram Desktop and 64Gram.

%prep
%autosetup -N
%patch -d wallet-engine -p1 0

mkdir -p tdesktop_rust/vendor
tar -xaf %{S:1} -C tdesktop_rust/vendor

mkdir -p wallet-engine/bindgen/cpp/vendor
tar -xaf %{S:2} -C wallet-engine/bindgen/cpp/vendor

pushd tdesktop_rust
%cargo_prep -v vendor
popd

pushd wallet-engine/bindgen/cpp
%cargo_prep -v vendor
popd

%build
TOPDIR=$(pwd)

pushd tdesktop_rust
%cargo_build
popd

mkdir -p "$TOPDIR/generated/wallet_engine"
pushd wallet-engine/bindgen/cpp
%{__cargo} run %{__cargo_common_opts} --profile rpm \
    --manifest-path ./Cargo.toml -- \
    --library --out-dir "$TOPDIR/generated/wallet_engine" \
    "$TOPDIR/tdesktop_rust/target/rpm/libtdesktop_rust.so"
popd

%install
install -Dm644 tdesktop_rust/target/rpm/libtdesktop_rust.a \
    %{buildroot}%{_libdir}/libtdesktop_rust.a

install -Dm644 tlottie/include/tlottie.h \
    %{buildroot}%{_includedir}/tdesktop-rust/tlottie/tlottie.h
install -Dm644 tinyasr/include/tinyasr.h \
    %{buildroot}%{_includedir}/tdesktop-rust/tinyasr/tinyasr.h
install -Dm644 tinylid/include/tinylid.h \
    %{buildroot}%{_includedir}/tdesktop-rust/tinylid/tinylid.h
install -Dm644 tmarkdown/include/tmarkdown.h \
    %{buildroot}%{_includedir}/tdesktop-rust/tmarkdown/tmarkdown.h

install -d %{buildroot}%{_includedir}/tdesktop-rust/tmath
install -Dm644 tmath/include/tmath.h \
    %{buildroot}%{_includedir}/tdesktop-rust/tmath/tmath.h
cp -a tmath/replay/. %{buildroot}%{_includedir}/tdesktop-rust/tmath/

install -d %{buildroot}%{_includedir}/tdesktop-rust/wallet_engine
cp -a generated/wallet_engine/. %{buildroot}%{_includedir}/tdesktop-rust/wallet_engine/

# Collect upstream license files without name collisions
mkdir -p licenses
cp -p tlottie/LICENSE licenses/LICENSE-tlottie
cp -p tinyasr/LICENSE licenses/LICENSE-tinyasr
cp -p tmath/LICENSE licenses/LICENSE-tmath
cp -p tmarkdown/LICENSE licenses/LICENSE-tmarkdown
cp -p wallet-engine/LICENSE-APACHE licenses/LICENSE-APACHE-wallet-engine
cp -p wallet-engine/LICENSE-MIT licenses/LICENSE-MIT-wallet-engine

%files static
%license licenses/*
%{_libdir}/libtdesktop_rust.a
%{_includedir}/tdesktop-rust/
