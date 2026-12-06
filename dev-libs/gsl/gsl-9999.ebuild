# Copyright 2019-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic

DESCRIPTION="C++ Core Guidelines Support Library"
HOMEPAGE="https://github.com/microsoft/GSL"

if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/microsoft/GSL"
	EGIT_BRANCH="main"
	EGIT_SUBMODULES=()
	DOCS=( docs/headers.md )
else
	SRC_URI="https://github.com/microsoft/GSL/archive/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64 ~x86"
	S=${WORKDIR}/${P^^}
	DOCS=( README.md CONTRIBUTING.md LICENSE )
fi

LICENSE="MIT"
SLOT="0"
IUSE="test"

BDEPEND="
	test? ( dev-cpp/gtest )
"

RESTRICT="
	!test? ( test )
	mirror
"

src_configure() {
	CMAKE_BUILD_TYPE=Release

	append-cppflags $(test-flags-CXX -Wno-error=disabled-macro-expansion)
	append-cppflags $(test-flags-CXX -Wno-error=lifetime-safety-intra-tu-suggestions)
	append-cppflags $(test-flags-CXX -Wno-error=lifetime-safety-intra-tu-constructor-suggestions)

	local mycmakeargs=(
		-DCMAKE_COMPILE_WARNING_AS_ERROR=OFF
		-DGSL_TEST="$(usex test)"
		-DGSL_INSTALL=ON
	)
	cmake_src_configure
}

src_test() {
	pushd "${BUILD_DIR}"/tests
	./algorithm_tests
	./assertion_tests
	./at_tests
	./byte_tests
	./cmake_install.cmake
	./constexpr_notnull_tests
	./dyn_array_tests
	./googletest-build
	./googletest-download
	./googletest-src
	./gsl_noexcept_tests
	./notnull_tests
	./owner_tests
	./pointers_tests
	./span_compatibility_tests
	./span_ext_tests
	./span_tests
	./strict_notnull_tests
	./utils_tests
	popd
}
