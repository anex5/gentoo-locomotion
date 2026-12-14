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
	COMMIT="e582d6f3e6509cabc13400dd2bc1b00a924f2e98"
	SRC_URI="https://github.com/googlefonts/${PN}/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
	RESTRICT="mirror"
	KEYWORDS="~amd64 ~arm64 ~arm ~x86"
	S="${WORKDIR}/${PN}-${COMMIT}"
fi

DESCRIPTION="A tool to simplify SVGs"
HOMEPAGE="https://github.com/googlefonts/picosvg"

LICENSE="Apache-2.0"
SLOT="0"

DEPEND="
	dev-python/setuptools-scm[${PYTHON_USEDEP}]
	>=dev-python/absl-py-0.9.0[${PYTHON_USEDEP}]
	>=dev-python/lxml-4.0[${PYTHON_USEDEP}]
	>=dev-python/skia-pathops-0.6.0[${PYTHON_USEDEP}]
"
RDEPEND="
	${DEPEND}
"
distutils_enable_tests pytest
