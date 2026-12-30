TERMUX_PKG_HOMEPAGE=https://www.mesa3d.org
TERMUX_PKG_DESCRIPTION="Project ChromaOS's standalone Mesa graphics fork housing ChromaVK"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.0.1"
_COMMIT="ae890568af32ad78a8fc07d9e594fab8ae67a1e9"
TERMUX_PKG_SRCURL=(
	https://github.com/Project-ChromaOS/Mesa-Chromaos/archive/${_COMMIT}.tar.gz
	https://gitlab.freedesktop.org/wayland/wayland-protocols/-/releases/1.50/downloads/wayland-protocols-1.50.tar.xz
)
TERMUX_PKG_SHA256=(
	SKIP_CHECKSUM
	4460c20cfcf68b994a5ee206ed15fc19ad312f16c96075186e83b0e3f4aa48a5
)
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="libandroid-shmem, libc++, libexpat, libwayland, libx11, libxcb, libxshmfence, vulkan-loader, xcb-util-keysyms, zlib, zstd"
TERMUX_PKG_BUILD_DEPENDS="glslang, libclc, libwayland-cross-scanner, libwayland-protocols, libxrandr, llvm, llvm-tools, mlir, spirv-tools, xcb-util-keysyms, xorgproto"
TERMUX_PKG_EXCLUDED_ARCHES="i686, x86_64"
TERMUX_PKG_RM_AFTER_INSTALL="share/drirc.d"

# FIXME: Set `shared-llvm` to disabled if possible
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--cmake-prefix-path $TERMUX_PREFIX
-Dplatforms=x11,wayland
-Dvulkan-drivers=freedreno
-Dfreedreno-kmds=kgsl
-Dgallium-drivers=
-Dgallium-va=disabled
-Dgallium-mediafoundation=disabled
-Dvulkan-layers=
-Dgles1=disabled
-Dgles2=disabled
-Dopengl=false
-Dgbm=disabled
-Dglx=disabled
-Dxlib-lease=disabled
-Degl=disabled
-Dglvnd=disabled
-Dintel-rt=disabled
-Dmicrosoft-clc=disabled
-Dllvm=disabled
-Dshared-llvm=disabled
-Dvalgrind=disabled
-Dbuild-tests=false
-Dlibunwind=disabled
-Dlmsensors=disabled
-Dandroid-libbacktrace=disabled
"

termux_step_post_get_source() {
	# Keep Mesa's subproject packagefiles for generated Rust crate overlays.
	mv wayland-protocols-1.50 subprojects/wayland-protocols-1.50
}

termux_step_pre_configure() {
	termux_setup_cmake
	termux_setup_rust

	: "${CARGO_HOME:=${HOME}/.cargo}"
	export CARGO_HOME

	cargo install --force --locked bindgen-cli
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "false" ]]; then
		export BINDGEN_EXTRA_CLANG_ARGS="--sysroot ${TERMUX_STANDALONE_TOOLCHAIN}/sysroot"
		case "${TERMUX_ARCH}" in
		arm) BINDGEN_EXTRA_CLANG_ARGS+=" --target=arm-linux-androideabi${TERMUX_PKG_API_LEVEL}" ;;
		*) BINDGEN_EXTRA_CLANG_ARGS+=" --target=${TERMUX_ARCH}-linux-android${TERMUX_PKG_API_LEVEL}" ;;
		esac
	fi

	CPPFLAGS+=" -D__USE_GNU"
	LDFLAGS+=" -landroid-shmem"

	_WRAPPER_BIN=$TERMUX_PKG_BUILDDIR/_wrapper/bin
	mkdir -p $_WRAPPER_BIN
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		sed 's|@CMAKE@|'"$(command -v cmake)"'|g' \
			$TERMUX_PKG_BUILDER_DIR/cmake-wrapper.in \
			> $_WRAPPER_BIN/cmake
		chmod 0700 $_WRAPPER_BIN/cmake
		termux_setup_wayland_cross_pkg_config_wrapper
	fi
	export LLVM_CONFIG="${TERMUX_PREFIX}/bin/llvm-config"
	export PATH="${_WRAPPER_BIN}:${CARGO_HOME}/bin:${PATH}"
}

termux_step_post_configure() {
	rm -f "$_WRAPPER_BIN/cmake"
}

termux_step_make_install() {
	# The fallback protocols are build inputs; libwayland-protocols owns their installed files.
	$TERMUX_MESON install --no-rebuild --skip-subprojects=wayland-protocols
}

termux_step_post_make_install() {
	unset BINDGEN_EXTRA_CLANG_ARGS LLVM_CONFIG
}
