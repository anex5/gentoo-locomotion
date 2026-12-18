# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CONFIG_CHECK="~ADVISE_SYSCALLS"
PYTHON_COMPAT=( python3_{12..15} )
PYTHON_REQ_USE="threads(+)"
RUST_OPTIONAL=1
RUST_MIN_VER="1.86.0"

inherit check-reqs flag-o-matic linux-info ninja-utils pax-utils
inherit python-any-r1 rust shell-completion toolchain-funcs xdg-utils

DESCRIPTION="A JavaScript runtime built on Chrome's V8 JavaScript engine"
HOMEPAGE="https://nodejs.org/"
LICENSE="Apache-1.1 Apache-2.0 BlueOak-1.0.0 BSD BSD-2 MIT npm? ( Artistic-2 )"

if [[ ${PV} == *9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/nodejs/node"
	SLOT="0"
else
	SRC_URI="https://nodejs.org/dist/v${PV}/node-v${PV}.tar.xz"
	SLOT="0/$(ver_cut 1)"
	KEYWORDS="amd64 ~arm ~arm64 ~loong ~ppc64 ~riscv ~x86 ~x64-macos"
	S="${WORKDIR}/node-v${PV}"
	RESTRICT="mirror "
fi

IUSE="+asm cpu_flags_x86_sse2 debug doc fips +icu inspector +lief +jit \
lto lld man mold +npm pax-kernel pointer-compression +quic +snapshot +ssl \
system-icu +system-ssl +system-lief +temporal test v8-sandbox"

REQUIRED_USE="
	^^ ( mold lld )
	inspector? ( icu ssl )
	npm? ( ssl )
	system-icu? ( icu )
	system-ssl? ( ssl )
	temporal? ( icu !system-icu )
	system-lief? ( lief )
	x86? ( cpu_flags_x86_sse2 )
	v8-sandbox? ( pointer-compression )
	ppc64? ( !lief )
"

RESTRICT="!test? ( test )"

COMMON_DEPEND=">=app-arch/brotli-1.2.1:=
	dev-db/sqlite:3
	dev-cpp/abseil-cpp:0=
	>=dev-cpp/ada-4.0.0:=
	>=dev-cpp/simdutf-9.2.1-r1:=
	>=dev-libs/libuv-1.52.1:=
	>=dev-libs/simdjson-5.1.1:=
	>=net-dns/c-ares-1.34.9:=
	>=net-libs/nghttp2-1.71.0:=
	>=net-libs/nghttp3-1.19.0:=
	virtual/zlib:=
	system-icu? ( >=dev-libs/icu-78:= )
	system-lief? (
		>=dev-util/lief-0.17.2:=
		<dev-util/lief-1.0.0
	)
	ssl? (
		system-ssl? (
			>=net-libs/ngtcp2-1.26.0:=
			>=dev-libs/openssl-3.5.9:0=
		)
		!system-ssl? ( >=net-libs/ngtcp2-1.25.0:=[-gnutls] )
	)
	!ssl? ( >=net-libs/ngtcp2-1.25.0:= )
	|| (
		sys-devel/gcc:*
		llvm-runtimes/libatomic-stub
	)
"

BDEPEND="${PYTHON_DEPS}
	app-alternatives/ninja
	pax-kernel? ( sys-apps/elfix )
	sys-apps/coreutils
	temporal? ( ${RUST_DEPEND} )
	test? ( net-misc/curl app-arch/unzip )
	mold? ( >=sys-devel/mold-2.0 )
	lld? ( llvm-core/lld )
	virtual/pkgconfig
"

DEPEND="${COMMON_DEPEND}"
RDEPEND="${COMMON_DEPEND}"

# These are measured on a loong machine with -ggdb on, and only checked
# if debugging flags are present in CFLAGS.
#
# The final link consumed a little more than 7GiB alone, so 8GiB is the lower
# limit for memory usage. Disk usage was 19.1GiB for the build directory and
# 1.2GiB for the installed image, so we leave some room for architectures with
# fatter binaries and set the disk requirement to 22GiB.
CHECKREQS_MEMORY="8G"
CHECKREQS_DISK_BUILD="22G"

PATCHES=(
	"${FILESDIR}/${PN}-26.6.0-format-cstdlib.patch"
	"${FILESDIR}/${PN}-26.12.0-v8-climits.patch"
	"${FILESDIR}/${PN}-26.11.1-add-missing-funcational-inc.patch"
	"${FILESDIR}/${PN}-26.10.0-x86-SSE2-fix.patch"
	"${FILESDIR}/${PN}-26.14.0-simdutf-use-system-header.patch"
	"${FILESDIR}/${PN}-12.22.5-shared_c-ares_nameser_h.patch"
	"${FILESDIR}/${PN}-26.11.1-include-EACCES-in-mkdir-test.patch"
	"${FILESDIR}/${PN}-22.2.0-global-npm-config.patch"
	"${FILESDIR}/${PN}-26.2.0-lto-update.patch"
	"${FILESDIR}/${PN}-19.3.0-v8-oflags.patch"
)

pkg_pretend() {
	if [[ ${MERGE_TYPE} != "binary" ]]; then
		if is-flagq "-g*" && ! is-flagq "-g*0" ; then
			einfo "Checking for sufficient disk space and memory to build ${PN} with debugging CFLAGS"
			check-reqs_pkg_pretend
		fi
	fi
	( use x86 && ! use cpu_flags_x86_sse2 ) && \
		die "Your CPU doesn't support the required SSE2 instruction."

	tc-is-clang && (
		has_version "llvm-runtimes/libgcc" || \
			die "With clang compiler we need libgcc as the support lib.\nPlease install 'llvm-runtimes/libgcc'"
		has_version "llvm-runtimes/libatomic-stub" || \
			die "With clang compiler we need atomic as the support lib.\nPlease install 'llvm-runtimes/libatomic-stub'"
	)
	if use system-icu; then
		ewarn "The ES2026 'Temporal' datetime feature/object is not available when using system-icu."
		ewarn "Please consider whether this is desirable for your use case."
		ewarn "https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Temporal"
	fi

	use temporal && rust_pkg_setup
}

pkg_setup() {
	python-any-r1_pkg_setup
	linux-info_pkg_setup
}

is_flagq_last() {
	local flag="${1}"
	local olast=$(echo "${CFLAGS}" | grep -o -E -e "-O(0|g|1|z|s|2|3|4|fast)" | tr " " "\n" | tail -n 1)
	einfo "CFLAGS:\t${CFLAGS}"
	einfo "olast:\t${olast}"
	[[ "${flag}" == "${olast}" ]] && return 0
	return 1
}

src_prepare() {
	tc-export AR CC CXX PKG_CONFIG
	export V=1
	export CONFIGURATION="Release"

	# Fix compilation on Darwin
	# https://code.google.com/p/gyp/issues/detail?id=260
	sed -i -e '/append("-arch")/{N;d;}' tools/gyp/pylib/gyp/xcode_emulation.py || die

	# Proper libdir, hat tip @ryanpcmcquen https://github.com/iojs/io.js/issues/504
	local LIBDIR=$(get_libdir)
	sed -i -e "s|lib/|${LIBDIR}/|g" tools/install.py || die
	sed -i -e "s/'lib'/'${LIBDIR}'/" deps/npm/lib/npm.js || die

	# Avoid writing a depfile, not useful
	sed -i -e "/DEPFLAGS =/d" tools/gyp/pylib/gyp/generator/make.py || die

	sed -i -e "/'-O3'/d" common.gypi node.gypi || die

	# debug builds. change install path, remove optimisations and override buildtype
	if use debug; then
		sed -i -e "s|out/Release/|out/Debug/|g" tools/install.py || die
		BUILDTYPE=Debug
	fi

	# We need to disable mprotect on two files when it builds Bug 694100.
	use pax-kernel &&
		PATCHES+=( "${FILESDIR}"/${PN}-24.1.0-paxmarking.patch )

	use ppc64 &&
		PATCHES+=(	"${FILESDIR}/${PN}-24.11.1-restore-ppc64be.patch" )

	default

	local FP=(
		$(grep -l -r -e "-O3" $(find deps/openssl -name "*.gn*" -o -name "*gyp*"))
		common.gypi
		deps/llhttp/common.gypi
		deps/uv/common.gypi
		node.gypi
	)

	# -O3 removal breaks _FORITIFY_SOURCE
	local a1="-O3"
	local r1="-O2"
	local a2="-O2"
	local r2="-O3"
	local oflag="-O3"
	if is_flagq_last '-O0'; then
		oflag="-O0"
	elif is_flagq_last '-Og'; then
		oflag="-Og"
	elif is_flagq_last '-O1'; then
		oflag="-O1"
	elif is_flagq_last '-O2'; then
		oflag="-O2"
	elif is_flagq_last '-O3'; then
		oflag="-O3 "
	elif is_flagq_last '-O4'; then
		oflag="-O4 "
	elif is_flagq_last '-Ofast'; then
		oflag="-Ofast"
	elif is_flagq_last '-Os'; then
		oflag="-Os"
	elif is_flagq_last '-Oz'; then
		oflag="-Oz"
	fi

	sed -i -e "s|- O3|${oflag}|g" ${FP[@]} || die
	a1="${oflag}"
	a2="${oflag}"

	sed -i \
		-e "s|__OFLAGS_A1__|${a1}|g" \
		-e "s|__OFLAGS_R1__|${r1}|g" \
		-e "s|__OFLAGS_A2__|${a2}|g" \
		-e "s|__OFLAGS_R2__|${r2}|g" \
		tools/v8_gypfiles/toolchain.gypi \
		|| die

	# debug builds. change install path, remove optimisations and override buildtype
	if use debug; then
		sed -i -e "s|out/Release/|out/Debug/|g" tools/install.py || die
		CONFIGURATION="Debug"
	fi

	# All this test does is check if the npm CLI produces warnings of any sort,
	# failing if it does. Overkill, much? Especially given one possible warning
	# is that there is a newer version of npm available upstream (yes, it does
	# use the network if available), thus making it a real possibility for this
	# test to begin failing one day even though it was fine before.
	rm -f "test/parallel/test-release-npm.js"

	if [[ "${NM}" == "llvm-nm" ]] ; then
		# llvm-nm: error: : --format value should be one of
		# bsd, posix, sysv, darwin, just-symbols
		einfo "Detected llvm-nm: -f p -> -f posix"
		sed -i -e "s|nm -gD -f p |nm -gD -f posix |g" \
			"deps/npm/node_modules/node-gyp/gyp/pylib/gyp/generator/ninja.py" \
			|| die
		sed -i -e "s|nm -gD -f p |nm -gD -f posix |g" \
			"tools/gyp/pylib/gyp/generator/ninja.py" \
			|| die
	fi
}

src_configure() {
	export ENINJA_BUILD_DIR="out/"$(usex debug "Debug" "Release")

	xdg_environment_reset

	# LTO compiler flags are handled by configure.py itself
	filter-lto
	# The warnings are *so* noisy and make build.logs massive
	append-cxxflags $(test-flags-CXX -Wno-template-id-cdtor)

	# LTO compiler flags are handled by configure.py itself
	filter-flags \
		'-flto*' \
		'-fprofile*' \
		'-fuse-ld*'
	# GCC with -ftree-vectorize miscompiles node's exception handling code
	# causing it to fail to catch exceptions sometimes
	# https://gcc.gnu.org/bugzilla/show_bug.cgi?id=116057
	tc-is-gcc && append-cxxflags -fno-tree-vectorize
	# https://bugs.gentoo.org/931514
	use arm64 && append-flags $(test-flags-CXX -mbranch-protection=none)
	# nodejs unconditionally links to libatomic #869992
	# specifically it requires __atomic_is_lock_free which
	# is not yet implemented by sys-libs/compiler-rt (see
	# https://reviews.llvm.org/D85044?id=287068), therefore
	# we depend on gcc and force using libgcc as the support lib
	tc-is-clang && append-ldflags "--rtlib=libgcc --unwindlib=libgcc"

	local myconf=(
		--ninja
		--shared-ada
		--shared-brotli
		--shared-cares
		--shared-libuv
		--shared-nghttp2
		--shared-nghttp3
		--shared-ngtcp2
		--shared-simdjson
		--shared-simdutf
		--shared-sqlite
		--shared-zlib
		--shared-ffi
		--shared-zstd
		--shared-abseil
	)
	if ! use asm && ! use system-ssl ; then
		myconf+=( --openssl-no-asm )
	fi
	use debug && myconf+=( --debug )
	if use lto; then
		myconf+=( --enable-lto )
		use lld && myconf+=( --with-thinlto )
		use mold && myconf+=( --with-moldlto )
	else
		use mold && append-ldflags -fuse-ld=mold
		use lld && append-ldflags -fuse-ld=lld
	fi
	if use system-lief ; then
		myconf+=(
			--shared-lief
			--shared-lief-includes="/usr/include"
			--shared-lief-libpath="/usr/$(get_libdir)"
		)
	fi
	if use system-icu; then
		# No Temporal support: https://github.com/nodejs/node/issues/62676
		myconf+=(
			--with-intl=system-icu
		)
	elif use icu; then
		# Full embedded ICU (Temporal works)
		myconf+=( --with-intl=full-icu )
	else
		# Default embedded subset (Temporal works, saves space over full-icu)
		myconf+=( --with-intl=small-icu )
	fi
	#use system-llhttp || myconf+=( --without-system-llhttp )
	use lief || myconf+=( --without-lief )
	use inspector || myconf+=( --without-inspector )
	use npm || myconf+=( --without-npm )
	use snapshot || myconf+=( --without-node-snapshot )
	if use ssl; then
		use system-ssl && myconf+=( --shared-openssl --openssl-use-def-ca-store )
	else
		myconf+=( --without-ssl )
	fi
	if use fips ; then
		myconf+=( --openssl-is-fips )
	fi
	if [[ -n "${NODEJS_OPENSSL_DEFAULT_LIST_CORE}" ]] ; then
		myconf+=( --openssl-default-cipher-list=${NODEJS_OPENSSL_DEFAULT_LIST_CORE} )
	fi
	use jit || myconf+=( --v8-lite-mode )
	if use jit && use debug && has_version "dev-debug/gdb" ; then
		myconf+=( --gdb )
	fi

	if use amd64 || use arm64 ; then
		use pointer-compression && myconf+=( --experimental-enable-pointer-compression )
	fi
	! use temporal && myconf+=( --v8-disable-temporal-support )
	use quic && myconf+=( --experimental-quic )
	use v8-sandbox && myconf+=( --experimental-pointer-compression-shared-cage )
	if use kernel_linux && linux_chkconfig_present "TRANSPARENT_HUGEPAGE" ; then
		myconf+=( --v8-enable-hugepage )
	fi

	local myarch=""
	case "${ARCH}:${ABI}" in
		*:amd64) myarch="x64";;
		*:arm) myarch="arm";;
		*:arm64) myarch="arm64";;
		loong:lp64*) myarch="loong64";;
		riscv:lp64*) myarch="riscv64";;
		*:ppc64) myarch="ppc64";;
		*:x32) myarch="x32";;
		*:x86) myarch="ia32";;
		*) myarch="${ABI}";;
	esac

	GYP_DEFINES="linux_use_gold_flags=0
		linux_use_bundled_binutils=0
		linux_use_bundled_gold=0" \
	"${EPYTHON}" configure.py \
		--prefix="${EPREFIX}"/usr \
		--dest-cpu=${myarch} \
		"${myconf[@]}" || die

	# Prevent double build on install.
	sed -i -e "s|^install: all|install: |g" "Makefile" || die
}

src_compile() {
	export NINJA_ARGS=" $(get_NINJAOPTS)"
	eninja -C out/Release
	# There's just a plain make target for the FFI tests, and it doesn't support ninja.
	use test && emake build-ffi-tests
}

src_install() {
	local LIBDIR="${ED}/usr/$(get_libdir)"
	default

	pax-mark -m "${ED}"/usr/bin/node

	# set up a symlink structure that node-gyp expects..
	dodir /usr/include/node/deps/{v8,uv}
	dosym . /usr/include/node/src
	for var in deps/{uv,v8}/include; do
		dosym ../.. /usr/include/node/${var}
	done

	if use doc; then
		docinto html
		dodoc -r "${S}"/doc/*
	fi

	if use npm; then
		keepdir /etc/npm
		echo "NPM_CONFIG_GLOBALCONFIG=${EPREFIX}/etc/npm/npmrc" > "${T}"/50npm
		doenvd "${T}"/50npm

		# Install bash completion for `npm`
		local tmp_npm_completion_file="$(TMPDIR="${T}" mktemp -t npm.XXXXXXXXXX)"
		"${ED}/usr/bin/npm" completion > "${tmp_npm_completion_file}"
		newbashcomp "${tmp_npm_completion_file}" npm

		# Move man pages
		use man && doman "${LIBDIR}"/node_modules/npm/man/man{1,5,7}/*

		# Clean up
		rm -f "${LIBDIR}"/node_modules/npm/{.mailmap,.npmignore,Makefile}
		rm -rf "${LIBDIR}"/node_modules/npm/{doc,html,man}

		local find_exp="-or -name"
		local find_name=()
		for match in "AUTHORS*" "CHANGELOG*" "CONTRIBUT*" "README*" \
			".travis.yml" ".eslint*" ".wercker.yml" ".npmignore" \
			"*.md" "*.markdown" "*.bat" "*.cmd"; do
			find_name+=( ${find_exp} "${match}" )
		done

		# Remove various development and/or inappropriate files and
		# useless docs of dependend packages.
		# Strict match for LICENSE files to avoid purging actual logic (e.g. license.js)
		# which breaks npm.
		find "${LIBDIR}"/node_modules \
			\( -type d -name examples \) -or \( -type f \( \
				\( -iname "LICEN?E*" -not -name "*.js" -not -name "*.json" \) \
				"${find_name[@]}" \
			\) \) -exec rm -rf "{}" \;
	fi

	mv "${ED}"/usr/share/doc/node "${ED}"/usr/share/doc/${PF} || die
}

src_test() {
	local drop_tests=(
		test/parallel/test-blocklist.js
		test/parallel/test-dns.js
		test/parallel/test-dns-resolveany-bad-ancount.js
		test/parallel/test-dns-setserver-when-querying.js
		test/parallel/test-dotenv.js
		test/parallel/test-fs-mkdir.js
		test/parallel/test-fs-read-stream.js
		test/parallel/test-fs-utimes-y2K38.js
		test/parallel/test-fs-watch-recursive-add-file.js
		test/parallel/test-http2-client-set-priority.js
		test/parallel/test-http2-priority-event.js
		test/parallel/test-process-euid-egid.js
		test/parallel/test-process-get-builtin.mjs
		test/parallel/test-process-initgroups.js
		test/parallel/test-process-setgroups.js
		test/parallel/test-process-uid-gid.js
		test/parallel/test-release-npm.js
		test/parallel/test-permission-sqlite.js
		# Unreliable when using system libraries and ASLR.
		# The variations between snapshot generation passes appear limited to memory
		# allocation pointers leaking into the serialised V8 blob array; the actual
		# bytecode and engine structures remain consistently... consistent.
		test/parallel/test-snapshot-reproducible.js
		test/parallel/test-socket-write-after-fin-error.js
		test/parallel/test-strace-openat-openssl.js
		test/parallel/test-x509-escaping.js
		test/parallel/test-util-styletext.js
		test/parallel/test-util-styletext-hex.js
		test/sequential/test-tls-session-timeout.js
		test/sequential/test-util-debug.js
		test/sequential/test-watch-mode.mjs
	)

	if has_version "sys-libs/zlib-ng" ; then
		elog "Some tests will be skipped due to being known to fail with sys-libs/zlib-ng"
		elog
		drop_tests+=( test/parallel/test-process-versions.js )
		drop_tests+=( test/parallel/test-zlib-zip-interop.js )
		elog
	fi

	# Skip the ZIP interop test when system unzip lacks natspec
	# (zipinfo can't handle the Unicode filename otherwise)
	if ! has_version "app-arch/unzip[natspec]" ; then
		elog "Skipping test-zlib-zip-interop.js: system unzip was built without natspec"
		drop_tests+=( test/parallel/test-zlib-zip-interop.js )
	fi

	use inspector ||
		drop_tests+=(
			test/parallel/test-inspector-emit-protocol-event.js
			test/parallel/test-inspector-network-arbitrary-data.js
			test/parallel/test-inspector-network-domain.js
			test/parallel/test-inspector-network-fetch.js
			test/parallel/test-inspector-network-http.js
			test/sequential/test-watch-mode.mjs
		)
	rm -f "${drop_tests[@]}" || die "disabling tests failed"

	if has usersandbox ${FEATURES}; then
		rm -f "${S}/test/parallel/test-fs-mkdir.js"
		ewarn
		ewarn "You are emerging ${PN} with 'usersandbox' enabled. Excluding tests known"
		ewarn "to fail in this mode.  For full test coverage, emerge =${CATEGORY}/${PF}"
		ewarn "with 'FEATURES=-usersandbox'."
		ewarn
	fi

	"out/${CONFIGURATION}/cctest" || die
	"${EPYTHON}" \
		"tools/test.py" \
		--mode="${CONFIGURATION,,}" \
		--flaky-tests="dontcare" \
		-J \
		message \
		parallel \
		sequential \
		|| die
}

pkg_postinst() {
	if use npm; then
		ewarn "remember to run: source /etc/profile if you plan to use nodejs"
		ewarn "in your current shell"
	fi

	if use system-icu; then
		ewarn ""
		ewarn "Node.js was built with USE='system-icu'."
		ewarn "The JavaScript 'Temporal' API has been disabled."
		ewarn "If you need full ES2026+ compliance, rebuild with USE='-system-icu'."
		ewarn ""
	fi
}
