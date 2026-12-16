# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..15} )

DISTUTILS_USE_PEP517=setuptools

inherit distutils-r1 pypi

MY_PN="${PN//-/_}"
DESCRIPTION="Simple Python wrapper around inotify with ctypes"
HOMEPAGE="
	https://pypi.org/project/inotify-simple
	https://github.com/chrisjbillington/inotify-simple
"
#SRC_URI="https://github.com/chrisjbillington/${MY_PN}/archive/${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${MY_PN}-${PV}"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="~amd64 ~arm ~arm64 ~mips ~x86"

RDEPEND="${PYTHON_DEPS}"

RESTRICT="mirror"
