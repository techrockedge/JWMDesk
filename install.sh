#!/bin/sh
# install.sh - install JWMDesk on KLV-Boxer-xlibre (Void Linux + JWM +
# ROX-Filer2 + jgmenu).
#
# Usage:
#   sudo sh install.sh                 install into /
#   DESTROOT=/tmp/root sh install.sh   stage into another root (testing)
#
# What it does
#   1. backs up the existing JWM configuration
#   2. copies the repo's usr/ tree into /usr
#   3. installs the gtkdialog helpers and Puppy icon paths JWMDesk expects
#   4. writes /etc/DISTRO_SPECS and the default* launcher wrappers if missing
#   5. splits a flat ~/.jwmrc into the include layout JWMDesk expects
#   6. fixes tray icons that point at Puppy-only pixmap paths
#
# Safe to re-run: user preferences and existing wrappers are not overwritten.

set -u

SRC=$(cd "$(dirname "$0")" && pwd)
DESTROOT=${DESTROOT:-}
HOME=${HOME:-/root}

if [ -z "$DESTROOT" ] && [ "$(id -u)" != "0" ]; then
    echo "Run as root (or set DESTROOT to stage into another root)." >&2
    exit 1
fi

[ -d "$SRC/usr/local/jwmdesk" ] || {
    echo "Can't find $SRC/usr/local/jwmdesk - run this from the repo." >&2
    exit 1
}

echo "JWMDesk install"
echo "  repo      : $SRC"
echo "  destination: ${DESTROOT:-/}"
echo

# ------------------------------------------------------------------ 1. backup
STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP="$HOME/jwmdesk-backup-$STAMP.tar.gz"
FILES=""
for f in "$HOME/.jwmrc" "$HOME/.jwmrc-tray" "$HOME/.jwmrc.pre-jwmdesk" "$HOME/.jwm" \
         "$DESTROOT/etc/xdg/templates" "$DESTROOT/etc/DISTRO_SPECS"; do
    [ -e "$f" ] && FILES="$FILES $f"
done
if [ -n "$FILES" ]; then
    tar -czf "$BACKUP" $FILES 2>/dev/null && echo "backup : $BACKUP"
fi

# -------------------------------------------------------------------- 2. copy
# Main application tree.  Preferences and the .jcc defaults are only added
# when missing, so re-running does not reset the user's choices.
copy_tree() { # copy_tree <relative-dir> [no-clobber]
    rel=$1
    [ -d "$SRC/$rel" ] || return 0
    mkdir -p "$DESTROOT/$rel" || exit 1
    if [ "${2:-}" = "keep" ]; then
        cp -an "$SRC/$rel/." "$DESTROOT/$rel/" 2>/dev/null
    else
        cp -a "$SRC/$rel/." "$DESTROOT/$rel/" 2>/dev/null
    fi
}

# jwmdesk: update code, keep preferences and .jcc settings
mkdir -p "$DESTROOT/usr/local/jwmdesk"
for item in "$SRC"/usr/local/jwmdesk/* "$SRC"/usr/local/jwmdesk/.jcc; do
    [ -e "$item" ] || continue
    name=${item##*/}
    case "$name" in
        preferences)
            mkdir -p "$DESTROOT/usr/local/jwmdesk/preferences"
            cp -an "$item/." "$DESTROOT/usr/local/jwmdesk/preferences/" 2>/dev/null
            ;;
        .jcc)
            mkdir -p "$DESTROOT/usr/local/jwmdesk/.jcc"
            cp -an "$item/." "$DESTROOT/usr/local/jwmdesk/.jcc/" 2>/dev/null
            ;;
        *)
            cp -a "$item" "$DESTROOT/usr/local/jwmdesk/" 2>/dev/null
            ;;
    esac
done
echo "copied : /usr/local/jwmdesk"

# KLV helper scripts live beside the app so they can be re-run later
# (helpers.sh, shims.sh, migrate.sh, fixicons.sh and the set_bg shim).
mkdir -p "$DESTROOT/usr/local/jwmdesk/klv"
cp -a "$SRC/klv/." "$DESTROOT/usr/local/jwmdesk/klv/" 2>/dev/null
chmod 755 "$DESTROOT"/usr/local/jwmdesk/klv/*.sh "$DESTROOT"/usr/local/jwmdesk/klv/set_bg 2>/dev/null
echo "copied : /usr/local/jwmdesk/klv"

copy_tree usr/local/dcontrol
copy_tree usr/local/desksetup
copy_tree usr/local/bin keep
copy_tree usr/bin keep
copy_tree usr/sbin keep
copy_tree usr/share keep

# make sure the main entry points are executable
for f in "$DESTROOT/usr/local/jwmdesk/jwmdesk" \
         "$DESTROOT/usr/local/jwmdesk/fixmenus" \
         "$DESTROOT/usr/local/jwmdesk/defaultapps" \
         "$DESTROOT/usr/local/bin/jwmdesk" \
         "$DESTROOT/usr/local/bin/set_bg" \
         "$DESTROOT/usr/local/bin/timezone-set" \
         "$DESTROOT/usr/local/bin/set-time-for-puppy" \
         "$DESTROOT/usr/local/bin/set_hwclock_type"; do
    [ -f "$f" ] && chmod 755 "$f"
done

# --------------------------------------------------------------- 3. helpers
DESTROOT="$DESTROOT" HOME="$HOME" sh "$SRC/klv/helpers.sh" || echo "WARNING: helpers.sh failed" >&2

# ----------------------------------------------------------------- 4. shims
DESTROOT="$DESTROOT" sh "$SRC/klv/shims.sh" || echo "WARNING: shims.sh failed" >&2

# ------------------------------------------------- 5. dialog toolkit preference
# JWMDesk builds GTK3-style CSS whenever gtkdialog links GTK3 but defaults to
# the separate GTK2 build if one exists, and GTK2 cannot read that CSS.
PREF="$DESTROOT/usr/local/jwmdesk/.jcc/gtk2-dialog"
GDBIN=$(command -v gtkdialog 2>/dev/null)
if [ -n "$GDBIN" ] && ldd "$GDBIN" 2>/dev/null | grep -qi 'gtk-3'; then
    if [ ! -s "$PREF" ]; then
        mkdir -p "$(dirname "$PREF")" && echo false > "$PREF"
        echo "dialogs: gtkdialog is GTK3, so JWMDesk uses the GTK3 build"
    else
        echo "dialogs: keeping existing preference ($(cat "$PREF"))"
    fi
fi

# -------------------------------------------------------------- 6. migration
if [ -f "$HOME/.jwmrc" ] && ! grep -q 'jwmdesk-migrated' "$HOME/.jwmrc" 2>/dev/null; then
    DESTROOT="$DESTROOT" HOME="$HOME" sh "$SRC/klv/migrate.sh"
else
    [ -f "$HOME/.jwmrc" ] && echo "migrate: $HOME/.jwmrc already split"
fi

# ------------------------------------------------------------- 7. tray icons
TRAY="$HOME/.jwmrc-tray"
[ -f "$TRAY" ] && HOME="$HOME" sh "$SRC/klv/fixicons.sh" "$TRAY"

# --------------------------------------------------------------- 8. summary
echo
echo "Done."
echo "Launch JWMDesk:  /usr/local/jwmdesk/jwmdesk 2>&1 | tee /tmp/jwmdesk.log"
echo "Restart JWM    :  jwm -restart"
[ -f "$BACKUP" ] && echo "Undo config    :  tar -xzf $BACKUP -C /"
echo
missing=""
for t in jwm rox jgmenu_run gtkdialog rsvg-convert convert jq wmctrl; do
    command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
done
[ -n "$missing" ] && echo "Missing tools:$missing"
[ -n "$missing" ] && echo "On Void: xbps-install -S jwm rox jgmenu gtkdialog librsvg-utils ImageMagick jq wmctrl"
