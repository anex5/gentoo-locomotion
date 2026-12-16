# Copyright 1999-2026 Gentoo Foundation
# Distributed under the terms of the GNU General Public License v2

EAPI="8"

inherit toolchain-funcs

DESCRIPTION="A library that adds an easy GUI into OpenGL applications"
HOMEPAGE="http://www.antisphere.com/Wiki/tools:anttweakbar?sb=tools"

SRC_URI="https://sourceforge.net/projects/anttweakbar/files/latest/download?source=dlp -> ${P}.zip"

S="${WORKDIR}/AntTweakBar"
LICENSE="ZLIB"
SLOT="0"
KEYWORDS="amd64 x86"

DEPEND="
	x11-libs/libX11:=
	x11-libs/libXext:=
	x11-libs/libXxf86vm:=
	virtual/libc
"
BDEPEND="app-arch/unzip"
RDEPEND="$DEPEND"
RESTRICT="mirror test"

src_configure() {
	sed -i -e "s|^LIBS.*$|LIBS\t\t= -L/usr/lib64 -lGL -lX11 -lXxf86vm -lXext -lpthread -lm|g" \
		-e "s|^CXXCFG.*$||g" \
		-e "s|\$(AR) \$(OUT_DIR)/lib\$(TARGET)\$(AR_EXT) \$(OBJS) \$(LIBS)|\$(AR) \$(OUT_DIR)/lib\$(TARGET)\$(AR_EXT) \$(OBJS)|g" src/Makefile || die
}

src_compile() {
	cd src
	emake CC="$(tc-getCC)" FLAGS="${CFLAGS}" \
		LIBDIR="-L/usr/$(get_libdir)" || die "${P} could not be compiled"
}

src_install() {
	dolib.so lib/libAntTweakBar.so
	dosym libAntTweakBar.so "${EPREFIX}/usr/$(get_libdir)/libAntTweakBar.so.$(ver_cut 1)"
	doheader include/AntTweakBar.h
}
