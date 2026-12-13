# xdg-desktop-portal-termfilechooser

[xdg-desktop-portal] backend that lets applications (Firefox, Chromium, GTK/Qt apps, ...) pick files with your favorite terminal file manager.

Supports single file, multiple file and directory selection, and saving.

## Quick start

**1. Install.** On Arch:

    mkdir /tmp/termfilechooser && cd /tmp/termfilechooser
    curl -O https://raw.githubusercontent.com/nerdistmonk/xdg-desktop-portal-termfilechooser/main/PKGBUILD
    makepkg -si

**2. Create the backend config.** The package only installs a template, so copy it and pick your wrapper:

    mkdir -p ~/.config/xdg-desktop-portal-termfilechooser
    cp /usr/share/xdg-desktop-portal-termfilechooser/config ~/.config/xdg-desktop-portal-termfilechooser/

Edit `cmd` to your file manager's wrapper (`yazi-wrapper.sh`, `ranger-wrapper.sh`, `lf-wrapper.sh`, `nnn-wrapper.sh`, `vifm-wrapper.sh`, `superfile-wrapper.sh`, `mc-wrapper.sh`, ...).

**3. Tell xdg-desktop-portal to use it.** Otherwise another backend (GTK, KDE) may answer first:

    mkdir -p ~/.config/xdg-desktop-portal
    printf '[preferred]\norg.freedesktop.impl.portal.FileChooser=termfilechooser\n' >> ~/.config/xdg-desktop-portal/portals.conf

This needs xdg-desktop-portal newer than [1.18.0](https://github.com/flatpak/xdg-desktop-portal/releases/tag/1.18.0). See the [flatpak docs](https://flatpak.github.io/xdg-desktop-portal/docs/portals.conf.html) and the [ArchWiki](https://wiki.archlinux.org/title/XDG_Desktop_Portal#Configuration) for more on `portals.conf`.

**4. Restart and test.**

    systemctl --user restart xdg-desktop-portal.service
    GDK_DEBUG=portals zenity --file-selection

If nothing happens, see [Troubleshooting](#troubleshooting).

## Installation

### Arch Linux

The `PKGBUILD` in this repo builds the `-git` package straight from this repository (see the quick start). It installs everything under `/usr`.

The upstream project is also in the [AUR](https://aur.archlinux.org/packages/xdg-desktop-portal-termfilechooser-hunkyburrito-git) as `xdg-desktop-portal-termfilechooser-hunkyburrito-git`. It conflicts with this package.

### Other distributions

Not covered here. Build from source with CMake and GCC ([inih](https://github.com/benhoyt/inih) is bundled in `src/inih`). You need `xdg-desktop-portal`, an sd-bus library, `cmake` and, for the man page, `scdoc`:

    git clone https://github.com/nerdistmonk/xdg-desktop-portal-termfilechooser
    cd xdg-desktop-portal-termfilechooser
    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build build
    sudo cmake --install build

With the default `/usr/local` prefix, move `termfilechooser.portal` into `/usr/share/xdg-desktop-portal/portals/` if your distribution doesn't look in `/usr/local`.

Options (`-D<name>=<value>`):

| Option            | Default | Description |
| ----------------- | ------- | ----------- |
| `SD_BUS_PROVIDER` | `auto`  | sd-bus library: `auto`, `libsystemd`, `libelogind` or `basu` |
| `WITH_SYSTEMD`    | `ON`    | Install the systemd user service unit |
| `WITH_MAN_PAGES`  | `ON`    | Build and install the man page (needs `scdoc`) |
| `USE_SYSTEM_INIH` | `OFF`   | Link the system inih instead of the bundled copy |

## Configuration

The config file is `$XDG_CONFIG_HOME/xdg-desktop-portal-termfilechooser/config`:

```ini
[filechooser]
cmd=yazi-wrapper.sh
default_dir=$HOME
env=TERMCMD='foot -T "terminal filechooser"'
open_mode=suggested
save_mode=last
```

| Key | Meaning |
| --- | ------- |
| `cmd` | Wrapper script or command to run. |
| `default_dir` | Directory to open when the application suggests none. |
| `env` | Environment variables for the wrapper, e.g. `TERMCMD`, the command used to launch a terminal. Unset one with `env=VAR=`. |
| `open_mode` | Starting path when opening: `suggested`, `default` or `last`. |
| `save_mode` | Starting path when saving: `suggested`, `default` or `last`. |
| `create_help_file` | `1` (default) creates the destination save file with instructions in it, `0` skips it. |

Edit the config, then restart the service: `systemctl --user restart xdg-desktop-portal-termfilechooser.service`. See `man 5 xdg-desktop-portal-termfilechooser` for details on the modes and `create_help_file`.

A wrapper in `cmd` is looked up in this order, unless it is an absolute path:

1. `$XDG_CONFIG_HOME/xdg-desktop-portal-termfilechooser`
2. `/usr/local/share/xdg-desktop-portal-termfilechooser`
3. `/usr/share/xdg-desktop-portal-termfilechooser`
4. any directory in `$PATH`

To customize a wrapper, copy it into the first directory and edit the copy.

### Setting `TERMCMD`

Quote and escape it properly. In order of preference:

1. `env=TERMCMD=foot -T "terminal filechooser"` in the config (several `env=` lines are allowed; continuation lines also work)
2. `cmd=TERMCMD='foot -T "terminal filechooser"' yazi-wrapper.sh`
3. a global `export TERMCMD='foot -T "terminal filechooser"'` in `~/.profile`, `.bashrc` or similar
4. your own copy of the wrapper

## Wrappers

Wrappers live in `contrib/` and install to `/usr/share/xdg-desktop-portal-termfilechooser/`. Selecting files is simple: select, then "open". Directories vary by file manager. Most let you enter a directory and quit, and some also let you open it like a file.

| File Manager | "Quit" Selection | "Open" Selection |
| ------------ | ---------------- | ---------------- |
| [lf]         | yes              | no               |
| [nnn]        | yes              | yes              |
| [ranger]     | yes              | no               |
| [superfile]  | no               | yes              |
| [vifm]       | yes              | yes              |
| [yazi]       | yes              | yes              |

With "Quit" selection, a keybind or command usually aborts the selection. In [yazi] it is `Q`.

### mc-wrapper.sh

A [Midnight Commander] wrapper. It runs mc with a throwaway profile (your `mc.ini` and skins are reused) and ends mc once you choose.

- `Enter` on a file selects it. Tag several with `Insert` to select multiple.
- `F2` opens a menu: `s` selects the current or tagged files, `d` selects the current directory (directory mode), `n` saves under a new name (save mode).
- `F10` cancels. In save mode, `Enter` on the suggested file overwrites it.

### ranger-chooser-alt

An alternative [ranger] wrapper. Compared to `ranger-wrapper.sh`:

- Saving picks a directory in ranger, then prompts for the filename (pre-filled with the suggested name).
- `Esc` cancels. In directory selection, `q` confirms the current directory.
- It needs `bash` and uses `foot` when no `TERMCMD` is passed. Make sure the file is executable.

## Running manually

The systemd service starts automatically after restarting xdg-desktop-portal. To run it yourself (adjust the binary path to your install):

    /usr/lib/xdg-desktop-portal-termfilechooser -r &

## Troubleshooting

- **Nothing happens, or another file picker appears.** Check that `portals.conf` prefers `termfilechooser` and that you restarted `xdg-desktop-portal.service`.
- **`[ERROR] - filechooser: could not execute ...`.** Check the config and its quoting. Try running termfilechooser manually, since the systemd service may not get your environment. Update termfilechooser and restart the services.
- **Only some applications work.** See [Compatibility](Compatibility.md).
- **"Open/Show Folder" dialogs don't use it.** This is expected. Those use a different interface, the [file-manager interface](https://www.freedesktop.org/wiki/Specifications/file-manager-interface). [org.freedesktop.FileManager1.common](https://github.com/boydaihungst/org.freedesktop.FileManager1.common) provides it.
- **Check the version** with `/usr/lib/xdg-desktop-portal-termfilechooser -v`.

See also the [ArchWiki troubleshooting section](https://wiki.archlinux.org/title/XDG_Desktop_Portal#Troubleshooting). If that doesn't help, open an issue or PR.

### Logs

Under systemd, read the output with:

    journalctl --user -eu xdg-desktop-portal-termfilechooser

Levels, from least to most verbose: `QUIET`, `ERROR`, `WARN` (default), `INFO`, `DEBUG`, `TRACE`. To change the level, run it manually (stop the service first):

    /usr/lib/xdg-desktop-portal-termfilechooser -r -l DEBUG

### Testing

`zenity` is a quick way to test the portal:

    GDK_DEBUG=portals zenity --file-selection                # one file
    GDK_DEBUG=portals zenity --file-selection --multiple     # several files
    GDK_DEBUG=portals zenity --file-selection --directory    # a directory
    GDK_DEBUG=portals zenity --file-selection --save --filename="$HOME/test.txt"

## Documentation

`man 5 xdg-desktop-portal-termfilechooser` documents the wrapper script arguments and the configuration options.

## License

MIT. The bundled [inih](https://github.com/benhoyt/inih) parser in `src/inih` is BSD-3-Clause (see `src/inih/LICENSE.txt`).

## Credits

[xdg-desktop-portal], [xdg-desktop-portal-wlr], [fzf](https://github.com/junegunn/fzf), [lf], [nnn], [ranger], [superfile], [vifm], [yazi].

[Original author: GermainZ](https://github.com/GermainZ/xdg-desktop-portal-termfilechooser), [upstream author: boydaihungst](https://github.com/boydaihungst/xdg-desktop-portal-termfilechooser).

[xdg-desktop-portal]: https://github.com/flatpak/xdg-desktop-portal
[xdg-desktop-portal-wlr]: https://github.com/emersion/xdg-desktop-portal-wlr
[lf]: https://github.com/gokcehn/lf
[Midnight Commander]: https://midnight-commander.org
[nnn]: https://github.com/jarun/nnn
[ranger]: https://github.com/ranger/ranger
[superfile]: https://github.com/yorukot/superfile
[vifm]: https://github.com/vifm/vifm
[yazi]: https://github.com/sxyazi/yazi
