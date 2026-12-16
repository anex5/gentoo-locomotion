# Copyright 1999-2026 Gentoo Foundation
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{13..15} )

MY_PN="OpenSfM"

#DISTUTILS_USE_SETUPTOOLS=no
DISTUTILS_USE_PEP517=scikit-build-core
DISTUTILS_EXT=1
inherit distutils-r1 flag-o-matic

DESCRIPTION="Open source Structure-from-Motion pipeline"
HOMEPAGE="https://www.opensfm.org"

if [[ ${PV} = *9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/${MY_PN}/${MY_PN}"
	#EGIT_SUBMODULES=( '*' '-opensfm/src/third_party/pybind11' )
	EGIT_BRANCH="main"
	CERES_PV=2.3.0
else
	SRC_URI="https://github.com/${MY_PN}/${MY_PN}/archive/v${PV}/${P}.tar.gz -> ${P}.gh.tar.gz"
	#KEYWORDS="~amd64 ~arm ~arm64 ~x86"
	CERES_PV=2.3.0
	S=${WORKDIR}/${MY_PN}-${PV}
fi

QA_PRESTRIPPED="usr/lib/python.*/site-packages/opensfm/.*"

LICENSE="BSD-2"

SLOT="0"

IUSE="debug doc test lto"

#media-libs/opengv[python,${PYTHON_USEDEP}]
DEPEND="
	dev-libs/boost[${PYTHON_USEDEP}]
	net-misc/curl
	>=media-libs/opencv-4.8.0:=[contrib,contribsfm,contribxfeatures2d,eigen,features2d,openmp,python,${PYTHON_USEDEP}]
	<=sci-libs/ceres-solver-${CERES_PV}:=
	>=sci-libs/suitesparse-7.6.0:=[amd,camd,colamd,ccolamd,cholmod,cxsparse]
	>=sci-libs/metis-5.2.1:=
	>=dev-python/cloudpickle-0.4.0[${PYTHON_USEDEP}]
	>=dev-python/exifread-2.1.2[${PYTHON_USEDEP}]
	>=dev-python/joblib-0.14.1[${PYTHON_USEDEP}]
	>=dev-python/loky-1.0.0[${PYTHON_USEDEP}]
	>=dev-python/networkx-1.11[${PYTHON_USEDEP}]
	>=dev-python/pillow-8.1.1[${PYTHON_USEDEP}]
	>=dev-python/pyproj-1.9.5.1[${PYTHON_USEDEP}]
	>=dev-python/pytest-3.0.7[${PYTHON_USEDEP}]
	>=dev-python/python-dateutil-2.6.0[${PYTHON_USEDEP}]
	>=dev-python/pyyaml-5.1[${PYTHON_USEDEP}]
	dev-python/numpy[${PYTHON_USEDEP}]
	dev-python/scipy[${PYTHON_USEDEP}]
	dev-python/repoze-lru[${PYTHON_USEDEP}]
	>=dev-python/fpdf2-2.4.6[${PYTHON_USEDEP}]
	doc? (
		>=dev-python/sphinx-3.4.3[${PYTHON_USEDEP}]
		dev-python/six[${PYTHON_USEDEP}]
	)
	>=dev-python/xmltodict-0.10.2[${PYTHON_USEDEP}]
	dev-python/wheel[${PYTHON_USEDEP}]
"
#media-libs/vlfeat
#media-libs/akaze
RDEPEND="${PYTHON_DEPS}"
BDEPEND="
	${PYTHON_DEPS}
	${DISTUTILS_DEPS}
	dev-python/pybind11[${PYTHON_USEDEP}]
	dev-cpp/glog[gflags]
	virtual/pkgconfig
	virtual/libc
"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RESTRICT="
	mirror
	test ( test )
"

pkg_setup() {
	python_setup
}

src_prepare() {
	use doc || sed -i -e "/from sphinx\.setup_command import BuildDoc/d" -e "/\"build_doc\": BuildDoc\,/d" setup.py || die "Sed failed"
	sed -e '/"bin\/opensfm"\,/a		"bin\/opensfm_main\.py",' -i setup.py || die "Sed failed"
	sed -e "s/\(\"-DPYTHON_EXECUTABLE=\)\" + sys.executable/\1${EPREFIX}\/usr\/bin\/${EPYTHON}\"/" -i setup.py || die "Sed failed"

	# Build C extension with gentoo cmake eclass
	sed -e "/^configure_c_extension()$/d" -i setup.py || die "Sed failed"
	sed -e "/^build_c_extension()$/d" -i setup.py || die "Sed failed"

	distutils-r1_src_prepare
}

src_configure() {
	distutils-r1_src_configure
}

src_compile() {
	distutils-r1_src_compile
}

src_install() {
	distutils-r1_src_install
	rm -rf "${D}/$(python_get_sitedir)"/*.egg-info || die
	python_optimize
}

