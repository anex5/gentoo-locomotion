# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} )
DISTUTILS_USE_PEP517=setuptools
SETUPTOOLS_SCM_PRETEND_VERSION="${PV%_*}"
inherit distutils-r1
if [[ -z ${PV%%*9999} ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/googlefonts/${PN}.git"
else
	COMMIT="0c09f7bc76bf92588e8e2edd68d06c900488c293"
	SRC_URI="http://github.com/googlefonts/${PN}/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
	RESTRICT="mirror"
	KEYWORDS="~amd64 ~arm64 ~arm ~x86"
	S="${WORKDIR}/${PN}-${COMMIT}"
fi

DESCRIPTION="A wee tool to build color fonts"
HOMEPAGE="https://github.com/googlefonts/${PN}"

LICENSE="Apache-2.0"
SLOT="0"

DEPEND="
	dev-python/absl-py[${PYTHON_USEDEP}]
	>=dev-python/fonttools-4.36[ufo(-),${PYTHON_USEDEP}]
	dev-python/picosvg[${PYTHON_USEDEP}]
	dev-python/pillow[${PYTHON_USEDEP}]
	dev-python/regex[${PYTHON_USEDEP}]
	dev-python/tomlkit[${PYTHON_USEDEP}]
	dev-python/ufo2ft[${PYTHON_USEDEP}]
	dev-python/py-zopfli[${PYTHON_USEDEP}]
	dev-python/ninja-python-distributions[${PYTHON_USEDEP}]
	media-gfx/pngquant
	media-libs/resvg
"
RDEPEND="
	${DEPEND}
"
PATCHES=(
	"${FILESDIR}"/setup.diff
	"${FILESDIR}"/a205dfd.patch
)
distutils_enable_tests pytest
