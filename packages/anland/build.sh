TERMUX_PKG_HOMEPAGE=https://github.com/lfdevs/anland-termux
TERMUX_PKG_DESCRIPTION="Anland display daemon for Termux"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@lfdevs"
TERMUX_PKG_VERSION="5.13.4"
TERMUX_PKG_SRCURL=https://github.com/lfdevs/anland-termux/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=SKIP_CHECKSUM
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	$CC $CPPFLAGS $CFLAGS \
		-Wall -Wextra -Wpedantic -std=c11 \
		"$TERMUX_PKG_SRCDIR/termux/anland/anland.c" \
		"$TERMUX_PKG_SRCDIR/termux/anland/common/socket_utils.c" \
		-o anland \
		$LDFLAGS
}

termux_step_make_install() {
	install -Dm700 anland "$TERMUX_PREFIX/bin/anland"
	install -Dm700 "$TERMUX_PKG_SRCDIR/termux/anland/anland-compatible" \
		"$TERMUX_PREFIX/bin/anland-compatible"
}
