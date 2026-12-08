#!/usr/bin/env bash
# Lavender Wine for an installed Arch Linux system. Run as your regular user.
# From a local login console: bash install.sh
# Packages: https://archlinux.org/packages/extra/x86_64/noctalia/
# Session: https://wiki.archlinux.org/title/Niri
# Login: https://docs.noctalia.dev/greeter/installation/
set -euo pipefail

die() { printf '%s\n' "$*" >&2; exit 1; }

as_root() {
    if command -v sudo >/dev/null; then
        sudo -- "$@"
    else
        local cmd
        printf -v cmd '%q ' "$@"
        su -s /bin/bash -c "$cmd" root
    fi
}

if [[ ! -r /etc/arch-release ]] || ! command -v pacman >/dev/null; then
    die "Run this installer after booting your installed Arch Linux system."
fi
[[ $EUID != 0 ]] || die "Log in as the desktop user and run bash install.sh there."
[[ ! -d /run/archiso/bootmnt ]] || die "Boot the installed system before running this script."

config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}
state_dir=${XDG_STATE_HOME:-"$HOME/.local/state"}/lavender-wine-installer
data_dir=${XDG_DATA_HOME:-"$HOME/.local/share"}
wall_dir="$HOME/Pictures/Lavender and Wine"
install -d -m 700 -- "$state_dir"
exec 9<"$state_dir"
flock -n 9 || die "Another copy of the installer is running."
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
backup=
# Compare before replacing. Keep the previous file, including symlinks, on change.
put_file() {
    local src=$1 dest=$2 backup_name=$3 temp
    if [[ -f $dest ]] && cmp -s -- "$src" "$dest"; then return; fi
    if [[ -e $dest || -L $dest ]]; then
        [[ -f $dest || -L $dest ]] || die "Expected a file at $dest."
        if [[ -z $backup ]]; then
            backup=$(mktemp -d "$state_dir/backup-$(date +%Y%m%d-%H%M%S)-XXXX")
            printf 'Saving previous files in %s\n' "$backup"
        fi
        mkdir -p -- "$backup/$(dirname -- "$backup_name")"
        cp -a -- "$dest" "$backup/$backup_name"
    fi
    mkdir -p -- "$(dirname -- "$dest")"
    temp=$(mktemp -- "${dest}.XXXXXX")
    if ! install -m 644 -- "$src" "$temp" || ! mv -fT -- "$temp" "$dest"; then
        rm -f -- "$temp"
        die "Could not install $dest."
    fi
}

# The GTK portal handles file dialogs. PipeWire and WirePlumber provide audio.
packages=(niri noctalia kitty greetd noctalia-greeter xdg-desktop-portal-gtk pipewire-audio wireplumber
          ttf-dejavu ttf-jetbrains-mono-nerd)
printf '%s\n' "Updating Arch and installing the desktop packages with pacman."
as_root pacman -Syu --needed "${packages[@]}"

# Download only the 24 selected files from the original dharmx/walls collection.
# Each SHA-256 was calculated from the corresponding image in the working setup.
wall_source=https://raw.githubusercontent.com/dharmx/walls/e8d8a42e4fbecb2cf9619995edbc7ce19610bbd8
mkdir -p -- "$stage/walls" "$stage/niri" "$stage/noctalia/palettes" "$stage/kitty"
while IFS='|' read -r digest relative name; do
    dest="$wall_dir/$name"
    if [[ -f $dest ]] && [[ $(sha256sum < "$dest") == "$digest  -" ]]; then continue; fi
    printf 'Fetching %s\n' "$name"
    curl --fail --location --silent --show-error --retry 3 --connect-timeout 15 \
        --proto '=https' --proto-redir '=https' "$wall_source/$relative" -o "$stage/walls/$name"
    [[ $(sha256sum < "$stage/walls/$name") == "$digest  -" ]] || die "Checksum mismatch for $name."
done <<'WALLPAPERS'
ce3974b7ff0b7d735322c66d0723352dccddc269b4b4766ce745cfb1a9e2cba2|mountain/a_snowy_mountain_tops_with_blue_sky.jpg|Blue hour.jpg
640bc7d99597ee2a16569726b71936b562b1c84fbdb6db882d0ffb0d0e1bab3f|painting/a_painting_of_flowers_on_a_surface.jpg|Blush bouquet.jpg
bee0e7c41b884a45525586f5471555a3d0c2f1ca410c7b8f86e56e0f0fdbfa9c|painting/a_painting_of_flowers_and_a_glass_of_wine.jpg|Botanical still life.jpg
d9d6c2683ed6006555e18a5cd09324d58df7a1f7297250f6de7e92306c37b35c|mountain/a_silhouette_of_trees_on_a_hill.jpg|Coral ridgeline.jpg
ea18b09ac6c9e02f10beed4fbeeeb6568c5588f3c21e99dc89fbd7b699249690|nature/a_close_up_of_red_leaves.jpg|Crimson leaves.jpg
14f176ff1cedccfa95e777f14673be87236084a375ba28ca8b9cfd5528527e72|painting/a_painting_of_flowers_in_a_vase.jpg|gardenrose.jpg
cf9329b167ef7fd008e1f4dbf4ce46f3c5d43f1cd5a290a4afffe0cb2439309e|mountain/a_mountain_with_snow_on_top_02.jpg|Last light.jpg
de716689e05c00623a6fa5e097da7076ea544f9904375539ffd58544aaf62e26|nature/rocks_in_the_water.jpg|Lilac tide.jpg
3890c5dfd2fed4ac666144f8d72d9672c0c32b7be3ec847b159ff6a425efa950|mountain/a_castle_on_a_hill_with_fog_with_Eltz_Castle_in_the_background.jpg|Misty castle.jpg
2791ea0001119b36e03d4881015e80aa9986bf077223502db7f66af36660c34f|apocalypse/a_motorcycle_parked_outside_a_restaurant.jpg|Mulberry street.jpg
c721b7c1f90bbcc53762c00971ec65faa056273cc8a1bdc5bcd51f74d5dff3fa|apocalypse/a_car_parked_outside_a_motel.jpg|Neon diner.jpg
6e3bce2edf9b013423118cf9c364a7839939e6c3809c539063c59ca029ed5277|apocalypse/cars_on_a_train_track.jpg|Night tracks.jpg
e567b31724a0466312666088e9ec6f771788384206fc8a4198712b155dc3a9e8|mountain/a_mountain_with_clouds_above_it.png|Orchid mist.png
766197a6fa5065253846f90b1f1ee24c12d642263cc77de663271f61f99737e4|cold/a_mountain_with_snow_and_clouds.jpg|Pink alpine morning.jpg
214ecc89a8ae782c61190805a393f9d0a6ebb6d7167a9cf9e5f6103a2894e059|nature/a_sand_dunes_in_the_desert.jpg|Quiet dunes.jpg
1284682ec29fa65a71ea7ecc1f1d5b8c06bdd1918eeb40b5fb826957cc5c6429|nature/a_large_rocks_in_a_desert.jpg|Red desert.jpg
d18953589adceb3d454a09018d872f23c6f1bb5f3d2b2ca3f982a8343bbce84f|mountain/a_mountain_with_snow_on_top_01.jpg|Rose sky.jpg
d9f9dbdf1133760ba8c4d2f3f5ae84f54a695adac184eedd4e16158c411f489b|nature/a_close_up_of_a_flower.jpg|Soft petals.jpg
ee7a5de64463a56f55a5ade61c5b38cfc8b787ba2e0fe7dfaf0a9b87f6333930|nature/a_group_of_pink_tulips.png|Tulips.png
93f54b69f59628f0ecc63beea3868c3e2c023c6020e8b3b0fd1147bbaf42656c|mountain/a_tree_in_a_body_of_water_with_mountains_in_the_background.jpg|Violet lake.jpg
0db5870080a613137bbe407244fb3da541c63751fadfe9d2a07e0f12048ea545|nature/a_close_up_of_pink_flowers.jpg|Wild roses.jpg
e67e54f059782eada516e02daff37bd8e5d6639b61155b11a72b27440ed93d81|mountain/a_mountain_range_with_trees_and_a_valley.jpg|Wine country dusk.jpg
0182b8ae436cf426ed0ac727e9e2a69e3086d01b9508e4d27a208324002d12a3|mountain/a_river_in_a_snowy_landscape.jpg|Winter valley.jpg
0f6ad319237ce09555b76bc0b0bb1c056df833d84c9f7556341fc1b91a3d3a94|nature/a_stone_stairs_in_a_forest.jpg|Woodland steps.jpg
WALLPAPERS

cat > "$stage/niri/config.kdl" <<'KDL'
// Super is the Windows key. Super+Enter launches Kitty directly.
input {
    keyboard {
        xkb { layout "us"; }
    }
    touchpad {
        tap
        natural-scroll
    }
}

layout {
    gaps 10
    default-column-width { proportion 0.55; }
    focus-ring {
        width 2
        active-color "#792348"
        inactive-color "#BA9FB5"
    }
}
window-rule {
    geometry-corner-radius 10
    clip-to-geometry true
}
window-rule {
    match app-id="dev.noctalia.Noctalia"
    open-floating true
}
spawn-at-startup "noctalia"

binds {
    Super+Return hotkey-overlay-title="Open Kitty terminal" { spawn "/usr/bin/kitty"; }
    Ctrl+Alt+t hotkey-overlay-title="Open Kitty terminal" { spawn "/usr/bin/kitty"; }
    Super+Space hotkey-overlay-title="Open launcher" { spawn "noctalia" "msg" "panel-toggle" "launcher"; }
    Super+w hotkey-overlay-title="Choose wallpaper" { spawn "noctalia" "msg" "panel-toggle" "wallpaper"; }
    Super+s hotkey-overlay-title="Control center" { spawn "noctalia" "msg" "panel-toggle" "control-center"; }
    Super+l hotkey-overlay-title="Lock screen" { spawn "noctalia" "msg" "session" "lock"; }
    Alt+Tab { spawn "noctalia" "msg" "window-switcher" "hold"; }
    Super+Shift+Slash { show-hotkey-overlay; }
    Super+Tab { toggle-overview; }
    Super+q { close-window; }
    Super+f { maximize-column; }
    Super+Shift+f { fullscreen-window; }
    Super+Left { focus-column-left; }
    Super+Right { focus-column-right; }
    Super+Up { focus-workspace-up; }
    Super+Down { focus-workspace-down; }
    Super+Shift+Left { move-column-left; }
    Super+Shift+Right { move-column-right; }
    Super+Shift+Up { move-column-to-workspace-up; }
    Super+Shift+Down { move-column-to-workspace-down; }
    XF86AudioRaiseVolume { spawn "noctalia" "msg" "volume-up"; }
    XF86AudioLowerVolume { spawn "noctalia" "msg" "volume-down"; }
    XF86AudioMute { spawn "noctalia" "msg" "volume-mute"; }
    XF86MonBrightnessUp { spawn "noctalia" "msg" "brightness-up"; }
    XF86MonBrightnessDown { spawn "noctalia" "msg" "brightness-down"; }
    Print { screenshot; }
    Super+Shift+e hotkey-overlay-title="Log out of Niri" { quit; }
}
KDL
cat > "$stage/noctalia/config.toml" <<'TOML'
[theme]
mode = "dark"
source = "custom"
custom_palette = "Lavender Wine"
sync_color_scheme = false

[theme.templates]
enable_builtin_templates = false
enable_community_templates = false
builtin_ids = []
community_ids = []

[wallpaper]
directory = "~/Pictures/Lavender and Wine"
transition = ["fade"]
transition_duration = 450

[wallpaper.default]
path = "~/Pictures/Lavender and Wine/gardenrose.jpg"

[shell]
setup_wizard_enabled = false

[bar.default]
auto_hide = true
reserve_space = false
show_on_workspace_switch = false

[control_center]
sidebar = "none"

[lockscreen_widgets]
enabled = false
TOML
cat > "$stage/noctalia/palettes/Lavender Wine.json" <<'PALETTE'
{
  "version": 2,
  "light": {
    "primary": "#792348",
    "on_primary": "#FFF8FC",
    "secondary": "#714C84",
    "on_secondary": "#FFF8FF",
    "tertiary": "#8C4559",
    "on_tertiary": "#FFF8FA",
    "error": "#A1243F",
    "on_error": "#FFFFFF",
    "surface": "#F6EFFB",
    "on_surface": "#322535",
    "surface_container": "#EADFF0",
    "on_surface_variant": "#624C63",
    "outline_variant": "#BA9FB5",
    "shadow": "#42283A",
    "hover": "#EBCCDF",
    "on_hover": "#482038",
    "terminal": {
      "background": "#F6EFFB",
      "foreground": "#322535",
      "cursor": "#792348",
      "cursor_text": "#FFF8FC",
      "selection_bg": "#EBCCDF",
      "selection_fg": "#482038",
      "normal": {
        "black": "#322535",
        "red": "#95294E",
        "green": "#47623D",
        "yellow": "#80591B",
        "blue": "#515D92",
        "magenta": "#794D87",
        "cyan": "#306976",
        "white": "#E7D9E6"
      },
      "bright": {
        "black": "#644F60",
        "red": "#A52E56",
        "green": "#4D7044",
        "yellow": "#936620",
        "blue": "#5B69A5",
        "magenta": "#885395",
        "cyan": "#377580",
        "white": "#F6EFFB"
      }
    }
  },
  "dark": {
    "primary": "#F3A9CA",
    "on_primary": "#49112A",
    "secondary": "#D7B2E9",
    "on_secondary": "#3F214E",
    "tertiary": "#F5B6C5",
    "on_tertiary": "#501B2C",
    "error": "#FFB3B5",
    "on_error": "#561526",
    "surface": "#291F30",
    "on_surface": "#F2E5F1",
    "surface_container": "#38293E",
    "on_surface_variant": "#D3BBD0",
    "outline_variant": "#836881",
    "shadow": "#100C13",
    "hover": "#51354C",
    "on_hover": "#F8EDF6",
    "terminal": {
      "background": "#291F30",
      "foreground": "#F2E5F1",
      "cursor": "#F3A9CA",
      "cursor_text": "#49112A",
      "selection_bg": "#51354C",
      "selection_fg": "#F8EDF6",
      "normal": {
        "black": "#342637",
        "red": "#F19BBC",
        "green": "#AED2A2",
        "yellow": "#E4C18F",
        "blue": "#BDC5F0",
        "magenta": "#D5B2EB",
        "cyan": "#9ED5D6",
        "white": "#E4D2E3"
      },
      "bright": {
        "black": "#766078",
        "red": "#F5B7CB",
        "green": "#C5DDB9",
        "yellow": "#F4D1A0",
        "blue": "#D3D8FF",
        "magenta": "#E8C6F3",
        "cyan": "#B4E3E3",
        "white": "#FBF1F8"
      }
    }
  }
}
PALETTE
cat > "$stage/kitty/kitty.conf" <<'KITTY'
# Dracula
# vim:ft=kitty
## name: Dracula
## author: Keegan Carruthers-Smith
## license: MIT
## upstream: https://raw.githubusercontent.com/dracula/kitty/master/dracula.conf

foreground            #f8f8f2
background            #282a36
selection_foreground  #ffffff
selection_background  #44475a
url_color #8be9fd
color0  #21222c
color8  #6272a4
color1  #ff5555
color9  #ff6e6e
color2  #50fa7b
color10 #69ff94
color3  #f1fa8c
color11 #ffffa5
color4  #bd93f9
color12 #d6acff
color5  #ff79c6
color13 #ff92df
color6  #8be9fd
color14 #a4ffff
color7  #f8f8f2
color15 #ffffff
cursor            #f8f8f2
cursor_text_color background
active_tab_foreground   #282a36
active_tab_background   #f8f8f2
inactive_tab_foreground #282a36
inactive_tab_background #6272a4
mark1_foreground #282a36
mark1_background #ff5555

font_family JetBrainsMono Nerd Font Mono
bold_font auto
italic_font auto
bold_italic_font auto
background_opacity 0.9

hide_window_decorations yes

map ctrl+t new_tab
map ctrl+w close_tab
map ctrl+shift+t new_window
map ctrl+shift+tab next_window
map ctrl+shift+w close_window
map ctrl+v paste_from_clipboard
map ctrl+shift+c copy_to_clipboard
KITTY
cat > "$stage/dev.noctalia.Noctalia.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Noctalia
Comment=A sleek, customizable desktop shell crafted for Wayland.
Exec=sh -c "noctalia msg settings-open || { noctalia --daemon && noctalia msg settings-open; }"
Icon=noctalia
Terminal=false
Categories=Settings;DesktopSettings;
StartupNotify=false
Actions=Settings;
Keywords=desktop;shell;wayland;

[Desktop Action Settings]
Name=Open Settings
Exec=sh -c "noctalia msg settings-open || { noctalia --daemon && noctalia msg settings-open; }"
DESKTOP

# Validate the staged files first. Install the wallpaper and palette before
# the configs that reference them, so a retry can safely complete a partial run.
NIRI_CONFIG="$stage/niri/config.kdl" niri validate
NOCTALIA_CONFIG_HOME="$stage" NOCTALIA_STATE_HOME="$stage/state" noctalia config validate
for image in "$stage"/walls/*; do
    [[ -f $image ]] || continue
    name=${image##*/}
    put_file "$image" "$wall_dir/$name" "wallpapers/$name"
done
for file in 'noctalia/palettes/Lavender Wine.json' noctalia/config.toml kitty/kitty.conf niri/config.kdl; do
    put_file "$stage/$file" "$config_dir/$file" "config/$file"
done
put_file "$stage/dev.noctalia.Noctalia.desktop" "$data_dir/applications/dev.noctalia.Noctalia.desktop" \
    applications/dev.noctalia.Noctalia.desktop

niri validate
noctalia config validate
[[ -x /usr/bin/niri-session && -x /usr/bin/kitty && -s "$wall_dir/gardenrose.jpg" ]] ||
    die "The session launcher, terminal, or default wallpaper is missing."

# Configure the packaged Arch greeter on the installed system. Keep the other
# greetd settings and save its previous configuration whenever the command changes.
[[ -x /usr/bin/noctalia-greeter-session && -r /usr/share/wayland-sessions/niri.desktop ]] ||
    die "Missing the Noctalia Greeter wrapper or the Niri session entry."
login_config=/etc/greetd/config.toml
as_root cat "$login_config" > "$stage/greetd-before.toml"
greeter_command='/usr/bin/noctalia-greeter-session -- --session Niri'
sed -E '/^[[:space:]]*\[default_session\][[:space:]]*(#.*)?$/,/^[[:space:]]*\[/ {
    s|^([[:space:]]*command[[:space:]]*=).*|\1 "'"$greeter_command"'"|
}' "$stage/greetd-before.toml" > "$stage/greetd.toml"
python3 - "$stage/greetd.toml" "$greeter_command" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as file:
    session = tomllib.load(file)["default_session"]
if session.get("command") != sys.argv[2]:
    sys.exit("Could not set the greetd session command. Check /etc/greetd/config.toml.")
PY
if ! cmp -s "$stage/greetd-before.toml" "$stage/greetd.toml"; then
    as_root install --backup=numbered -o root -g root -m 0644 "$stage/greetd.toml" "$login_config"
fi
as_root systemd-tmpfiles --create noctalia-greeter.conf
as_root noctalia-greeter-apply-appearance --setup-system

# Select the login manager for the next boot, after all session checks pass.
as_root systemctl enable --force greetd.service
as_root systemctl set-default graphical.target
systemctl is-enabled --quiet greetd.service
cat <<'DONE'

Lavender Wine is ready. Reboot when convenient. At Noctalia Greeter, sign in
with your Arch username and password. Niri is the default session.

Super+Enter     Open Kitty (Super is the Windows-logo key)
Super+Space     Open the launcher; choose Noctalia for Settings
Super+W         Choose a wallpaper
Super+S         Open Control Center
Super+Shift+E   Log out and return to the greeter
DONE
