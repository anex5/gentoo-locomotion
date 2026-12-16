# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit edo cmake flag-o-matic toolchain-funcs

# Make sure that this matches the number of components in ${PV}
WXSUBVERSION="${PV}-gtk3"				# 3.4.0-gtk3
WXVERSION="$(ver_cut 1-3)"				# 3.4.0
# Make sure that this matches the number of components in ${PV}
WXRELEASE="$(ver_cut 1-2)-gtk3"			# 3.4-gtk3
WXRELEASE_NODOT="${WXRELEASE//./}"		# 34-gtk3
WXRELEASE_NODOTSLASH="${WXRELEASE//-/}"	# 34gtk3

DESCRIPTION="GTK version of wxWidgets, a cross-platform C++ GUI toolkit"
HOMEPAGE="https://wxwidgets.org/"
SRC_URI="https://github.com/wxWidgets/wxWidgets/releases/download/v${PV}/wxWidgets-${PV}.tar.bz2
	doc? ( https://github.com/wxWidgets/wxWidgets/releases/download/v${PV}/wxWidgets-${PV}-docs-html.tar.bz2 )"
S="${WORKDIR}/wxWidgets-${PV}"
LICENSE="wxWinLL-3 GPL-2 doc? ( wxWinFDL-3 )"
SLOT="${WXRELEASE}/$(ver_cut 1-2)"
KEYWORDS="~alpha ~amd64 ~arm ~arm64 ~hppa ~loong ~mips ~ppc ~ppc64 ~riscv ~sparc ~x86"
IUSE="+gui curl doc debug keyring gstreamer libnotify +lzma opengl pch sdl +spell test tiff wayland webkit X"
REQUIRED_USE="
	test? ( tiff )
	tiff? ( gui )
	spell? ( gui )
	keyring? ( gui )
"
RESTRICT="!test? ( test ) mirror"

RDEPEND="
	>=app-eselect/eselect-wxwidgets-20131230
	dev-libs/expat
	dev-libs/libpcre2[pcre16,pcre32,unicode]
	sdl? ( media-libs/libsdl2 )
	curl? ( net-misc/curl )
	lzma? ( app-arch/xz-utils )
	gui? (
		>=dev-libs/glib-2.22:2
		media-libs/libjpeg-turbo:=
		media-libs/libpng:0=
		virtual/zlib
		x11-libs/cairo
		>=x11-libs/gtk+-3.24.41-r1:3[wayland?,X?]
		x11-libs/gdk-pixbuf:2
		X? (
			x11-libs/libSM
			x11-libs/libX11
			x11-libs/libXtst
			x11-libs/libXxf86vm
		)
		media-libs/fontconfig
		x11-libs/pango
		keyring? ( app-crypt/libsecret )
		gstreamer? (
			media-libs/gstreamer:1.0
			media-libs/gst-plugins-base:1.0
			media-libs/gst-plugins-bad:1.0
		)
		libnotify? ( x11-libs/libnotify )
		opengl? (
			virtual/opengl[X?]
			wayland? ( dev-libs/wayland )
		)
		spell? ( app-text/gspell:= )
		tiff? ( media-libs/tiff:= )
		webkit? ( net-libs/webkit-gtk:4.1= )
	)
"
DEPEND="${RDEPEND}
	opengl? ( virtual/glu )
	X? ( x11-base/xorg-proto )
"
BDEPEND="
	test? ( >=dev-util/cppunit-1.8.0 )
	>=app-eselect/eselect-wxwidgets-20131230
	virtual/pkgconfig
"

# Note about the gst-plugin-base dep: The build system queries for it,
# but doesn't link it for some reason?  Either way - probably best to
# depend on it anyway.
# Note about the wayland dep: Appears to be only required for the OpenGL
# canvas, and it seems impossible to disable the X dependency, unless
# I'm missing something.  This is an automagic header dep, though.

PATCHES=(
	"${FILESDIR}/${PN}-3.2.8-gtk3-translation-domain.patch"
	"${FILESDIR}/${PN}-3.4.0-wayland-control.patch"
	"${FILESDIR}/${PN}-3.2.5-dont-break-flags.patch"
)

src_prepare() {
	use !elibc_glibc && eapply "${FILESDIR}/${PN}-3.4.0-musl-locale.patch"
	cmake_src_prepare
}

src_configure() {
	# defang automagic dependencies, bug #927952
	use wayland || append-cppflags -DGENTOO_GTK_HIDE_WAYLAND
	use gui || append-cppflags -DGENTOO_GTK_HIDE_X11

	# Workaround for bug #915154
	append-ldflags $(test-flags-CCLD -Wl,--undefined-version)

	# X independent options
	local mycmakeargs=(
		-DwxUSE_ZLIB=sys
		-DwxUSE_EXPAT=sys
		-DwxUSE_XRC=ON
		#--disable-symver
		-DwxUSE_LIBSDL=$(usex sdl)
		-DwxUSE_LIBLZMA=$(usex lzma)
		# Currently defaults to curl, could change.  Watch the VDB!
		-DwxUSE_LIBCURL=$(usex curl)

		# PCHes are unstable and are disabled in-tree where possible
		# See bug #504204
		# Commits 8c4774042b7fdfb08e525d8af4b7912f26a2fdce, fb809aeadee57ffa24591e60cfb41aecd4823090
		-DwxUSE_PCH=$(usex pch)

		# Don't hard-code libdir's prefix for wx-config
		#--libdir='${prefix}'/$(get_libdir)
	)

	# By default, we now build with the GLX GLCanvas because some software like
	# PrusaSlicer does not yet support EGL:
	#
	# https://github.com/prusa3d/PrusaSlicer/issues/9774 .
	#
	# A solution for this is being developed upstream:
	#
	# https://github.com/wxWidgets/wxWidgets/issues/22325 .
	#
	# Any software that needs to use OpenGL under Wayland can be patched like
	# this to run under xwayland:
	#
	# https://github.com/visualboyadvance-m/visualboyadvance-m/commit/aca206a721265366728222d025fec30ee500de82 .
	#
	# Check that the macro wxUSE_GLCANVAS_EGL is set to 1.
	#
	use X && mycmakeargs+=( -DwxUSE_GLCANVAS_EGL=OFF )

	# debug in >=2.9
	# there is no longer separate debug libraries (gtk2ud)
	# wxDEBUG_LEVEL=1 is the default and we will leave it enabled
	# wxDEBUG_LEVEL=2 enables assertions that have expensive runtime costs.
	# apps can disable these features by building w/ -NDEBUG or wxDEBUG_LEVEL_0.
	# http://docs.wxwidgets.org/3.0/overview_debugging.html
	# https://groups.google.com/group/wx-dev/browse_thread/thread/c3c7e78d63d7777f/05dee25410052d9c
	use debug && mycmakeargs+=( -DwxUSE_DEBUG_INFO=ON)
	CMAKE_BUILD_TYPE=Release

	# wxGTK options
	#   --enable-graphics_ctx - needed for webkit, editra
	#   --without-gnomevfs - bug #203389
	use gui && mycmakeargs+=(
		-DwxUSE_GRAPHICS_CONTEXT=ON
		-DwxUSE_GTKPRINT=ON
		-DwxUSE_GUI=ON
		-DwxBUILD_TOOLKIT=gtk3
		-DwxUSE_LIBJPEG=sys
		-DwxUSE_LIBPNG=sys

		# Choosing to enable this unconditionally seems fair, pcre2 is
		# almost certain to be installed.
		-DwxUSE_REGEX=sys
		-DwxUSE_LIBGNOMEVFS=OFF
		-DwxUSE_MEDIACTRL=$(usex gstreamer)
		-DwxUSE_WEBVIEW=$(usex webkit)
		-DwxUSE_LIBNOTIFY=$(usex libnotify)
		-DwxUSE_OPENGL=$(usex opengl)
		-DwxUSE_LIBTIFF=$(usex tiff sys OFF)
		-DwxUSE_SECRETSTORE=$(usex keyring ON OFF)
		-DwxUSE_SPELLCHECK=$(usex spell)
		-DwxUSE_TESTS_SUBDIR=$(usex test)
		-DwxUSE_WAYLAND=$(usex wayland)
	)

	# wxBase options
	! use gui && mycmakeargs+=( -DwxUSE_GUI=OFF )

	# wxWidgets installs a configuration file with a reference to EGREP.
	# Autoconf discovers these programs via full paths, which is
	# unnecessary and fails if a build happened on a merged-usr system
	# but is being used on a split-usr system.  Bug #927920.
	export ac_cv_path_SED="sed"
	export ac_cv_path_EGREP="grep -E"
	export ac_cv_path_EGREP_TRADITIONAL="grep -E"
	export ac_cv_path_FGREP="grep -F"
	export ac_cv_path_GREP="grep"
	export ac_cv_path_lt_DD="dd"

	cmake_src_configure
}

src_test() {
	pushd tests >/dev/null || die

	emake
	# TODO: Use --success for verbose logs, but it seems to change test results?
	# TODO: test_gui too with xvfb-run, as Fedora does?
	edo ./test '~[.]~[net]'

	popd >/dev/null || die
}

src_install() {
	cmake_src_install
	cd docs || die
	dodoc changes.txt readme.txt
	newdoc base/readme.txt base_readme.txt
	newdoc gtk/readme.txt gtk_readme.txt

	use doc && HTML_DOCS=( "${WORKDIR}"/wxWidgets-${PV}-docs-html/. )
	einstalldocs

	# Unversioned links
	rm "${ED}"/usr/bin/wx-config || die
	rm "${ED}"/usr/bin/wxrc || die
}

pkg_postinst() {
	has_version -b app-eselect/eselect-wxwidgets \
		&& eselect wxwidgets update
}

pkg_postrm() {
	has_version -b app-eselect/eselect-wxwidgets \
		&& eselect wxwidgets update
}
