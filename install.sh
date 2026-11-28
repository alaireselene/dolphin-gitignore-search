#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "$0")" && pwd)
data_dir=${XDG_DATA_HOME:-$HOME/.local/share}
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}
wrapper="$HOME/.local/bin/dolphin"
desktop="$data_dir/applications/org.kde.dolphin.desktop"
service="$data_dir/dbus-1/services/org.kde.dolphin.FileManager1.service"
dropin="$config_dir/systemd/user/plasma-dolphin.service.d/project-search.conf"
plugin="plugin/kf6/kio/kio_filenamesearch.so"
test -s "$repo/build/$plugin" || { printf '%s\n' 'Run ./build.sh first.' >&2; exit 1; }
test -x /usr/bin/fd
for path in "$wrapper" "$desktop" "$service" "$dropin"; do
    if [[ -e "$path" ]] && ! grep -Fxq '# dolphin-gitignore-search' "$path"; then
        printf 'Existing Dolphin override: %s\n' "$path" >&2
        exit 1
    fi
done

install -Dm755 "$repo/build/$plugin" "$data_dir/dolphin-gitignore/$plugin"
install -Dm755 "$repo/dolphin-launcher" "$wrapper"
install -d "$(dirname -- "$desktop")" "$(dirname -- "$service")" "$(dirname -- "$dropin")"
sed "s|^Exec=dolphin %u$|Exec=\"$wrapper\" %u|" /usr/share/applications/org.kde.dolphin.desktop > "$desktop"
printf '\n%s\n' '# dolphin-gitignore-search' >> "$desktop"
sed "s|^Exec=/usr/bin/dolphin --daemon$|Exec=\"$wrapper\" --daemon|" \
    /usr/share/dbus-1/services/org.kde.dolphin.FileManager1.service > "$service"
printf '\n%s\n' '# dolphin-gitignore-search' >> "$service"
printf '# dolphin-gitignore-search\n[Service]\nExecStart=\nExecStart="%s" --daemon\n' "$wrapper" > "$dropin"

if [[ "${1:-}" != --no-reload ]]; then
    systemctl --user daemon-reload
    busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig
fi
