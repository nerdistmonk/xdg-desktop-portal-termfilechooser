#!/usr/bin/env sh
# This wrapper script is invoked by xdg-desktop-portal-termfilechooser.
#
# For more information about input/output arguments read `xdg-desktop-portal-termfilechooser(5)`
#
# Midnight Commander has no file chooser mode, so this wrapper runs mc with a
# throwaway profile (MC_PROFILE_ROOT) that adds the following:
#
#   Enter on a file   selects it (every tagged file if there are any, with
#                     <Insert>, when multiple selection is allowed)
#   F2 s              select the current/tagged file(s); use this for
#                     executables, which mc would run on <Enter>
#   F2 d              select the current directory (directory mode only)
#   F2 n              save under a new name in the current directory
#                     (save mode only)
#   F10               cancel
#
# Your mc `ini` and skins are copied/linked into the throwaway profile. Other
# user configuration (hotkeys, user menu, extension rules) is not used.

multiple="$1"
directory="$2"
save="$3"
path="$4"
out="$5"
debug="$6"

shift 6 # remaining positional args are TERMCMD

set -e

if [ "$debug" = 1 ]; then
    set -x
fi

cmd="mc"

profile=$(mktemp -d "${TMPDIR:-/tmp}/termfilechooser-mc.XXXXXX")
trap 'rm -rf "$profile"' EXIT
mkdir -p "$profile/.config/mc" "$profile/.local/share"

user_config="${XDG_CONFIG_HOME:-$HOME/.config}/mc"
user_data="${XDG_DATA_HOME:-$HOME/.local/share}/mc"
if [ -f "$user_config/ini" ]; then
    cp "$user_config/ini" "$profile/.config/mc/ini"
fi
if [ -d "$user_data/skins" ]; then
    mkdir -p "$profile/.local/share/mc"
    ln -s "$user_data/skins" "$profile/.local/share/mc/skins"
fi

# Called by mc with: <out> <max files> <dir|files> <directory> [name...]
# Writes the selection to <out>, then terminates mc.
cat > "$profile/select.sh" << 'EOF'
#!/bin/sh
out="$1"
limit="$2"
kind="$3"
dir="$4"
shift 4

if [ "$kind" = dir ]; then
    printf '%s\n' "$dir" > "$out"
else
    # an empty answer to the prompt gives no names: keep mc open
    [ "$#" -eq 0 ] && exit 0
    for name in "$@"; do
        case "$name" in
            "" | */*) exit 0 ;; # invalid name: keep mc open
        esac
    done
    : > "$out"
    n=0
    for name in "$@"; do
        [ -e "$dir/$name" ] || : > "$dir/$name"
        printf '%s/%s\n' "${dir%/}" "$name" >> "$out"
        n=$((n + 1))
        [ "$n" -eq "$limit" ] && break
    done
fi

# the parent is an intermediate shell, look for mc further up
pid=$PPID
while [ "$pid" -gt 1 ]; do
    if [ "$(cat "/proc/$pid/comm")" = mc ]; then
        kill -TERM "$pid"
        exit 0
    fi
    pid=$(awk '/^PPid:/ { print $2 }' "/proc/$pid/status")
done
EOF
chmod +x "$profile/select.sh"

limit=1
[ "$multiple" = "1" ] && limit=0
start="$path"

{
    printf '[mc.ext.ini]\nVersion=4.0\n\n[Default]\n'
    if [ "$directory" = "1" ]; then
        printf 'Open=true\n'
    else
        printf 'Open=%s %s %s files %%d %%s\n' "$profile/select.sh" "'$out'" "$limit"
    fi
} > "$profile/.config/mc/mc.ext.ini"

{
    if [ "$directory" = "1" ]; then
        printf 'd       Select this directory\n'
        printf '        %s %s 1 dir %%d\n\n' "$profile/select.sh" "'$out'"
    else
        printf 's       Select the current/tagged file(s)\n'
        printf '        %s %s %s files %%d %%s\n\n' "$profile/select.sh" "'$out'" "$limit"
    fi
    if [ "$save" = "1" ]; then
        printf 'n       Save as a new file in this directory\n'
        printf '        %s %s 1 files %%d %%{File name}\n\n' "$profile/select.sh" "'$out'"
    fi
} > "$profile/.config/mc/menu"

if [ "$directory" != "1" ] && [ ! -d "$path" ]; then
    start=$(dirname "$path")
fi

run_command() {
    set -- "$@" env MC_PROFILE_ROOT="$profile" $cmd -u "$start"
    # mc is ended with SIGTERM once a selection was made
    "$@" || [ $? -eq 143 ]
}
run_command "$@" # $@ == TERMCMD
