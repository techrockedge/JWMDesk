# JWMDesk
JWM Configuration Manager

JWMDesk 3.6 (by radky) is about 12,500 lines of bash and gtkdialog, plus the dcontrol and desksetup helpers. It's a script port, not a rewrite, but a lot of it assumes a Puppy layout.

What it depends on:

GUI toolkit: gtkdialog (or gtkdialog4/gtk2dialog) and gtkdialog-splash appear in 33 files. Xdialog is in 20 more.

Puppy config layout: /etc/DISTRO_SPECS, /etc/xdg/templates/_root_.jwmrc, /usr/sbin/fixmenus, /usr/local/jwm_config*, /etc/eventmanager, /etc/uimanager and /root/Choices/ROX-Filer/PuppyPin.

Puppy helper commands: defaultbrowser, defaulttexteditor, defaultfilemanager, defaultterminal, pmount, wizardwizard and menumanager.

JWM files it edits: ~/.jwm/jwmrc-personal, jwmrc-tray1, jwmrc-tray2, jwmrc-theme and the rest of the Puppy tray and theme set.

General tools: busybox ps, gettext.sh, rsvg-convert, ImageMagick convert, wmctrl, jq and sct.
