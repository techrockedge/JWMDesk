# JWMDesk

JWM Configuration Manager (v3.6 by radky), ported to run on
**KLV-Boxer-xlibre** — Void Linux with JWM 2.4.x, a ROX-Filer2 pinboard and
jgmenu — while remaining usable on Puppy Linux and EasyOS.

## What is different in this port

The original JWMDesk assumes Puppy Linux: a Puppy root menu, `fixmenus`,
`pmount`, `yaf-splash`, `/etc/DISTRO_SPECS`, the `/usr/local/lib/X11/pixmaps`
icon tree and a long list of `wizardwizard` helpers. This tree keeps those
paths working when they exist and adds native fallbacks when they do not:

* **Distro detection** — `jwmdesk` sets `KLV` and `JGMENU` from
  `/etc/os-release` / `/etc/DISTRO_SPECS`. Puppy and EasyOS keep their original
  behaviour.
* **jgmenu** — on KLV the Menus tab shows jgmenu settings instead of a JWM
  root-menu editor, and the JWM-only Places/System/Utilities tray menus are
  disabled. The tray Menu button (`exec:jgmenu_run`) is left untouched.
* **Config layout** — `klv/migrate.sh` splits a flat `~/.jwmrc` into
  `~/.jwmrc-tray`, `~/.jwm/jwmrc-theme`, `~/.jwm/jwmrc-personal` and
  `/etc/xdg/templates/_root_.jwmrc`, which is the layout JWMDesk edits.
* **Safe `fixmenus`** — the bundled script only regenerates `~/.jwmrc` from the
  template. It no longer deletes `/etc/profile.d/*.csh` or rewrites the
  template.
* **ROX-Filer2 wallpaper** — `klv/set_bg` writes `Wallpaper=` and
  `WallpaperMode=` in `~/.config/rox.sourceforge.net/ROX-Filer/desktop.conf`.
  ROX-Filer2 2.12+ watches that file, so the background changes without a
  restart; its old `SetBackdrop` RPC endpoint no longer exists. JWMDesk's
  Centre/Scale/Stretch/Tile modes are translated to ROX's
  center/fit/stretch/tile.
* **Icons** — tray icons that point at Puppy-only pixmap paths, or that use a
  bare freedesktop name, are resolved to real files before JWM restarts.
* **Time tools** — `timezone-set`, `set-time-for-puppy` and
  `set_hwclock_type` are provided for Void (gtkdialog, with an Xdialog/text
  fallback). `psync` uses `hwclock` and runit services when Puppy helpers are
  absent.
* **System Setup** — `wizardwizard` keeps only the buttons that work on the
  host (dcontrol, pavucontrol, nm-connection-editor, the CUPS web UI, …).
* **Default Apps** — on KLV the Puppy `defaults-chooser` is replaced by
  `defaultapps`, a freedesktop chooser that writes `~/.config/mimeapps.list`
  through `xdg-mime` and `xdg-settings`.

## Install

Run from the repository root as root:

```sh
sh install.sh
jwm -restart
```

Then launch:

```sh
/usr/local/jwmdesk/jwmdesk 2>&1 | tee /tmp/jwmdesk.log
```

`install.sh` backs up the JWM configuration to
`/root/jwmdesk-backup-<date>.tar.gz`, copies the application tree, installs the
gtkdialog helpers and `default*` wrappers, migrates a flat `~/.jwmrc`, and
fixes tray icons. It is safe to re-run; existing preferences and wrappers are
kept.

Dependencies on Void:

```sh
xbps-install -S jwm rox-filer2 jgmenu gtkdialog librsvg-utils ImageMagick jq wmctrl
```

## Install as an xbps package

`packaging/xbps/build.sh` builds a binary package that installs the same tree
without running `install.sh`:

```sh
sh packaging/xbps/build.sh
```

The result is a ready-to-use local repository in `packaging/xbps/out`:

```
out/jwmdesk-3.6_3.x86_64.xbps
out/x86_64-repodata
```

Copy that directory to the target and install from it:

```sh
xbps-install -y --repository=/path/to/out jwmdesk
jwm -restart
```

To keep it available for later updates, register it permanently instead:

```sh
echo 'repository=/path/to/out' > /etc/xbps.d/20-jwmdesk.conf
xbps-install -S -y jwmdesk
```

`run_depends` pulls `jwm`, `jgmenu`, `ImageMagick`, `librsvg-utils`, `jq`,
`wmctrl`, `bc`, `gawk`, `gettext`, `procps-ng`, `xset`, `xrandr` and
`xmessage` from the standard Void repositories. `gtkdialog`, `Xdialog`,
`rox-filer2` and `dcontrol` are not declared because KLV provides them, and
`dcontrol` already owns `/usr/local/dcontrol`; the install hook warns when one
of them is missing.

The package's own install hook repeats the steps from `install.sh`: gtkdialog
helpers, `default*` wrappers, `DISTRO_SPECS`, GTK3/GTK2 detection, the
`.jwmrc` split and `~/.desksetup/desk.conf`. `xbps-remove jwmdesk` deletes
only the package files and keeps the JWM configuration, the
`~/.jwmrc.pre-jwmdesk` backup, `~/.desksetup` and the launchers.

Rebuild with a higher revision after changing anything:

```sh
REV=2 sh packaging/xbps/build.sh
```

## Wallpaper

JWMDesk's wallpaper buttons call `set_bg`, which resolves to
`/usr/local/jwmdesk/klv/set_bg` on KLV:

```sh
set_bg /usr/share/backgrounds/foo.png        # mode from ~/.config/wallpaper/backgroundmode
set_bg /usr/share/backgrounds/foo.png Tile   # one-off mode override
```

It rewrites `Wallpaper=` and `WallpaperMode=` inside `[Desktop]` in
`~/.config/rox.sourceforge.net/ROX-Filer/desktop.conf` and leaves every other
line alone. ROX-Filer2 notices the change and repaints by itself; the shim also
asks a running desktop to refresh, and with no desktop running the new image
appears at the next login. Without a ROX-Filer2 `desktop.conf` the shim hands
over to `/usr/local/jwmdesk/set_bg`, so Puppy and EasyOS are unaffected.

## Uninstall / undo the config split

```sh
cp /root/.jwmrc.pre-jwmdesk /root/.jwmrc
jwm -restart
```

The split files are then unused. To undo files installed by the script, extract
the backup created by `install.sh`:

```sh
tar -xzf /root/jwmdesk-backup-<date>.tar.gz -C /
```

## Layout

```
usr/local/jwmdesk/       main application, themes, menus, helpers
usr/local/dcontrol/      screen control panel (also shipped by the dcontrol package)
usr/local/desksetup/     ROX pinboard icon layout
usr/local/bin/           launchers and KLV time helpers
klv/                     migration, shims, gtkdialog helpers, icon fixer,
                         set_bg wallpaper shim
install.sh               installer for KLV-Boxer-xlibre
packaging/xbps/          .xbps package build script and install hooks
```

## License

GPL3. Original JWMDesk © 2015-2022 Roger D. Grider (radky). Port additions
follow the same license.
