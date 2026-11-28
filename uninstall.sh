#!/usr/bin/env bash
set -euo pipefail

data_dir=${XDG_DATA_HOME:-$HOME/.local/share}
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}
for path in "$HOME/.local/bin/dolphin" \
    "$data_dir/applications/org.kde.dolphin.desktop" \
    "$data_dir/dbus-1/services/org.kde.dolphin.FileManager1.service" \
    "$config_dir/systemd/user/plasma-dolphin.service.d/project-search.conf"; do
    if [[ -f "$path" ]] && grep -Fxq '# dolphin-gitignore-search' "$path"; then rm -- "$path"; fi
done
plugin="$data_dir/dolphin-gitignore/plugin/kf6/kio/kio_filenamesearch.so"
if [[ -f "$plugin" ]]; then rm -- "$plugin"; fi

if [[ "${1:-}" != --no-reload ]]; then
    systemctl --user daemon-reload
    busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig
fi
