#!/bin/sh
# shims.sh - small Puppy-isms JWMDesk expects on KLV-Boxer-xlibre.
#
#   /etc/DISTRO_SPECS            sourced by JWMDesk for name/version/arch
#   /usr/local/bin/default*      launcher wrappers (browser, editor, terminal,
#                                file manager, media player, image viewer, ...)
#   /usr/local/bin/set_bg        JWMDesk background helper on PATH
#
# Nothing is overwritten: re-run it any time after installing a new
# browser/editor/etc. and it fills in whatever is still missing.
#
# Overridable for testing:  ETC_DIR=... BINDIR=... OSREL=... ./shims.sh

DESTROOT=${DESTROOT:-}
ETC_DIR=${ETC_DIR:-$DESTROOT/etc}
BINDIR=${BINDIR:-$DESTROOT/usr/local/bin}
OSREL=${OSREL:-$DESTROOT/etc/os-release}
APPDIR=${APPDIR:-$DESTROOT/usr/local/jwmdesk}

mkdir -p "$ETC_DIR" "$BINDIR" "$ETC_DIR/xdg/templates" || exit 1

# ---------------------------------------------------------------- DISTRO_SPECS
SPECS="$ETC_DIR/DISTRO_SPECS"
if [ -e "$SPECS" ]; then
    echo "keep   DISTRO_SPECS (exists)"
else
    NAME=""; VER=""
    if [ -r "$OSREL" ]; then
        NAME=$( . "$OSREL" 2>/dev/null; echo "${PRETTY_NAME:-}" )
        VER=$(  . "$OSREL" 2>/dev/null; echo "${VERSION_ID:-}" )
    fi
    [ -n "$NAME" ] || NAME="KLV-Boxer-xlibre"
    [ -n "$VER" ]  || VER="rolling"
    ARCH=$(uname -m)
    cat > "$SPECS" <<EOF
# Minimal DISTRO_SPECS written by JWMDesk's shims.sh for KLV-Boxer-xlibre.
# Edit DISTRO_NAME / DISTRO_VERSION freely; JWMDesk only displays them.
DISTRO_NAME='$NAME'
DISTRO_VERSION='$VER'
DISTRO_FILE_PREFIX='klv'
DISTRO_TARGETARCH='$ARCH'
DISTRO_COMPAT_VERSION='void'
DISTRO_BINARY_COMPAT='void_linux'
EOF
    echo "create DISTRO_SPECS  (name: $NAME, version: $VER, arch: $ARCH)"
fi

# ------------------------------------------------------------ default* wrappers
pick() {
    for c in "$@"; do
        command -v "$c" >/dev/null 2>&1 && { echo "$c"; return; }
    done
}

# mkwrap <wrapper-name> <candidate> [<candidate> ...]
mkwrap() {
    name=$1; shift
    target="$BINDIR/$name"
    if [ -e "$target" ]; then
        echo "keep   $name (exists)"
        return
    fi
    cmd=$(pick "$@")
    if [ -z "$cmd" ]; then
        echo "SKIP   $name (none of these found: $*)"
        return
    fi
    printf '#!/bin/sh\nexec %s "$@"\n' "$cmd" > "$target" && chmod 755 "$target"
    echo "create $name -> $cmd"
}

mkwrap defaultbrowser       firefox firefox-esr chromium palemoon falkon midori xdg-open
mkwrap defaulttexteditor    geany featherpad mousepad leafpad gedit kate
mkwrap defaultfilemanager   roxfiler rox pcmanfm Thunar spacefm xfe
mkwrap defaultterminal      lxterminal urxvt xterm sakura roxterm
mkwrap defaultmediaplayer   mpv vlc celluloid smplayer
mkwrap defaultimageviewer   viewnior gpicview geeqie ristretto
mkwrap defaultwordprocessor abiword lowriter libreoffice
mkwrap defaultspreadsheet   gnumeric localc libreoffice
mkwrap defaultpaint         mtpaint gimp krita pinta
mkwrap defaultemail         thunderbird claws-mail sylpheed
mkwrap defaultchat          hexchat pidgin
mkwrap defaultconnect       nm-connection-editor nmtui
mkwrap defaultcalendar      osmo gnome-calendar korganizer
mkwrap defaultprocessmanager lxtask pprocess xfce4-taskmanager gnome-system-monitor
mkwrap defaulthtmlviewer    firefox firefox-esr chromium xdg-open

# set_bg wrapper (qwallpaper and the Wallpaper buttons call it by name).
# Point it at the KLV shim that writes ROX-Filer2's desktop.conf; the original
# helper delegates to that shim as well, so an older wrapper keeps working.
target="$APPDIR/klv/set_bg"
[ -f "$target" ] || target="$APPDIR/set_bg"
if [ -e "$BINDIR/set_bg" ]; then
    echo "keep   set_bg (exists)"
elif [ -f "$target" ]; then
    # strip a staging root so the wrapper points at the real location
    run_target=$target
    [ -n "$DESTROOT" ] && run_target=${target#"$DESTROOT"}
    printf '#!/bin/sh\nexec %s "$@"\n' "$run_target" > "$BINDIR/set_bg" && chmod 755 "$BINDIR/set_bg"
    echo "create set_bg -> $run_target"
fi

# ------------------------------------------------------ report missing helpers
echo
missing=""
for t in rsvg-convert convert jq wmctrl; do
    command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
done
if [ -n "$missing" ]; then
    echo "Still missing tools:$missing"
    echo "On Void, these come from:  xbps-install -S librsvg-utils ImageMagick jq wmctrl"
fi
