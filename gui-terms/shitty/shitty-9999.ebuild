# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg toolchain-funcs

DESCRIPTION="A small, fast Wayland/Vulkan and macOS/Metal terminal emulator"
HOMEPAGE="https://github.com/pg83/shitty"

if [[ "${PV}" == "9999" ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/pg83/shitty.git"
else
	SRC_URI="https://github.com/pg83/shitty/archive/${PV}.tar.gz -> ${P}.gh.tar.gz"
	RESTRICT="mirror "
	#S="${WORKDIR}/${PN}"
	#KEYWORDS="~amd64 ~x86 ~arm ~arm64"
fi

IUSE="man test vulkan"
LICENSE="MIT GPL-3"
SLOT="0"
RESTRICT+="!test? ( test )"

RDEPEND="
	app-arch/brotli:=
	media-libs/harfbuzz:=
	>=media-libs/fontconfig-2
	media-libs/freetype
	media-libs/libpng:=
	sys-apps/dbus
	dev-libs/wayland
	>=dev-cpp/simdutf-6.5.0:=
"

BDEPEND="
	dev-util/ragel
	dev-lang/perl
"

DEPEND="
	${RDEPEND}
	man? ( app-text/scdoc )
	>=dev-libs/tllist-1.1.0
	>=dev-libs/wayland-protocols-1.32
	dev-util/wayland-scanner
"

src_prepare() {
	default
	#tc-is-cross-compiler && ( sed -e "/wscanner\./s@native\: true@native\: false@" -i meson.build || die "Sed failed..." )
	#use systemd || ( sed -e "/subdir('systemd')/d" -i meson.build || die "Sed failed..." )
	#use man || ( sed -e "/subdir('doc')/d" -i meson.build || die "Sed failed..." )
	#use completions || ( sed -e "/subdir('completions')/d" -i meson.build || die "Sed failed..." )
}

# src_configure() {
# }

src_install() {
	local DOCS=( CHANGELOG.md README.md LICENSE )

	#rm -r "${ED}"/usr/share/doc/"${PN}" || die

	if use systemd; then
		systemd_douserunit ${PN}.service
	else
		exeinto /etc/user/init.d
		newexe "${FILESDIR}"/${PN}.user.initd ${PN}
	fi
}
