# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Liberally licensed VNC server library with a clean interface"
HOMEPAGE="https://github.com/any1/neatvnc/"

if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/any1/neatvnc.git"
else
	COMMIT="3e52615472af85b606d222e567b76b0ad270a91a"
	SRC_URI="https://github.com/any1/neatvnc/archive/${COMMIT}.tar.gz -> ${P}-${COMMIT:0:7}.gh.tar.gz"
	KEYWORDS="amd64 arm ~arm64 ~loong ~ppc64 ~riscv ~x86"
	S="${WORKDIR}/${PN}-${COMMIT}"
	RESTRICT="mirror "
fi

LICENSE="ISC"
SLOT="0"
IUSE="debug examples man gbm h264 jpeg ssl test tracing websockets"
REQUIRED_USE="h264? ( gbm )"

RDEPEND="
	>=dev-libs/aml-1.0.0:=
	x11-libs/pixman
	virtual/zlib
	examples? ( media-libs/libpng:= )
	gbm? ( media-libs/mesa )
	h264? (
		media-video/ffmpeg:=
		x11-libs/libdrm
	)
	jpeg? ( media-libs/libjpeg-turbo:= )
	ssl? ( net-libs/gnutls:= )
	tracing? ( dev-debug/systemtap )
	websockets? (
		dev-libs/gmp:=
		dev-libs/nettle:=[gmp]
	)
"
DEPEND="
	${RDEPEND}
	x11-libs/libdrm
"
BDEPEND="
	virtual/pkgconfig
"

RESTRICT+="!test? ( test )"

src_prepare() {
	default

	# useful soname
	#sed -i -e "s/'0.10-dev'/'0.10.0'/" meson.build || die
	sed -i -e "s/'0.0.0'/meson.project_version()/" meson.build || die
}

src_configure() {
	local emesonargs=(
		-Dbuildtype="$(usex debug debug plain)"
		-Db_ndebug="$(usex debug false true)"
		$(meson_use examples)
		$(meson_use test tests)
		$(meson_feature jpeg)
		$(meson_feature ssl tls)
		$(meson_feature websockets nettle)
		$(meson_use tracing systemtap)
		$(meson_feature gbm)
		$(meson_feature h264)
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	use man && einstalldocs

	if use examples; then
		newbin "${BUILD_DIR}"/examples/draw neatvnc-example-draw
		newbin "${BUILD_DIR}"/examples/png-server neatvnc-example-png-server
	fi
}
