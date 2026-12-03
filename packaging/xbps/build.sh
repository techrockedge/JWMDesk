#!/bin/sh
# build.sh - build an installable JWMDesk .xbps package for KLV-Boxer-xlibre.
#
# Usage:
#   sh packaging/xbps/build.sh                   build into packaging/xbps/out/
#   OUTDIR=/tmp/repo sh packaging/xbps/build.sh  build somewhere else
#   REV=2 sh packaging/xbps/build.sh             bump the package revision
#   ARCH=aarch64 sh packaging/xbps/build.sh      other architecture
#
# The result is a ready-to-use local repository:
#   out/jwmdesk-3.6_1.x86_64.xbps
#   out/x86_64-repodata
#
# On the target machine, copy this directory over and install from it:
#   xbps-install -y --repository=/path/to/out jwmdesk
#
# or register it permanently in /etc/xbps.d/20-jwmdesk.conf:
#   repository=/path/to/out
#   xbps-install -S -y jwmdesk
#
# Requires xbps (xbps-create, xbps-rindex).

set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
OUTDIR=${OUTDIR:-$HERE/out}
REV=${REV:-1}
ARCH=${ARCH:-$(uname -m)}
COMP=${COMP:-zstd}

VERSION=$(sed -n 's/^VERSION="\(.*\)"$/\1/p' "$REPO/usr/local/jwmdesk/jwmdesk" | head -n 1)
[ -n "${VERSION:-}" ] || {
    echo "error: cannot read VERSION from usr/local/jwmdesk/jwmdesk" >&2
    exit 1
}

PKGVER="jwmdesk-${VERSION}_${REV}"
STAGE="$OUTDIR/.stage-$PKGVER"

# Only packages that exist in the official Void repositories are listed here.
# gtkdialog, Xdialog, rox/rox-filer2 and partview ship with KLV itself; the
# install hook checks for them instead of forcing a dependency that may not
# resolve on every mirror.
# xbps-src normalises run_depends to "name>=0"; unversioned entries make
# xbps-install 0.60 fail with "can't guess pkgname for dependency".
DEPENDS="bash>=0 jwm>=0 jgmenu>=0 librsvg-utils>=0 ImageMagick>=0 jq>=0
wmctrl>=0 xdg-utils>=0 bc>=0 gawk>=0 gettext>=0 procps-ng>=0 xset>=0
xrandr>=0 xmessage>=0"

echo "JWMDesk xbps build"
echo "  source  : $REPO"
echo "  package : $PKGVER ($ARCH)"
echo "  output  : $OUTDIR"
echo

command -v xbps-create >/dev/null 2>&1 || { echo "error: xbps-create not found" >&2; exit 1; }
command -v xbps-rindex >/dev/null 2>&1 || { echo "error: xbps-rindex not found" >&2; exit 1; }

rm -rf "$STAGE"
mkdir -p "$STAGE" "$OUTDIR"

# 1. application tree -------------------------------------------------------
cp -a "$REPO/usr" "$STAGE/"

# dcontrol is its own KLV package and owns /usr/local/dcontrol plus its
# .desktop file; shipping a second copy would be a file conflict.  JWMDesk
# picks the screen-control panel up from there when it is installed.
rm -rf "$STAGE/usr/local/dcontrol"
rm -f "$STAGE/usr/share/applications/dcontrol.desktop"

# 2. KLV helper scripts, kept beside the app so they can be re-run later -----
mkdir -p "$STAGE/usr/local/jwmdesk/klv"
cp -a "$REPO/klv/." "$STAGE/usr/local/jwmdesk/klv/"

# 3. desksetup profile template (INSTALL copies it into $HOME when missing) --
mkdir -p "$STAGE/usr/share/jwmdesk"
cp -a "$REPO/root/.desksetup/desk.conf" "$STAGE/usr/share/jwmdesk/desk.conf"

# 4. xbps install/remove hooks ---------------------------------------------
install -m 755 "$HERE/INSTALL" "$STAGE/INSTALL"
install -m 755 "$HERE/REMOVE"  "$STAGE/REMOVE"

# 5. permissions ------------------------------------------------------------
chmod 755 "$STAGE"/usr/local/bin/* "$STAGE"/usr/bin/* "$STAGE"/usr/sbin/* 2>/dev/null || true
chmod 755 "$STAGE"/usr/local/jwmdesk/klv/*.sh "$STAGE"/usr/local/jwmdesk/klv/set_bg \
          "$STAGE"/usr/local/jwmdesk/klv/gtkdialog/* 2>/dev/null || true

# 6. build -----------------------------------------------------------------
(cd "$OUTDIR" && xbps-create \
    -A "$ARCH" \
    -n "$PKGVER" \
    -s "JWM configuration tool for KLV-Boxer-xlibre (JWM + ROX-Filer2 + jgmenu)" \
    -S "JWMDesk ${VERSION} is a GTK dialog front end for the JWM window manager:
menus, tray, taskbar, pager, window buttons and title bars, themes, desktop
launchers, wallpaper, clock, time zone and default applications.

This build adds the KLV (Void Linux) port: jgmenu instead of the JWM root
menu, ROX-Filer2 pinboard wallpaper handling, Void timezone helpers, safe
menu regeneration and a Default Applications chooser." \
    -H "https://github.com/techrockedge/JWMDesk" \
    -l "GPL-3.0-or-later" \
    -m "JWMDesk KLV port" \
    -D "$DEPENDS" \
    -t "x11 desktop" \
    --compression "$COMP" \
    "$STAGE")

xbps-rindex -a "$OUTDIR/$PKGVER.$ARCH.xbps" >/dev/null
rm -rf "$STAGE"

echo
echo "Built: $OUTDIR/$PKGVER.$ARCH.xbps"
echo "Copy the directory to the target, then run:"
echo "  xbps-install -y --repository=/path/to/$(basename "$OUTDIR") jwmdesk"
echo "  jwm -restart"
echo "  jwmdesk"
