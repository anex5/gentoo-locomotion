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
	#S="${WORKDIR}/${PN}"
	KEYWORDS="~amd64 ~x86 ~arm ~arm64"
fi

IUSE="man test"
LICENSE="MIT GPL-3"
SLOT="0"
RESTRICT="
	!test? ( test )
	mirror
"

RDEPEND="
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libpng:=
	sys-apps/dbus
	>=dev-cpp/simdutf-7.3.4:=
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
	tc-is-cross-compiler && ( sed -e "/wscanner\./s@native\: true@native\: false@" -i meson.build || die "Sed failed..." )
	use systemd || ( sed -e "/subdir('systemd')/d" -i meson.build || die "Sed failed..." )
	use man || ( sed -e "/subdir('doc')/d" -i meson.build || die "Sed failed..." )
	use completions || ( sed -e "/subdir('completions')/d" -i meson.build || die "Sed failed..." )
}

src_configure() {
	local emesonargs=(
		$(meson_feature man docs)
		-Dsystem-nanosvg=enabled
	)
	meson_src_configure

	use systemd && ( sed 's|@bindir@|/usr/bin|g' "${S}"/dbus/${PN}.service.in > ${PN}.service || die )
}

src_install() {
	local DOCS=( CHANGELOG.md README.md LICENSE )
	meson_src_install

	#rm -r "${ED}"/usr/share/doc/"${PN}" || die

	if use systemd; then
		systemd_douserunit ${PN}.service
	else
		exeinto /etc/user/init.d
		newexe "${FILESDIR}"/${PN}.user.initd ${PN}
	fi
}
