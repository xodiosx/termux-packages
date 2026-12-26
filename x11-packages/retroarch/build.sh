TERMUX_PKG_HOMEPAGE=https://www.retroarch.com/
TERMUX_PKG_DESCRIPTION="Frontend for emulators, game engines and media players"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux-user-repository"
TERMUX_PKG_VERSION="1.19.1"
TERMUX_PKG_SRCURL="https://github.com/libretro/RetroArch/archive/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256="504a3a8a6e5861eb43a61be8339f61183e7ea940c1ff68ac2a2f57d35c67f8ff"
TERMUX_PKG_DEPENDS="libandroid-shmem, fontconfig, libzip, libx11, libxrandr, libxext, freetype, pulseaudio, sdl2, sdl2-ttf, libglvnd, ffmpeg, libsixel, zlib, libxcb, vulkan-loader, libwayland, libxkbcommon, libdecor"
TERMUX_PKG_BUILD_DEPENDS="mesa-dev, vulkan-headers, libwayland-protocols"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-ffmpeg
--enable-vulkan
--disable-opengl
--enable-opengles
--enable-egl
--disable-alsa
--enable-pulse
--enable-x11
--enable-sdl2
--enable-microphone
--enable-wayland
"

termux_step_pre_configure() {
	export CROSS_COMPILE="$TERMUX_HOST_PLATFORM-"
	export PKG_CONF_PATH="$PKG_CONFIG"
	export CFLAGS+=" $CPPFLAGS"
	export CXXFLAGS+=" $CPPFLAGS"
	export LDFLAGS+=" -landroid-shmem"

	# Patch linux_common.c for Android Bionic (missing pthread_cancel / pthread_setcancelstate)
	sed -i '1i #include <signal.h>' input/common/linux_common.c
	sed -i 's/pthread_setcancelstate(PTHREAD_CANCEL_DISABLE, NULL);/#ifndef __ANDROID__\n\t\tpthread_setcancelstate(PTHREAD_CANCEL_DISABLE, NULL);\n#endif/' input/common/linux_common.c
	sed -i 's/pthread_setcancelstate(PTHREAD_CANCEL_ENABLE, NULL);/#ifndef __ANDROID__\n\t\tpthread_setcancelstate(PTHREAD_CANCEL_ENABLE, NULL);\n#endif/' input/common/linux_common.c
	sed -i 's/if (pthread_cancel(thread) != 0)/#ifdef __ANDROID__\n      if (pthread_kill(thread, SIGUSR1) != 0)\n#else\n      if (pthread_cancel(thread) != 0)\n#endif/' input/common/linux_common.c

	# Replace POSIX shm_open/shm_unlink with mkstemp/unlink in Termux tmpdir
	sed -i '1i #include <stdlib.h>\n#include <unistd.h>' gfx/common/wayland_common.c
	sed -i 's|if ((fd = shm_open(name, O_RDWR | O_CREAT, 0600)) >= 0)|char tmp_name[] = "'"$TERMUX_PREFIX"'/tmp/retroarch-wl-shm-XXXXXX"; if ((fd = mkstemp(tmp_name)) >= 0)|' gfx/common/wayland_common.c
	sed -i 's|shm_unlink(name);|unlink(tmp_name);|' gfx/common/wayland_common.c
}

termux_step_configure() {
	./configure --prefix="$TERMUX_PREFIX" $TERMUX_PKG_EXTRA_CONFIGURE_ARGS
}
