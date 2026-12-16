# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

WX_GTK_VER="3.4-gtk3"

inherit autotools toolchain-funcs wxwidgets desktop xdg-utils

DESCRIPTION="wxWidgets-based EDID (Extended Display Identification Data) editor"
HOMEPAGE="https://wxedid.sourceforge.io"
SRC_URI="https://downloads.sourceforge.net/${PN}/${PN}-${PV}.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64 ~arm ~arm64 ~riscv ~x86"
RESTRICT="mirror"

DEPEND="x11-libs/wxGTK:${WX_GTK_VER}"

QA_PRESTRIPPED="usr/bin/wxedid"

S="${WORKDIR}/${PN}-${PV}"

PATCHES=(
	"${FILESDIR}/${PN}_xdg_cfg.patch"
)

pkg_setup() {
	setup-wxwidgets
}

src_prepare() {
	if use !elibc_glibc; then
		sed -e '43a#define __always_inline inline __attribute__((__always_inline__))\
#define __nonnull(params) __attribute__((__nonnull__ params))\
#define __bswap_64(x) __builtin_bswap64(x)\
#define __bswap_32(x) __builtin_bswap32(x)\
#define __bswap_16(x) __builtin_bswap16(x)\
#define __WORDSIZE 64\
#define __THROW\
#ifndef __BEGIN_DECLS\
#ifdef __cplusplus\
#define __BEGIN_DECLS extern "C" {\
#define __END_DECLS   }\
#else\
#define __BEGIN_DECLS\
#define __END_DECLS\
#endif \
#endif' \
			-i src/rcode/rcode.h
		sed -e '/echo -en \"#include <sys\/cdefs\.h>\\n\" >> \$out_scp_src/d' \
			-i src/rcode/rcd_autogen || die
		sed -e '/#include <sys\/cdefs\.h>/d' \
			-e '/#include <bits\/wordsize.h>/d' \
			-i src/rcode/{rcode.h,rcd_alias.h,rcode_scp.h,rcd_scp.tmp.c,rcd_scp.tmp.h,rcd_fn.tmp.c} || die
		sed -e 's/#ifdef __cplusplus/#if defined(__cplusplus) \&\& defined(__GLIBC__)/' -i src/rcode/rcd_fn.tmp.c || die
	fi
	# Strip hardcoded oflags and lto
	sed -e 's/-O1 -flto//' -i configure.ac || die
	default
	eautoreconf
}

src_configure() {
	tc-export CXX
	tc-export_build_env BUILD_CXX
	export RCDGEN_CXXCPP="${BUILD_CXX}"
	#use elibc_musl && append-cxxflags -D__EXPORTED_HEADERS__
	strip-unsupported-flags
	econf
}

src_install() {
	default
	domenu "${FILESDIR}/net.sourceforge.wxEDID.desktop"
	doicon -s scalable "${FILESDIR}/net.sourceforge.wxEDID.svg"
}

pkg_postinst() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}
