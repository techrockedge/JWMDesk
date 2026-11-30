#!/bin/sh
# migrate.sh - split a flat ~/.jwmrc into the include layout JWMDesk expects.
#
#   ~/.jwmrc-tray                     <Tray> block(s)
#   ~/.jwm/jwmrc-theme                *Style blocks (Window, Tray, TaskList,
#                                     Pager, Menu, Popup)
#   ~/.jwm/jwmrc-personal             <Key> and <Mouse> bindings
#   /etc/xdg/templates/_root_.jwmrc   template (everything else + <Include>)
#   ~/.jwmrc                          regenerated copy of the template
#
# Safe to re-run: it does nothing if the config is already migrated.  The
# original is kept as ~/.jwmrc.pre-jwmdesk.
#
# Overridable for testing:  HOME=... TEMPLATE=... ./migrate.sh

DESTROOT=${DESTROOT:-}
HOME=${HOME:-/root}
SRC="$HOME/.jwmrc"
JDIR="$HOME/.jwm"
TEMPLATE=${TEMPLATE:-$DESTROOT/etc/xdg/templates/_root_.jwmrc}
BAK="$SRC.pre-jwmdesk"

[ -f "$SRC" ] || { echo "No $SRC found, nothing to migrate."; exit 0; }

if grep -q 'jwmdesk-migrated' "$SRC" 2>/dev/null; then
    echo "$SRC is already migrated."
    exit 0
fi
if [ -f "$HOME/.jwmrc-tray" ] && grep -q 'jwmrc-tray' "$SRC" 2>/dev/null; then
    echo "$SRC already uses the split layout."
    exit 0
fi

mkdir -p "$JDIR" "$(dirname "$TEMPLATE")" || exit 1
[ -f "$BAK" ] || cp -p "$SRC" "$BAK" || exit 1

TRAY="$HOME/.jwmrc-tray"
THEME="$JDIR/jwmrc-theme"
PERS="$JDIR/jwmrc-personal"
TPL="/tmp/jwmdesk-migrate.$$.tpl"

# start each output file with an XML header and <JWM>
for f in "$TRAY" "$THEME" "$PERS"; do
    printf '<?xml version="1.0"?>\n<JWM>\n' > "$f" || exit 1
done
: > "$TPL" || exit 1

awk -v HOME="$HOME" -v TRAY="$TRAY" -v THEME="$THEME" -v PERS="$PERS" -v TPL="$TPL" '
function emit_inc(path) { print "    <Include>" path "</Include>" >> TPL }
{
    line = $0
    # inside a Tray block: copy until its closing tag
    if (intray) {
        print line >> TRAY
        if (line ~ /<\/Tray>/) intray = 0
        next
    }
    # inside a *Style block: copy until its closing tag
    if (instyle) {
        print line >> THEME
        if (index(line, "</" stylename ">")) instyle = 0
        next
    }
    if (line ~ /^[ \t]*<Tray[ >]/) {
        if (!trayinc) { emit_inc(HOME "/.jwmrc-tray"); trayinc = 1 }
        print line >> TRAY
        if (line !~ /<\/Tray>/) intray = 1
        next
    }
    if (line ~ /^[ \t]*<(Window|Tray|TaskList|Pager|Menu|Popup)Style[ >]/) {
        stylename = line
        sub(/^[ \t]*</, "", stylename)
        sub(/[ >].*/, "", stylename)
        if (!themeinc) { emit_inc(HOME "/.jwm/jwmrc-theme"); themeinc = 1 }
        print line >> THEME
        if (!index(line, "</" stylename ">")) instyle = 1
        next
    }
    if (line ~ /^[ \t]*<(Key|Mouse)[ >]/) {
        if (!persinc) { emit_inc(HOME "/.jwm/jwmrc-personal"); persinc = 1 }
        print line >> PERS
        next
    }
    print line >> TPL
}
' "$SRC"

for f in "$TRAY" "$THEME" "$PERS"; do
    printf '</JWM>\n' >> "$f"
done

# mark the template so re-runs are a no-op
sed -i '0,/<JWM>/ s/<JWM>/<JWM>\n<!-- jwmdesk-migrated -->/' "$TPL"

cp -f "$TPL" "$TEMPLATE" || exit 1
cp -f "$TPL" "$SRC" || exit 1
rm -f "$TPL"

echo "Migrated. Original saved as $BAK"
echo "  template : $TEMPLATE"
echo "  main     : $SRC"
echo "  tray     : $TRAY"
echo "  theme    : $THEME"
echo "  personal : $PERS"
echo "Restart JWM (jwm -restart) to load the new layout."
