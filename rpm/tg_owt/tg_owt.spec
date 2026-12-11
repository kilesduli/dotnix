Name: tg_owt

%global forgeurl https://github.com/desktop-app/%{name}
%global commit a9aea5d1b0bb02a9646941906d671186e9b8bace
%global _shortcommit %(c=%{commit}; echo ${c:0:7})

%global sframe_commit 6a37f061f4eda0c6594c91ecf99b5ff498c8c124
%global sframe_shortcommit %(c=%{sframe_commit}; echo ${c:0:7})

%forgemeta

Version: 0
Release: 60%{?dist}

# Library and 3rd-party bundled modules licensing:
# * tg_owt - BSD-3-Clause -- main tarball;
# * pffft - BSD-3-Clause -- static dependency;
# * sframe - BSD-2-Clause -- static dependency;
# * spl_sqrt_floor - LicenseRef-Fedora-Public-Domain -- static dependency.
License:	BSD-3-Clause AND BSD-2-Clause AND Apache-2.0 AND MIT AND LicenseRef-Fedora-Public-Domain
Summary:	WebRTC library for the Telegram messenger
URL:		%{forgeurl}

Source0:	%{forgesource}
Source1:	https://github.com/cisco/sframe/archive/%{sframe_commit}/sframe-%{sframe_shortcommit}.tar.gz

Patch:		0001-build-link-against-more-system-libraries-if-possible.patch
Patch:		0002-fix-vp9-frame-buffer-pool-absl-c-fill.patch

BuildRequires: cmake
BuildRequires: gcc
BuildRequires: gcc-c++
BuildRequires: ninja-build
BuildRequires: python3

BuildRequires: cmake(absl) >= 20260107

BuildRequires: pkgconfig(alsa)
BuildRequires: pkgconfig(epoxy)
BuildRequires: pkgconfig(gbm)
BuildRequires: pkgconfig(gio-2.0)
BuildRequires: pkgconfig(gio-unix-2.0)
BuildRequires: pkgconfig(glib-2.0)
BuildRequires: pkgconfig(gobject-2.0)
BuildRequires: pkgconfig(libavcodec)
BuildRequires: pkgconfig(libavformat)
BuildRequires: pkgconfig(libavutil)
BuildRequires: pkgconfig(libdrm)
BuildRequires: pkgconfig(libpipewire-0.3)
BuildRequires: pkgconfig(libpulse)
BuildRequires: pkgconfig(libswresample)
BuildRequires: pkgconfig(libswscale)
BuildRequires: pkgconfig(openssl) >= 3.0
BuildRequires: pkgconfig(opus) >= 1.5
BuildRequires: pkgconfig(vpx) >= 1.10.0
BuildRequires: pkgconfig(x11)
BuildRequires: pkgconfig(xcomposite)
BuildRequires: pkgconfig(xdamage)
BuildRequires: pkgconfig(xext)
BuildRequires: pkgconfig(xfixes)
BuildRequires: pkgconfig(xrandr)
BuildRequires: pkgconfig(xrender)
BuildRequires: pkgconfig(xtst)
BuildRequires: pkgconfig(libyuv)
BuildRequires: pkgconfig(openh264)
BuildRequires: pkgconfig(libsrtp2) >= 2.8.0

Provides: bundled(fft) = 0~git%{_shortcommit}
Provides: bundled(g711) = 1.1~git%{_shortcommit}
Provides: bundled(g722) = 1.14~git%{_shortcommit}
Provides: bundled(ooura) = 0~git%{_shortcommit}
Provides: bundled(spl_sqrt_floor) = 0~git%{_shortcommit}

Provides: bundled(pffft) = 0~git483453d
Provides: bundled(sframe) = 0~git%{sframe_shortcommit}

# Only weights are used.
Provides: bundled(rnnoise) = 0~git91ef401

# Disabling all low-memory architectures.
ExclusiveArch: x86_64 aarch64

%description
Fork of the OpenWebRTC library used by Telegram Messenger.

%package devel
Summary: Header files and development documentation for %{name}
Requires: %{name}%{?_isa} = %{version}-%{release}
Requires: cmake(absl) >= 20260107
Requires: pkgconfig(libyuv)
Requires: pkgconfig(openh264)
Requires: pkgconfig(openssl) >= 3.0

%description devel
Fork of	the OpenWebRTC library used by Telegram Messenger.

This package contains the header files for %{name}.

%prep
%forgeautosetup -p1
tar -xf %{SOURCE1} --strip-components=1 -C src/third_party/sframe/src

mkdir legal
cp -f -p src/third_party/pffft/LICENSE legal/LICENSE.pffft
cp -f -p src/third_party/pffft/README.chromium legal/README.pffft
cp -f -p src/third_party/sframe/src/LICENSE legal/LICENSE.sframe
cp -f -p src/common_audio/third_party/ooura/LICENSE legal/LICENSE.ooura
cp -f -p src/common_audio/third_party/ooura/README.chromium legal/README.ooura
cp -f -p src/common_audio/third_party/spl_sqrt_floor/LICENSE legal/LICENSE.spl_sqrt_floor
cp -f -p src/common_audio/third_party/spl_sqrt_floor/README.chromium legal/README.spl_sqrt_floor
cp -f -p src/modules/third_party/fft/LICENSE legal/LICENSE.fft
cp -f -p src/modules/third_party/fft/README.chromium legal/README.fft
cp -f -p src/modules/third_party/g711/LICENSE legal/LICENSE.g711
cp -f -p src/modules/third_party/g711/README.chromium legal/README.g711
cp -f -p src/modules/third_party/g722/LICENSE legal/LICENSE.g722
cp -f -p src/modules/third_party/g722/README.chromium legal/README.g722

%build
# CMAKE_BUILD_TYPE should always be Release due to some hardcoded checks.
%cmake -DCMAKE_BUILD_TYPE=Release \
  -DTG_OWT_PACKAGED_BUILD:BOOL=ON \
  -DTG_OWT_DLOPEN_PIPEWIRE:BOOL=OFF
%cmake_build

%install
%cmake_install

%files
%doc src/AUTHORS src/OWNERS legal/README.*
%license LICENSE src/PATENTS legal/LICENSE.*
%{_libdir}/lib%{name}.so.0*

%files devel
%doc src/AUTHORS src/OWNERS legal/README.*
%license LICENSE src/PATENTS legal/LICENSE.*
%{_includedir}/%{name}
%{_libdir}/cmake/%{name}
%{_libdir}/lib%{name}.so

%changelog
* Fri Dec 11 2026 duli <duli@localhost> - 0-60
- Switched to a9aea5d1b0bb02a9646941906d671186e9b8bace snapshot
- Bundle cisco/sframe submodule (6a37f06)
- Drop upstreamed GCC 16 patch and obsolete Crc32c dependency
- Fix absl::c_fill rvalue std::span call in vp9_frame_buffer_pool.cc

* Fri Oct 02 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-59
- rebuilt

* Thu Sep 10 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-58
- rebuilt

* Mon Aug 17 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-57
- Fix for OpenSSL 4

* Thu Mar 26 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-55
- rebuilt

* Thu Feb 12 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-54
- rebuilt

* Thu Feb 12 2026 Zephyr Lykos <fedora@mochaa.ws> - 0-53
- rebuilt

* Thu Nov 13 2025 Zephyr Lykos <fedora@mochaa.ws> - 0-52
- rebuilt

* Sun Sep 14 2025 Zephyr Lykos <fedora@mochaa.ws> - 0-51
- rebuilt

* Wed Jun 04 2025 Zephyr Lykos <fedora@mochaa.ws> - 0-50
- Switched to be39b8c8d0db1f377118f813f0c4bd331d341d5e snapshot.

* Fri Nov 01 2024 Zephyr Lykos <fedora@mochaa.ws> - 0-46
- rebuild

* Fri Nov 01 2024 Zephyr Lykos <fedora@mochaa.ws> - 0-45
- Switched to 8198c4d8b91e22d68eb5c7327fd408e3b6abcc79 snapshot.
- Stop depending libsrtp private headers
- Pick libwebrtc upstream ffmpeg 7.0 change

* Mon Aug 05 2024 Zephyr Lykos <fedora@mochaa.ws> - 0-42
- Switched to dc17143230b5519f3c1a8da0079e00566bd4c5a8 snapshot.
- Use system libsrtp

* Wed Feb 07 2024 Zephyr Lykos <fedora@mochaa.ws> - 0-41-20240207gitafd9d5d.s20231105gitv2.5.0
- Switched to afd9d5d31798d3eacf9ed6c30601e91d0f1e4d60 snapshot.
- Rebuild for f40

* Tue Nov 14 2023 Zephyr Lykos <fedora@mochaa.ws> - 0-40.20231114git71cce98.s20231105gitv2.5.0
- Link to pipewire directly instead of dlopen

* Tue Nov 14 2023 Zephyr Lykos <fedora@mochaa.ws> - 0-39.20231114git71cce98.s20231105gitv2.5.0
- Switched to 71cce98c5fb1d9328892d55f70db711afd5b1aef snapshot.

* Sun May 21 2023 Vitaly Zaitsev <vitaly@easycoding.org> - 0-31.20230501gitdcb5069
- Switched to dcb5069ff76bd293e86928804208737e6cee2ccc snapshot.

* Sat Apr 22 2023 Vitaly Zaitsev <vitaly@easycoding.org> - 0-30.20230418gitfe316b0
- Switched to fe316b0c5a155cceb2ddecee70d7b582cadfa225 snapshot.

* Mon Mar 20 2023 Vitaly Zaitsev <vitaly@easycoding.org> - 0-29.20230314git1a18da2
- Switched to 1a18da2ed4d5ce134e984d1586b915738e0da257 snapshot.
- Switched to modern ffmpeg and OpenSSL.
