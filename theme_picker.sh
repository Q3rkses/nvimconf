#!/usr/bin/env bash
# Theme picker for Ubuntu GNOME: switch between two looks.
#
#   cream  warm dark theme after the "mono-warm" palette of
#          https://github.com/Benj181/conf-hyprland: creamy whites, layered warm
#          greys, aluminium accents (Wooting 60HE case), dusty purple, muted clay
#          and red; FiraCode Nerd Font
#   neon   your original look, exactly as it was before cream was first applied
#          (Yaru magenta, pink accent, Ubuntu Sans, ayu nvim, your kitty and
#          starship colours, your wallpaper)
#
#   ./theme_picker.sh          menu
#   ./theme_picker.sh cream    switch to cream
#   ./theme_picker.sh neon     switch to neon
#   ./theme_picker.sh status   which one is active
#
# The neon snapshot is taken once, the first time cream is applied, and kept in
# ~/.local/share/theme-picker/neon. Switching only asks for sudo the first time
# (packages, Papirus folder colour). Log out and in once after the first cream.
#
# cream touches
#   fonts      FiraCode Nerd Font -> ~/.local/share/fonts, used for UI and terminal
#   GNOME      fonts, accent, icons (Papirus-Dark, grey folders), dock, wallpaper
#   GTK 3/4    ~/.config/gtk-3.0/gtk.css, ~/.config/gtk-4.0/gtk.css (colours only)
#   top bar    shell theme "WarmTheme" in ~/.local/share/themes (User Themes extension)
#   kitty      ~/.config/kitty/warm-theme.conf, included from the end of kitty.conf
#   btop       ~/.config/btop/themes/warm.theme
#   wofi       ~/.config/wofi/style.css
#   starship   palette "warm" in ~/.config/starship.toml (path in cream)
#   neovim     picks lua/themes/{cream,neon}.lua of the nvim config (same as :Theme)
set -euo pipefail

# --- palette ------------------------------------------------------------------------
# greys, darkest to lightest; each step is visible so surfaces layer:
# top bar < content < window/sidebars < header bars/dialogs < cards/menus < hover
deep="#0b0a09"; bg="#131110"; bg_alt="#1d1a17"; raised="#27231f"
surface="#2f2a26"; surface_hi="#3d3732"; border="#4b4540"
muted="#746b61"; dim="#a39888"; text="#e8ddc7"; bright="#f7eed8"   # creamy whites
sand="#d9c49c"; tan="#b8a585"              # warm creams: types, headings, properties
sage="#a9b886"                             # strings in nvim
honey="#dcb67c"                            # creamy honey: the path in the prompt
alu="#a19f9a"; alu_dark="#77756f"          # Wooting 60HE aluminium case / grey keycaps
purple="#725c8c"; purple_light="#ad9bc6"   # dusty purple: selection, switches, focus
orange="#c0875c"; orange_light="#d0a57c"   # muted clay/caramel: keywords, a few highlights
red="#c9584f"; red_light="#db7b72"         # errors, destructive, urgent
green="#8a9b76"; green_br="#a1b08f"        # success, git added
blue="#7f8d9b"; blue_br="#96a3b0"
cyan="#82a0a0"; cyan_br="#9bb6b6"
font="FiraCode Nerd Font"; mono_font="FiraCode Nerd Font Mono"

# never stop silently: name the line that failed
trap 'printf "\033[31merror:\033[0m line %s failed: %s\n" "$LINENO" "$BASH_COMMAND"' ERR

state=~/.local/share/theme-picker
backup=$state/neon
# older versions of this script kept the snapshot in ~/.local/share/warm-theme/backup
if [[ ! -d "$backup" && -d ~/.local/share/warm-theme/backup ]]; then
  mkdir -p "$state"
  mv ~/.local/share/warm-theme/backup "$backup"
  [[ -x ~/.local/share/warm-theme/papirus-folders ]] && mv ~/.local/share/warm-theme/papirus-folders "$state/"
  rmdir ~/.local/share/warm-theme 2>/dev/null || true
fi
say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*"; }

GSETTINGS=(
  "org.gnome.desktop.interface gtk-theme"
  "org.gnome.desktop.interface icon-theme"
  "org.gnome.desktop.interface font-name"
  "org.gnome.desktop.interface document-font-name"
  "org.gnome.desktop.interface monospace-font-name"
  "org.gnome.desktop.interface color-scheme"
  "org.gnome.desktop.interface accent-color"
  "org.gnome.desktop.wm.preferences titlebar-font"
  "org.gnome.desktop.background picture-uri"
  "org.gnome.desktop.background picture-uri-dark"
  "org.gnome.desktop.background picture-options"
  "org.gnome.desktop.background primary-color"
  "org.gnome.shell.extensions.dash-to-dock custom-background-color"
  "org.gnome.shell.extensions.dash-to-dock background-color"
  "org.gnome.shell.extensions.dash-to-dock background-opacity"
  "org.gnome.shell.extensions.dash-to-dock transparency-mode"
)
FILES=(
  ~/.config/starship.toml
  ~/.config/gtk-3.0/gtk.css
  ~/.config/gtk-4.0/gtk.css
  ~/.config/wofi/style.css
  ~/.config/wofi/config
  ~/.config/btop/btop.conf
)
kitty_conf=~/.config/kitty/kitty.conf
# (label kept from the old script name: it marks the line already in your kitty.conf)
kitty_marker="# warm-theme (warm-theme.sh) -- keep last"
nvim_state=${XDG_STATE_HOME:-$HOME/.local/state}/nvim/theme
old_nvim_plugin=~/.config/nvim/lua/plugins/warm-theme.lua

save_backup() {
  [[ -d "$backup" ]] && return 0   # the neon snapshot is taken once and kept
  mkdir -p "$backup/files"
  for key in "${GSETTINGS[@]}"; do
    # shellcheck disable=SC2086
    printf '%s\t%s\n' "$key" "$(gsettings get $key 2>/dev/null || echo __unset__)"
  done > "$backup/gsettings.tsv"
  gsettings get org.gnome.shell enabled-extensions > "$backup/enabled-extensions"
  for f in "${FILES[@]}"; do
    if [[ -e "$f" ]]; then cp -p "$f" "$backup/files/$(echo "${f#"$HOME"/}" | tr / %)"; fi
  done
  echo "saved your current look as the neon snapshot ($backup)"
}

# --- apply -----------------------------------------------------------------------------
apply_fonts() {
  say "Font: $font"
  if fc-list : family | grep -q -x "$font"; then
    echo "already installed"
  else
    local dir=~/.local/share/fonts/FiraCodeNerdFont tmp
    tmp=$(mktemp -d)
    curl -fL --progress-bar -o "$tmp/FiraCode.tar.xz" \
      https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.tar.xz
    mkdir -p "$dir" && tar -xJf "$tmp/FiraCode.tar.xz" -C "$dir" --wildcards '*.ttf'
    rm -rf "$tmp"
    fc-cache -f "$dir" >/dev/null
    fc-list : family | grep -q -x "$font" && echo "installed" || warn "font did not register"
  fi
}

apply_packages() {
  say "Packages: User Themes extension, Papirus icons"
  local need=()
  [[ -d /usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com ]] ||
    need+=(gnome-shell-extension-user-theme)
  [[ -d /usr/share/icons/Papirus-Dark ]] || need+=(papirus-icon-theme)
  if ((${#need[@]})); then
    sudo apt-get -o DPkg::Lock::Timeout=900 install -y "${need[@]}"
  else
    echo "already installed"
  fi
  # violet folders instead of Papirus' default blue (papirus-folders edits the theme
  # in /usr/share/icons, undone by `revert`)
  if [[ ! -x "$state/papirus-folders" ]]; then
    mkdir -p "$state"
    curl -fsSL -o "$state/papirus-folders" \
      https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders
    chmod +x "$state/papirus-folders"
  fi
  if "$state/papirus-folders" -l --theme Papirus-Dark 2>/dev/null | grep -q '> *grey'; then
    echo "Papirus folders: grey already"
  elif sudo "$state/papirus-folders" -C grey --theme Papirus-Dark; then
    echo "Papirus folders: grey (aluminium)"
  else
    warn "papirus-folders failed (output above), folders stay blue; continuing"
  fi
}

write_gtk() {
  say "GTK 3 / GTK 4 colours"
  mkdir -p ~/.config/gtk-3.0 ~/.config/gtk-4.0
  cat > ~/.config/gtk-4.0/gtk.css <<EOF
/* theme_picker.sh -- libadwaita colours (CSS variables, libadwaita 1.6+) */
:root {
  --window-bg-color: $bg_alt;        --window-fg-color: $text;
  --view-bg-color: $bg;              --view-fg-color: $text;
  --headerbar-bg-color: $raised;     --headerbar-fg-color: $bright;
  --headerbar-border-color: $border; --headerbar-backdrop-color: $bg_alt;
  --headerbar-shade-color: rgba(0, 0, 0, 0.45);
  --sidebar-bg-color: $raised;       --sidebar-fg-color: $text;
  --sidebar-backdrop-color: $bg_alt; --sidebar-border-color: $border;
  --secondary-sidebar-bg-color: $bg_alt; --secondary-sidebar-fg-color: $text;
  --secondary-sidebar-backdrop-color: $bg;
  --card-bg-color: $surface;         --card-fg-color: $text;
  --dialog-bg-color: $raised;        --dialog-fg-color: $text;
  --popover-bg-color: $surface;      --popover-fg-color: $text;
  --overview-bg-color: $bg;          --overview-fg-color: $text;
  --thumbnail-bg-color: $surface;    --thumbnail-fg-color: $text;
  --accent-bg-color: $purple;        --accent-fg-color: $bright;  --accent-color: $purple_light;
  --destructive-bg-color: $red;      --destructive-fg-color: $bright; --destructive-color: $red_light;
  --error-bg-color: $red;            --error-fg-color: $bright;   --error-color: $red_light;
  --warning-bg-color: $orange;       --warning-fg-color: $bg;     --warning-color: $orange_light;
  --success-bg-color: #7d8f6a;       --success-fg-color: $bg;     --success-color: $green_br;
}
/* brushed aluminium for the small hardware-like bits */
switch > slider { background-color: $alu; }
scrollbar slider { background-color: $alu_dark; }
scrollbar slider:hover { background-color: $alu; }
/* older libadwaita / GTK 4 apps without libadwaita */
@define-color window_bg_color $bg_alt;    @define-color window_fg_color $text;
@define-color view_bg_color $bg;          @define-color view_fg_color $text;
@define-color headerbar_bg_color $raised; @define-color headerbar_fg_color $bright;
@define-color sidebar_bg_color $raised;   @define-color card_bg_color $surface;
@define-color popover_bg_color $surface;  @define-color dialog_bg_color $raised;
@define-color accent_bg_color $purple;    @define-color accent_fg_color $bright;
@define-color accent_color $purple_light; @define-color destructive_bg_color $red;
@define-color borders $border;
EOF
  cat > ~/.config/gtk-3.0/gtk.css <<EOF
/* theme_picker.sh -- GTK 3 colours (on top of the Yaru-purple-dark theme) */
@define-color theme_bg_color $bg_alt;       @define-color theme_fg_color $text;
@define-color theme_base_color $bg;         @define-color theme_text_color $text;
@define-color theme_selected_bg_color $purple; @define-color theme_selected_fg_color $bright;
@define-color insensitive_bg_color $bg_alt; @define-color insensitive_fg_color $muted;
@define-color insensitive_base_color $bg;
@define-color borders $border;              @define-color unfocused_borders $surface;
@define-color warning_color $orange;        @define-color error_color $red;
@define-color success_color $green;
/* Yaru's own names */
@define-color accent_bg_color $purple;      @define-color accent_color $purple_light;
@define-color headerbar_bg_color $raised;   @define-color headerbar_fg_color $bright;
EOF
  echo "written"
}

write_shell_theme() {
  say "Top bar / overview (shell theme WarmTheme)"
  local dir=~/.local/share/themes/WarmTheme/gnome-shell
  mkdir -p "$dir"
  cat > "$dir/gnome-shell.css" <<EOF
/* theme_picker.sh -- Ubuntu's Yaru dark shell theme with the warm palette on top */
@import url("file:///usr/share/gnome-shell/theme/Yaru-dark/gnome-shell.css");

stage { font-family: "$font"; color: $text; }

/* top bar: flat, darkest surface */
#panel, #panel:overview { background-color: $deep !important; }
#panel .panel-button { color: $text; }
#panel .panel-button:hover, #panel .panel-button:focus { box-shadow: inset 0 0 0 100px $surface !important; color: $bright; }
#panel .panel-button:active, #panel .panel-button:checked { box-shadow: inset 0 0 0 100px $surface_hi !important; color: $bright; }
#panel .panel-button#panelActivities .workspace-dot { background-color: $dim !important; }
#panel .panel-button#panelActivities .workspace-dot:active { background-color: $alu !important; }
#panel .panel-button.clock-display .clock { color: $text; }

/* menus, calendar, quick settings, dialogs */
.popup-menu-content, .candidate-popup-content, .quick-settings, .quick-toggle-menu,
.datemenu-popover, .modal-dialog, .switcher-list, .osd-window, .resize-popup,
.app-folder-dialog, .notification-banner {
  background-color: $surface; border-color: $border; color: $text;
}
.popup-menu-item:hover, .popup-menu-item:focus, .popup-menu-item:selected { background-color: $surface_hi; color: $bright; }
.popup-separator-menu-item .popup-separator-menu-item-separator { background-color: $border; }
.quick-toggle, .quick-menu-toggle .quick-toggle-arrow { background-color: $surface_hi; color: $text; }
.quick-toggle:hover { background-color: $border; }
.quick-toggle:checked, .quick-menu-toggle .quick-toggle-arrow:checked { background-color: $purple; color: $bright; }
.quick-toggle:checked:hover { background-color: $purple_light; }
.slider { -barlevel-active-background-color: $alu_dark; -barlevel-background-color: $surface_hi; -slider-handle-border-color: $alu; color: $alu; }
.message, .message-notification-group .message { background-color: $raised; color: $text; }
.message:hover { background-color: $surface_hi; }
.message .message-title { color: $sand; }
.calendar-day:selected, .calendar .calendar-today { background-color: $purple; color: $bright; }
.calendar-day-with-events { color: $orange_light; }
.events-button, .world-clocks-button, .weather-button { background-color: $raised; }
.events-button:hover, .world-clocks-button:hover, .weather-button:hover { background-color: $surface_hi; }
.events-section-title, .world-clocks-header, .weather-header, .date-label { color: $sand; }
.modal-dialog-button-box .button:default, .button.default { background-color: $purple; color: $bright; }
.button.destructive-action { background-color: $red; color: $bright; }
.osd-window .level { -barlevel-active-background-color: $alu; -barlevel-background-color: $surface_hi; }

/* overview, search, app grid */
#overviewGroup { background-color: $bg; }
.search-entry { background-color: $surface; color: $text; border-color: $border; }
.search-entry:focus { border-color: $alu_dark; }
.search-entry .search-entry-icon { color: $dim; }
.overview-tile:hover, .overview-tile:focus, .grid-search-result:hover,
.list-search-result:hover, .list-search-result:focus { background-color: $surface_hi; }
.overview-tile:selected, .grid-search-result:selected { background-color: $purple; }
.app-folder { background-color: $raised; }
.page-indicator .page-indicator-icon { background-color: $dim; }
.window-caption { background-color: $surface; color: $text; }
.workspace-background { background-color: $bg; }

/* alt-tab */
.switcher-list .item-box:selected, .switcher-list .item-box:hover { background-color: $surface_hi; }
EOF
  local uuid=user-theme@gnome-shell-extensions.gcampax.github.com
  local schemas=/usr/share/gnome-shell/extensions/$uuid/schemas
  # enable it (the shell loads a newly installed extension only after a new login)
  python3 - "$uuid" <<'PY'
import ast, subprocess, sys
uuid = sys.argv[1]
cur = subprocess.run(["gsettings", "get", "org.gnome.shell", "enabled-extensions"],
                     capture_output=True, text=True).stdout.strip().removeprefix("@as ")
exts = ast.literal_eval(cur) if cur else []
if uuid not in exts:
    subprocess.run(["gsettings", "set", "org.gnome.shell", "enabled-extensions", str(exts + [uuid])], check=True)
PY
  # its settings schema lives either globally or inside the extension
  if gsettings set org.gnome.shell.extensions.user-theme name 'WarmTheme' 2>/dev/null ||
     gsettings --schemadir "$schemas" set org.gnome.shell.extensions.user-theme name 'WarmTheme' 2>/dev/null; then
    echo "shell theme selected"
  else
    warn "could not select the shell theme (User Themes not installed?)"
  fi
  echo "written: $dir/gnome-shell.css"
}

apply_gnome() {
  say "GNOME settings"
  gsettings set org.gnome.desktop.interface gtk-theme 'Yaru-purple-dark'
  gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
  gsettings set org.gnome.desktop.interface accent-color 'purple'
  gsettings set org.gnome.desktop.interface font-name "$font 11"
  gsettings set org.gnome.desktop.interface document-font-name "$font 11"
  gsettings set org.gnome.desktop.interface monospace-font-name "$mono_font 11"
  gsettings set org.gnome.desktop.wm.preferences titlebar-font "$font Bold 11"
  # dock: same flat dark as the top bar
  gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode 'FIXED'
  gsettings set org.gnome.shell.extensions.dash-to-dock custom-background-color true
  gsettings set org.gnome.shell.extensions.dash-to-dock background-color "$bg"
  gsettings set org.gnome.shell.extensions.dash-to-dock background-opacity 0.92
  echo "fonts, accent (purple), Papirus-Dark icons, dock"

  # wallpaper: the rice's near-flat warm falloff, one per monitor, spanned
  local wall=~/.local/share/backgrounds/warm-theme.png
  mkdir -p "$(dirname "$wall")"
  python3 - "$wall" "$bg" "#262220" <<'PY'
import re, subprocess, sys
import numpy as np
from PIL import Image
out, dark, light = sys.argv[1], sys.argv[2], sys.argv[3]
rgb = lambda h: np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], float)
mons = []  # (w, h, x, y) from xrandr, else one 2560x1440
try:
    for line in subprocess.run(["xrandr", "--listmonitors"], capture_output=True, text=True).stdout.splitlines():
        m = re.search(r"(\d+)/\d+x(\d+)/\d+\+(\d+)\+(\d+)", line)
        if m:
            mons.append(tuple(map(int, m.groups())))
except FileNotFoundError:
    pass
mons = mons or [(2560, 1440, 0, 0)]
W = max(w + x for w, h, x, y in mons); H = max(h + y for w, h, x, y in mons)
img = np.tile(rgb(dark), (H, W, 1))
bayer = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16 - 0.5
for w, h, x, y in mons:
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - w * 0.5, yy - h * 0.38) / np.hypot(w * 0.5, h * 0.62)
    t = np.clip(1 - d, 0, 1) ** 1.6
    img[y:y+h, x:x+w] = rgb(dark) + (rgb(light) - rgb(dark)) * t[..., None]
img += np.tile(bayer, (H // 4 + 1, W // 4 + 1))[:H, :W, None]
Image.fromarray(np.clip(np.rint(img), 0, 255).astype(np.uint8)).save(out, optimize=True)
print(f"wallpaper {W}x{H} for {len(mons)} monitor(s)")
PY
  gsettings set org.gnome.desktop.background picture-uri "file://$wall"
  gsettings set org.gnome.desktop.background picture-uri-dark "file://$wall"
  gsettings set org.gnome.desktop.background picture-options 'spanned'
  gsettings set org.gnome.desktop.background primary-color "$bg"
}

write_kitty() {
  say "kitty"
  [[ -e "$kitty_conf" ]] || { warn "no $kitty_conf, skipping kitty"; return; }
  cat > ~/.config/kitty/warm-theme.conf <<EOF
# theme_picker.sh -- included last from kitty.conf, so it wins over earlier values
font_family      $mono_font
bold_font        auto
italic_font      auto
bold_italic_font auto

foreground            $text
background            $bg
selection_foreground  $bright
selection_background  $purple
cursor                $bright
cursor_text_color     $bg
url_color             $purple_light

active_border_color   $alu
inactive_border_color $border
bell_border_color     $red

tab_bar_background      $bg
active_tab_foreground   $bright
active_tab_background   $surface_hi
active_tab_font_style   bold
inactive_tab_foreground $dim
inactive_tab_background $bg_alt

mark1_foreground $bg
mark1_background $orange
mark2_foreground $bg
mark2_background $purple_light
mark3_foreground $bg
mark3_background $red_light

color0  $surface
color8  $muted
color1  $red
color9  $red_light
color2  $green
color10 $green_br
color3  $orange
color11 $orange_light
color4  $blue
color12 $blue_br
color5  $purple_light
color13 #bea3dd
color6  $cyan
color14 $cyan_br
color7  $text
color15 $bright
EOF
  if ! grep -q -F "$kitty_marker" "$kitty_conf"; then
    printf '\n%s\ninclude %s\n' "$kitty_marker" "$HOME/.config/kitty/warm-theme.conf" >> "$(readlink -f "$kitty_conf")"
  fi
  # reload running kittys (kitty.conf has allow_remote_control + listen_on)
  pkill -USR1 -x kitty 2>/dev/null || true
  echo "written, running kitty windows reloaded"
}

write_btop() {
  say "btop"
  mkdir -p ~/.config/btop/themes
  cat > ~/.config/btop/themes/warm.theme <<EOF
# theme_picker.sh (cream)
theme[main_bg]="$bg"
theme[main_fg]="$text"
theme[title]="$sand"
theme[hi_fg]="$orange"
theme[selected_bg]="$surface_hi"
theme[selected_fg]="$bright"
theme[inactive_fg]="$muted"
theme[graph_text]="$dim"
theme[meter_bg]="$surface"
theme[proc_misc]="$dim"
theme[cpu_box]="$alu_dark"
theme[mem_box]="$alu_dark"
theme[net_box]="$alu_dark"
theme[proc_box]="$alu_dark"
theme[div_line]="$surface_hi"
theme[temp_start]="$dim"
theme[temp_mid]="$orange"
theme[temp_end]="$red"
theme[cpu_start]="$muted"
theme[cpu_mid]="$dim"
theme[cpu_end]="$orange"
theme[free_start]="$surface_hi"
theme[free_mid]="$border"
theme[free_end]="$muted"
theme[cached_start]="$border"
theme[cached_mid]="$muted"
theme[cached_end]="$dim"
theme[available_start]="$muted"
theme[available_mid]="$dim"
theme[available_end]="$text"
theme[used_start]="$muted"
theme[used_mid]="$orange"
theme[used_end]="$red"
theme[download_start]="$muted"
theme[download_mid]="$purple"
theme[download_end]="$purple_light"
theme[upload_start]="$muted"
theme[upload_mid]="$orange"
theme[upload_end]="$orange_light"
theme[process_start]="$muted"
theme[process_mid]="$dim"
theme[process_end]="$orange"
EOF
  local conf=~/.config/btop/btop.conf
  if [[ -f "$conf" ]]; then
    sed -i -e 's/^color_theme = .*/color_theme = "warm"/' -e 's/^theme_background = .*/theme_background = false/' "$conf"
  else
    printf 'color_theme = "warm"\ntheme_background = false\ntruecolor = true\nrounded_corners = true\ngraph_symbol = "braille"\n' > "$conf"
  fi
  echo "written (restart btop)"
}

write_wofi() {
  say "wofi"
  mkdir -p ~/.config/wofi
  [[ -f ~/.config/wofi/config ]] || printf 'show=drun\nallow_images=true\nimage_size=22\nwidth=640\nheight=380\nprompt=Apps\ninsensitive=true\n' > ~/.config/wofi/config
  cat > ~/.config/wofi/style.css <<EOF
/* theme_picker.sh -- layout after the rice's rofi config */
* { font-family: "$font"; font-size: 11pt; }
window { background-color: $raised; border: 1px solid $border; border-radius: 4px; }
#outer-box { padding: 0; }
#input { margin: 0; padding: 10px 12px; border: none; border-bottom: 1px solid $border;
         border-radius: 0; background-color: $bg_alt; color: $bright; box-shadow: none; }
#input:focus { border-bottom-color: $purple; }
#scroll { margin: 6px; }
#entry { padding: 7px 10px; border-radius: 2px; }
#text { color: $dim; margin-left: 8px; }
#entry:selected { background-color: $surface_hi; outline: none; }
#entry:hover { background-color: $surface; }
#entry:selected #text { color: $orange; }
EOF
  echo "written"
}

write_starship() {
  local conf=~/.config/starship.toml saved
  [[ -f "$conf" ]] || return 0
  say "starship prompt"
  # backed up here too: a first apply from an older version of this script skipped it
  saved="$backup/files/$(echo "${conf#"$HOME"/}" | tr / %)"
  if [[ -d "$backup/files" && ! -e "$saved" ]]; then cp -p "$conf" "$saved"; fi
  # drop an older warm palette (and its comment) so this run's colours win
  python3 - "$conf" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
text = re.sub(r"\n*(?:# theme_picker\.sh[^\n]*\n|# warm-theme\.sh[^\n]*\n)?\[palettes\.warm\]\n(?:(?!\[)[^\n]*\n?)*", "\n", text)
open(path, "w").write(text.rstrip("\n") + "\n")
PY
  if ! grep -q '^\[palettes.warm\]' "$conf"; then
    cat >> "$conf" <<EOF

# theme_picker.sh -- path in honey, user in red, git in purple
[palettes.warm]
color_ok = 'bright-green'
color_danger = 'bright-red'
color_caution = 'bright-yellow'
color_os = 'red'
color_username = 'red'
color_directory = '$honey'
color_git = 'purple'
color_git_added = 'bright-green'
color_git_deleted = 'bright-red'
color_env = '$dim'
color_kubernetes = 'purple'
color_docker = 'blue'
color_shell = ''
color_container = ''
EOF
  fi
  # copy over colour keys of the previous palette that the warm one lacks, then select it
  python3 - "$conf" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
def keys(name):
    m = re.search(r"^\[palettes\." + re.escape(name) + r"\]\n(.*?)(?=^\[|\Z)", text, re.M | re.S)
    return dict(re.findall(r"^(\w+)\s*=\s*(.*)$", m.group(1), re.M)) if m else {}
active = re.search(r"^palette\s*=\s*'([^']*)'", text, re.M)
old = keys(active.group(1)) if active and active.group(1) != "warm" else {}
missing = {k: v for k, v in old.items() if k not in keys("warm")}
if missing:
    text = re.sub(r"^\[palettes\.warm\]\n", lambda m: m.group(0) + "".join(f"{k} = {v}\n" for k, v in missing.items()),
                  text, count=1, flags=re.M)
if active:
    text = re.sub(r"^palette\s*=.*$", "palette = 'warm'", text, count=1, flags=re.M)
else:
    text = "palette = 'warm'\n" + text
open(path, "w").write(text)
PY
  echo "palette 'warm' selected (new prompts pick it up)"
}

write_nvim() {
  # the themes themselves live in the nvim config repo (lua/themes/); this only picks one,
  # the same as running :Theme <name> inside nvim
  local name=${1:-cream}
  say "Neovim ($name)"
  mkdir -p "$(dirname "$nvim_state")"
  echo "$name" > "$nvim_state"
  rm -f "$old_nvim_plugin"   # left over from older versions of this script
  [[ -f ~/.config/nvim/lua/themes/$name.lua ]] || warn "nvim config has no lua/themes/$name.lua (pull the latest config)"
  echo "nvim theme: $name (open nvim instances: :Theme $name)"
}

do_cream() {
  save_backup
  apply_fonts
  apply_packages
  write_gtk
  apply_gnome
  write_shell_theme
  write_kitty
  write_btop
  write_wofi
  write_starship
  write_nvim
  echo cream > "$state/active"
  say "Cream theme active"
  echo "Most of it is live now. Restart open GTK apps, btop and nvim to see them themed."
  if ! gnome-extensions list --enabled 2>/dev/null | grep -q '^user-theme@'; then
    echo "Top bar: log out and back in once (GNOME loads the new User Themes extension at login)."
  fi
}

# --- neon (the original look) ---------------------------------------------------------------
do_neon() {
  [[ -d "$backup" ]] || { echo "no neon snapshot in $backup (it is taken the first time cream is applied)"; exit 1; }
  say "Switching to neon"
  while IFS=$'\t' read -r key value; do
    # shellcheck disable=SC2086
    if [[ "$value" == __unset__ ]]; then continue; fi
    # shellcheck disable=SC2086
    gsettings set $key "$value" 2>/dev/null || warn "could not restore $key"
  done < "$backup/gsettings.tsv"
  # User Themes off again; other extensions you enabled since stay as they are
  python3 - <<'PY'
import ast, subprocess
cur = subprocess.run(["gsettings", "get", "org.gnome.shell", "enabled-extensions"],
                     capture_output=True, text=True).stdout.strip().removeprefix("@as ")
exts = [e for e in (ast.literal_eval(cur) if cur else []) if not e.startswith("user-theme@")]
subprocess.run(["gsettings", "set", "org.gnome.shell", "enabled-extensions", str(exts)], check=True)
PY
  gsettings reset org.gnome.shell.extensions.user-theme name 2>/dev/null ||
    gsettings --schemadir /usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com/schemas \
      reset org.gnome.shell.extensions.user-theme name 2>/dev/null || true
  for f in "${FILES[@]}"; do
    saved="$backup/files/$(echo "${f#"$HOME"/}" | tr / %)"
    if [[ -e "$saved" ]]; then cp -p "$saved" "$f"; else rm -f "$f"; fi
  done
  if [[ -e "$kitty_conf" ]]; then
    real=$(readlink -f "$kitty_conf")
    sed -i "/^$(printf '%s' "$kitty_marker" | sed 's/[][\/.*^$]/\\&/g')\$/,+1d" "$real"
    sed -i -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$real"   # drop trailing blank lines left behind
    pkill -USR1 -x kitty 2>/dev/null || true
  fi
  rm -f ~/.config/kitty/warm-theme.conf ~/.config/btop/themes/warm.theme
  write_nvim neon
  rm -rf ~/.local/share/themes/WarmTheme ~/.local/share/backgrounds/warm-theme.png
  # (Papirus folders stay grey: neon uses the Yaru icons, so it does not show)
  echo neon > "$state/active"
  echo "Neon theme active (snapshot kept, switch back any time). Restart open apps and nvim."
}

active_theme() { cat "$state/active" 2>/dev/null || echo neon; }

choice=${1:-}
if [[ -z "$choice" ]]; then
  current=$(active_theme)
  echo "Active theme: $current"
  echo "  1) cream   warm creams, layered greys, aluminium accents"
  echo "  2) neon    your original look"
  read -r -p "Pick [1/2]: " answer
  case $answer in 1|cream) choice=cream ;; 2|neon) choice=neon ;; *) echo "nothing changed"; exit 0 ;; esac
fi
case "$choice" in
  cream|apply) do_cream ;;
  neon|revert) do_neon ;;
  status) active_theme ;;
  -h|--help) sed -n '2,30p' "$0" ;;
  *) sed -n '2,30p' "$0"; exit 1 ;;
esac
