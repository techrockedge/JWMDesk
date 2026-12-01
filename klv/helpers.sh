#!/bin/sh
# helpers.sh - install the small gtkdialog helpers JWMDesk calls and the
# Puppy-style icon paths some of its scripts still reference.
#
#   /usr/lib/gtkdialog/xml_button-icon
#   /usr/lib/gtkdialog/xml_scalegrip
#   /usr/share/pixmaps/puppy/{clock_countdown,country_timezone,internet}.svg
#   /usr/local/lib/X11/pixmaps            (Puppy path, used by tray presets)
#   ~/.gtkrc-2.0                          (empty, stops GTK2 warnings)
#
# Overridable for testing:  DESTROOT=/some/dir HOME=... ./helpers.sh

DESTROOT=${DESTROOT:-}
HOME=${HOME:-/root}
REPO=$(cd "$(dirname "$0")/.." && pwd)
GD="$DESTROOT/usr/lib/gtkdialog"
PX="$DESTROOT/usr/share/pixmaps/puppy"
APPDIR="$DESTROOT/usr/local/jwmdesk"
mkdir -p "$GD" "$PX" "$DESTROOT/usr/local/lib/X11/pixmaps" || exit 1

# partview on KLV ships the same two helpers with a #!/bin/ash shebang.
# Overwriting a file owned by another package makes xbps-pkgdb report it as
# modified, so keep a working copy and only replace a broken one.
interp_ok() {
    [ -f "$1" ] || return 1
    i=$(sed -n '1s/^#![[:space:]]*//p' "$1" | awk '{print $1}')
    [ -n "$i" ] && [ -x "$i" ]
}

for f in xml_button-icon xml_scalegrip; do
    src="$REPO/klv/gtkdialog/$f"
    [ -f "$src" ] || continue
    if interp_ok "$GD/$f"; then
        echo "keep   $GD/$f (exists)"
    else
        cp -f "$src" "$GD/$f"
        chmod 755 "$GD/$f"
        echo "create $GD/$f"
    fi
done

# icons the Time tab / psync look up in the Puppy stock location
for i in clock_countdown country_timezone; do
    src="$APPDIR/jwm_menu_icons/$i.svg"
    if [ ! -e "$PX/$i.svg" ] && [ -e "$src" ]; then
        ln -sf "/usr/local/jwmdesk/jwm_menu_icons/$i.svg" "$PX/$i.svg"
        echo "link   $PX/$i.svg"
    fi
done
if [ ! -e "$PX/internet.svg" ]; then
    src=$(find "$DESTROOT/usr/share/icons" -name 'web-browser.svg' 2>/dev/null | head -n 1)
    [ -z "$src" ] && src=$(find "$DESTROOT/usr/share/icons" -name 'web-browser.png' 2>/dev/null | head -n 1)
    [ -z "$src" ] && [ -e "$APPDIR/jwm_menu_icons/internet.png" ] && src="$APPDIR/jwm_menu_icons/internet.png"
    [ -n "$src" ] && ln -sf "$src" "$PX/internet.svg" && echo "link   $PX/internet.svg -> $src"
fi

# JWMDesk's theme tools grep this file; an empty one is harmless
[ -e "$HOME/.gtkrc-2.0" ] || { : > "$HOME/.gtkrc-2.0" && echo "create $HOME/.gtkrc-2.0 (empty)"; }
