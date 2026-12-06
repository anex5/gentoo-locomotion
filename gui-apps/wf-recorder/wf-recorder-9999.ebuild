# Copyright 2020-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Screen recorder for wlroots-based compositors"
HOMEPAGE="https://github.com/ammen99/wf-recorder"

if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/ammen99/wf-recorder.git"
else
	COMMIT="c5de47440e8e81c92befb696cb69819cdb3bfe8a"
	SRC_URI="https://github.com/ammen99/wf-recorder/archive/${COMMIT}.tar.gz -> ${P}-${COMMIT}.gh.tar.gz"
	KEYWORDS="~amd64 ~arm ~arm64 ~x86"
	S=${WORKDIR}/${PN}-${COMMIT}
fi

LICENSE="MIT"
SLOT="0"
IUSE="debug fish-completion man pipewire pulseaudio test"

DEPEND="
	dev-libs/wayland
	>=dev-libs/wayland-protocols-1.14
	pulseaudio? ( media-sound/pulseaudio-daemon )
	pipewire? ( >=media-video/pipewire-1.0.5 )
	media-video/ffmpeg[pulseaudio?,x264,drm]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-vcs/git
	virtual/pkgconfig
	dev-util/wayland-scanner
"

RESTRICT="
	mirror
	!test? ( test )
"

src_prepare() {
	default
	use man || ( sed -e "/^install_data('manpage/,/ 'man1'))$/d" -i meson.build || die )
	use fish-completion || ( sed -e "/^install_data('completions/,/share\/fish\/fish\/vendor_completions.d\/'))$/d" -i meson.build || die )
}

src_configure() {
	local emesonargs=(
		-Dbuildtype="$(usex debug debug plain)"
		-Db_ndebug="$(usex debug false true)"
		--prefix='/usr'
		-Ddefault_codec='libx264'
#		-Ddefault_audio_codec='flac'
		$(meson_feature pulseaudio pulse)
		$(meson_feature pipewire pipewire)
	)
	meson_src_configure
}
