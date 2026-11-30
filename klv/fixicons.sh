#!/bin/sh
# fixicons.sh - rewrite tray-button icons that JWM cannot find.
#
# Handles both a bare name (icon="utilities-terminal") and a missing absolute
# path (icon="/usr/local/lib/X11/pixmaps/home48.png" on Void).  Puppy's preset
# names are mapped to the equivalent freedesktop icon names.
#
# Usage:  sh fixicons.sh [tray-file]      (default: ~/.jwmrc-tray)
# Then:   jwm -restart
#
# A copy of the original is kept as <tray-file>.pre-fixicons (first run only).

HOME=${HOME:-/root}
TRAY=${1:-$HOME/.jwmrc-tray}
ICONDIRS=${ICONDIRS:-"/usr/share/pixmaps /usr/local/share/pixmaps /usr/share/icons /usr/local/jwmdesk/icons /usr/local/jwmdesk/jwm_menu_icons"}

[ -f "$TRAY" ] || { echo "Can't find $TRAY" >&2; exit 1; }

resolve() {
    ic=$1
    base=${ic##*/}
    base=${base%.*}
    case "$base" in
        ''|hide|none) return ;;
        home48)                  base=user-home ;;
        configuration48|setup48) base=preferences-system ;;
        console48)               base=utilities-terminal ;;
        pc48)                    base=utilities-system-monitor ;;
        edit48)                  base=accessories-text-editor ;;
        word48|spread48)         base=x-office-document ;;
        paint48)                 base=applications-graphics ;;
        www48)                   base=web-browser ;;
        multimedia48)            base=applications-multimedia ;;
        shutdown48)              base=system-shutdown ;;
        drive48)                 base=drive-harddisk ;;
        pet48|install48)         base=system-software-install ;;
        email48)                 base=internet-mail ;;
        chat48)                  base=internet-chat ;;
        connect48)               base=network-wireless ;;
        date48)                  base=x-office-calendar ;;
        desktop)                 base=user-desktop ;;
    esac
    all=$(find $ICONDIRS \( -type f -o -type l \) \
          \( -name "$base.png" -o -name "$base.svg" -o -name "$base.xpm" \) 2>/dev/null)
    pick=$(echo "$all" | grep -aE '/48(x48)?/' | head -n 1)
    [ -z "$pick" ] && pick=$(echo "$all" | grep -aE '/(64|32|128|256)(x[0-9]+)?/|/scalable/' | head -n 1)
    [ -z "$pick" ] && pick=$(echo "$all" | grep -a . | head -n 1)
    echo "$pick"
}

[ -e "$TRAY.pre-fixicons" ] || cp -p "$TRAY" "$TRAY.pre-fixicons"

grep -ao 'icon="[^"]*"' "$TRAY" 2>/dev/null | sed 's/^icon="//; s/"$//' | sort -u |
while IFS= read -r ic; do
    [ -n "$ic" ] || continue
    [ -e "$ic" ] && continue
    full=$(resolve "$ic")
    if [ -n "$full" ]; then
        sed -i "s|icon=\"$ic\"|icon=\"$full\"|g" "$TRAY"
        echo "fixed  $ic -> $full"
    else
        echo "none   no icon file found for '$ic' (left as is)"
    fi
done
echo "Done. Run: jwm -restart"
