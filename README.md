# xdg-desktop-portal-termfilechooser

An [xdg-desktop-portal] backend that lets apps (Firefox, Chromium, GTK/Qt apps, ...) pick and save files with a terminal file manager.

---

## Install (Arch Linux)

    curl -O https://raw.githubusercontent.com/nerdistmonk/xdg-desktop-portal-termfilechooser/main/PKGBUILD
    makepkg -si

This conflicts with the upstream AUR package. Other distributions: build with CMake and GCC (`cmake -S . -B build -DCMAKE_INSTALL_PREFIX=/usr && cmake --build build && sudo cmake --install build`) and you're on your own.

---

## Set up

The package installs nothing in your home directory, so it does nothing until you create two files.

**1. Choose your file manager.**

    mkdir -p ~/.config/xdg-desktop-portal-termfilechooser
    cp /usr/share/xdg-desktop-portal-termfilechooser/config ~/.config/xdg-desktop-portal-termfilechooser/

Then edit `cmd=` in that file to your wrapper (see [Wrappers](#wrappers)).

**2. Make the portal prefer this backend.**

    mkdir -p ~/.config/xdg-desktop-portal
    cat >> ~/.config/xdg-desktop-portal/portals.conf <<'EOF'
    [preferred]
    org.freedesktop.impl.portal.FileChooser=termfilechooser
    EOF

**3. Restart the portal** (and log out and in if an app still shows its own dialog):

    systemctl --user restart xdg-desktop-portal.service

Then open a file dialog in any app. A terminal running your file manager should appear.

---

## Config

`~/.config/xdg-desktop-portal-termfilechooser/config`:

```ini
[filechooser]
; wrapper to run
cmd=yazi-wrapper.sh
; where to start if the app suggests nothing
default_dir=$HOME
; terminal used to launch the file manager
env=TERMCMD=foot
; starting directory modes: suggested, default or last
open_mode=suggested
save_mode=suggested
```

Restart `xdg-desktop-portal-termfilechooser.service` after editing. All keys, the wrapper arguments and `create_help_file` are in `man 5 xdg-desktop-portal-termfilechooser`.

---

## Wrappers

Set `cmd=` to one of these (they live in `/usr/share/xdg-desktop-portal-termfilechooser/`):

| Wrapper | File manager | Notes |
| ------- | ------------ | ----- |
| `yazi-wrapper.sh` | [yazi] | |
| `ranger-wrapper.sh` | [ranger] | |
| `ranger-chooser-alt` | [ranger] | Asks for the file name when saving. `Esc` cancels. Needs `bash` and `foot`. |
| `lf-wrapper.sh` | [lf] | |
| `nnn-wrapper.sh` | [nnn] | |
| `vifm-wrapper.sh` | [vifm] | |
| `superfile-wrapper.sh` | [superfile] | |
| `mc-wrapper.sh` | [Midnight Commander] | `Enter` selects a file, `Insert` tags several, `F2` opens a menu (`s` select, `d` directory, `n` new name when saving), `F10` cancels. |

To change a wrapper, copy it to `~/.config/xdg-desktop-portal-termfilechooser/` and edit the copy. That directory is searched first.

---

## Troubleshooting

- **Nothing happens, or the app's own dialog appears.** Check `portals.conf` and restart `xdg-desktop-portal.service`. Needs xdg-desktop-portal 1.18.0 or newer.
- **No terminal appears.** Set `env=TERMCMD=<your terminal>` in the config.
- **Anything else.** Read the log: `journalctl --user -eu xdg-desktop-portal-termfilechooser`. For more detail, stop the service and run `/usr/lib/xdg-desktop-portal-termfilechooser -r -l DEBUG`.
- **"Open/Show Folder" dialogs ignore it.** Expected. They use a different interface, provided by [org.freedesktop.FileManager1.common](https://github.com/boydaihungst/org.freedesktop.FileManager1.common).
- **An app doesn't work.** See [Compatibility.md](Compatibility.md).

---

## License

MIT. The bundled [inih](https://github.com/benhoyt/inih) in `src/inih` is BSD-3-Clause.

Based on [GermainZ's original](https://github.com/GermainZ/xdg-desktop-portal-termfilechooser) and [boydaihungst's fork](https://github.com/boydaihungst/xdg-desktop-portal-termfilechooser).

[xdg-desktop-portal]: https://github.com/flatpak/xdg-desktop-portal
[lf]: https://github.com/gokcehn/lf
[Midnight Commander]: https://midnight-commander.org
[nnn]: https://github.com/jarun/nnn
[ranger]: https://github.com/ranger/ranger
[superfile]: https://github.com/yorukot/superfile
[vifm]: https://github.com/vifm/vifm
[yazi]: https://github.com/sxyazi/yazi
