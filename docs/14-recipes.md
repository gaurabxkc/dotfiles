# 14 — Recipes

"How do I change X." Each entry names the exact file, the exact change, and how
to apply it.

⚠ **Before editing anything, check it isn't machine-generated** —
[06-theme-system.md § What is generated](06-theme-system.md#what-is-generated).

---

## Stow

The repo is `~/dotfiles`; `~/.config/*` and the `~` dotfiles are symlinks into it.
Editing either path edits the same file.

### Add a new config to the repo

```sh
mkdir -p ~/dotfiles/foo/.config
mv ~/.config/foo ~/dotfiles/foo/.config/foo    # MOVE, not copy
cd ~/dotfiles && stow -t ~ foo
```

⚠ **Move, don't copy.** Stow folds a whole directory into a single symlink only
if the target doesn't already exist. If `~/.config/foo` is still there you get
per-file symlinks instead — and `theme-set` destroys those on the next switch,
because it rewrites files with `sed -i` and `mv` rather than writing through them.

For a single file in `~`, the package is just the file:

```sh
mkdir ~/dotfiles/tmux && mv ~/.tmux.conf ~/dotfiles/tmux/.tmux.conf
cd ~/dotfiles && stow -t ~ tmux
```

### After adding or deleting files in a package

```sh
cd ~/dotfiles && stow -R -t ~ hypr     # re-link
```

Not needed for edits — only when files appear or disappear.

### Detach a package

```sh
cd ~/dotfiles && stow -D -t ~ wezterm  # removes the symlinks; files stay in the repo
```

### Check what's linked

```sh
ls -l ~/.config | grep dotfiles
```

### Set up a new machine

```sh
git clone <your-remote> ~/dotfiles && cd ~/dotfiles
stow -t ~ hypr hyprlock waybar swaync sway rofi theme ghostty wezterm \
         btop fastfetch xsettingsd nwg-look gtk qt xdg starship zsh bash vim x11
```

Stow refuses rather than overwrites when a real file is in the way, so a
half-configured machine fails loudly instead of eating your data.

---

## Reload commands

Keep this handy. Most changes need one of these, not a reboot.

| Changed | Run |
|---|---|
| Hyprland config | `hyprctl reload` |
| Waybar | `killall -SIGUSR2 waybar` |
| SwayNC style | `swaync-client --reload-css` |
| SwayNC config | `swaync-client --reload-config` |
| hypridle | `killall hypridle && hypridle &` |
| Ghostty | `Ctrl + Shift + ,` in each window |
| zsh | `reload-zsh` (or open a new terminal) |
| Rofi, btop, hyprlock, Qt apps | Nothing — next launch |
| `environment.d/` | `hyprctl reload`, then relaunch the affected apps |

---

## Appearance

### Change the colour theme

```sh
theme-set --list      # see the eight
theme-set kanagawa    # switch
```

Or press `SUPER + W` for the visual picker.

### Change the wallpaper without changing colours

```sh
wall-pick             # SUPER + SHIFT + W — visual picker
wall-set --random
wall-set --list
wall-set ~/Pictures/Wallpapers/nord/maze.png
```

### Add your own wallpaper

Drop it into `~/Pictures/Wallpapers/<theme-slug>/`. It joins the random rotation
immediately.

Check it isn't too bright for the collection's standard first:

```sh
wall-audit ~/Pictures/my-image.png    # aim for lum <= 70
```

### Tweak a theme's colours

⚠ Not in the generated files. Edit the palette:

```sh
nvim ~/.config/theme/palettes/kanagawa.sh
theme-set kanagawa                     # regenerate everything
```

Hex without a leading `#`. The 19 tokens are documented in
[06-theme-system.md](06-theme-system.md#the-palette).

### Add a whole new theme

Six steps, in [06-theme-system.md § Adding a theme](06-theme-system.md#adding-a-theme).
The one that's easy to miss: **add the slug to the `THEMES=(...)` array** at
`theme/bin/theme-set:19`, or the switcher won't accept it.

---

## Hyprland

### Add or change a keybinding

`~/.config/hypr/modules/binds.lua`, then `hyprctl reload`.

```lua
hl.bind("SUPER + E", hl.dsp.exec_cmd("thunar"))
```

⚠ Use an **absolute path** for anything in `~/.local/bin` — Hyprland's `PATH`
doesn't include it and the failure is silent. And check the combo isn't already
taken:

```sh
grep -n 'SUPER + E' ~/.config/hypr/modules/binds.lua
```

Hyprland fires *every* matching bind, so a duplicate runs both.

### Change window gaps

`~/.config/hypr/modules/decorations.lua`:

```lua
gaps_in  = 2,
gaps_out = { top = 2, bottom = 5, left = 5, right = 5 },
```

`top` is smaller because Waybar already occupies that space.

### Round the window corners

```lua
decoration = { rounding = 10 },
```

Currently `0`, i.e. square.

### Make windows transparent

```lua
decoration = {
    active_opacity   = 1.0,
    inactive_opacity = 0.95,
}
```

### Turn off animations (snappier)

```lua
animations = { enabled = false },
```

### Reduce blur (better battery, less stutter)

```lua
blur = { enabled = true, size = 8, passes = 1 },
```

Currently `size = 15, passes = 2`, which is heavy for Intel graphics. `enabled =
false` removes the cost entirely — but note Waybar and Ghostty are transparent, so
they'll show the wallpaper unblurred.

### Switch from scrolling to the conventional layout

`~/.config/hypr/modules/layout.lua`:

```lua
general = { layout = "dwindle" },
```

The `dwindle` block below is already configured. You'll probably also want to
uncomment the `togglesplit` bind at `binds.lua:77`.

### Make an app float / open on a specific workspace

```sh
hyprctl clients | grep -A2 class     # find the class first
```

Then in `~/.config/hypr/modules/windowrules.lua`:

```lua
hl.window_rule({
    name  = "gimp-floats",
    match = { class = "^(gimp)$" },
    float = true,
    size  = { 1200, 800 },
})

hl.window_rule({
    name  = "obsidian-on-4",
    match = { class = "^(obsidian)$" },
    workspace = "4",
})
```

### Configure an external monitor

```sh
hyprctl monitors     # names and available modes
```

`~/.config/hypr/modules/monitors.lua`:

```lua
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "auto", scale = "1" })
```

To mirror rather than extend, add `mirror = "eDP-1"`.

### Adjust the display scale

```lua
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = "1.5" })
```

### Change the touchpad

`~/.config/hypr/modules/input.lua`:

```lua
touchpad = {
    natural_scroll = false,   -- traditional scroll direction
    scroll_factor  = 0.5,     -- faster (currently 0.2)
},
```

### Start a program at login

`~/.config/hypr/modules/autostart.lua`, inside the existing function:

```lua
hl.exec_cmd("nextcloud --background")
```

Absolute paths for anything in `~/.local/bin`.

---

## Waybar

### Move or remove a module

`~/.config/waybar/config.jsonc` — reorder or delete from the `modules-left`,
`modules-center`, `modules-right` arrays. Then
`killall -SIGUSR2 waybar`.

Removing a module from the array leaves its definition in place, so it's easy to
put back.

### Change the bar height

```jsonc
"height": 42,
"spacing": 6,
```

### Change the bar font size

`~/.config/waybar/style.css` line 30:

```css
font-size: 11pt;
```

Modules that bump to 11pt with `<span size='11pt'>` need editing separately if
you want them proportional.

### Add an app to the launcher row

`~/.config/waybar/modules/distro.jsonc` — add a module:

```jsonc
"custom/gimp": {
  "format": "",
  "tooltip": false,
  "on-click": "gimp"
}
```

Then add `"custom/gimp"` to the `group/distro-group` modules array in
`modules/groups.jsonc`. Colour it in `tokens/widget.css` if you want.

### Add a custom module

```jsonc
// modules/mymodule.jsonc
{
  "custom/weather": {
    "exec": "~/.local/bin/weather.sh",
    "interval": 900,
    "format": " {}",
    "tooltip": false
  }
}
```

Three steps, all required:

1. Create the file in `modules/`
2. Add it to the `include` array in `config.jsonc`
3. Add its name to one of the `modules-*` arrays

Miss step 3 and it silently doesn't appear.

### Change a widget's colour

Swap the `@token` name in `tokens/widget.css` — **never** the hex:

```css
#battery { background-color: @surface_container_high; }
```

⚠ Don't edit `tokens/colors.css`. It's generated.

### Change a capsule's shape

`tokens/widget.css` (or `batt-clock.css` for the battery and clock):

```css
#clock { border-radius: 8px; padding: 0 14px; margin: 4px 2px; }
```

---

## Lock screen and idle

### Change when the screen locks

`~/.config/hypr/hypridle.conf` — the `timeout = 300` listener. Keep it above the
240 s warning listener or you get locked with no notice.

```sh
killall hypridle && hypridle &
```

### Never auto-suspend

Delete or comment the `600` and `1800` listeners.

### Temporarily stop it (presentation, long download)

```sh
systemd-inhibit --what=idle --why="presenting" sleep 3600
```

### Change the lock screen clock

`~/.config/hyprlock/layouts/layout-dashboard.conf` — the clock `label` block's
`font_size` and its `date +"%H:%M"` format string.

⚠ Don't touch the `$mono_*` or `$wall` lines; they're generated.

Test with `hyprlock --immediate`, and have another TTY ready
(`Ctrl + Alt + F3`) in case the input field stops rendering.

### Less blurry lock screen background

Same file, the `background` block: lower `blur_passes` (or set `0`), raise
`brightness` from `0.15`.

### Turn off fingerprint unlock

`~/.config/hypr/hyprlock.conf`:

```ini
auth { fingerprint { enabled = false } }
```

---

## Shell

### Add an alias

`~/.zshrc`, in the aliases block around line 37:

```sh
alias gs="git status"
```

Then `reload-zsh`.

### Add to PATH

```sh
export PATH="$HOME/my/bin:$PATH"
```

Near line 77.

### Change the prompt

`~/.config/starship.toml` — **above line 154 only**. Everything from
`# >>> theme-set palette >>>` down is regenerated on every theme switch.

```sh
grep -n 'theme-set palette' ~/.config/starship.toml    # find the boundary
```

To remove a segment, delete it from the `format` string at the top.

### Speed up shell startup

```sh
time zsh -i -c exit
```

The usual suspects are `compinit` and the `eval "$(…)"` calls. NVM is already
lazy-loaded, and the `compinit` daily-cache guard now works (it used to test an
unset variable and take the slow path every time).

---

## Applications

### Change the default terminal

`~/.config/hypr/modules/binds.lua:7`:

```lua
local terminal = "alacritty"
```

Also update `waybar/modules/distro.jsonc` and `sway/config.d/00-vars.conf` if you
want them consistent.

### Make bat, fzf or zathura match the theme

Already automatic — they follow `theme-set`. To change *which* bat theme a
palette uses, edit the `BAT=` line in `theme/palettes/<slug>.sh`
(`bat --list-themes` shows the options), then `theme-set <slug>`.

### Change which app opens a file type

```sh
xdg-mime query default application/pdf      # what now?
xdg-mime default org.gnome.Evince.desktop application/pdf
```

This edits `mimeapps.list` correctly for you.

### Change the terminal font

`~/.config/ghostty/config`:

```ini
font-family = JetBrainsMono Nerd Font
font-size = 15
```

`Ctrl + Shift + ,` to reload.

```sh
fc-list : family | sort -u | less    # what's installed
```

### Make the terminal opaque

```ini
background-opacity = 1.0
```

### Change the cursor shader

```ini
custom-shader = ~/.config/ghostty/shaders/ripple_cursor.glsl
```

Seven are available in that directory. Delete both `custom-shader` lines to
disable.

---

## Neovim

### Add a plugin

Create a file in the right folder — no registration needed:

```lua
-- ~/.config/nvim/lua/gaurab/plugins/tools/myplugin.lua
return {
    "author/myplugin",
    config = function() require("myplugin").setup({}) end,
}
```

Then `:Lazy sync`.

### Add a language server

`:Mason`, find it, press `i`. To make it permanent, add it to the `servers` table
in `lua/gaurab/plugins/lsp/mason.lua`.

### Turn off format-on-save

`lua/gaurab/plugins/editor/formatting.lua` — remove the `format_on_save` block.

### Change the colorscheme

`<leader>th` picks one interactively and it persists — until the next
`theme-set` run overwrites it, since the desktop theme drives Neovim's.

To decouple them permanently, remove `gen_nvim` from the run order at the bottom
of `theme/bin/theme-set`.

---

## System

### Update everything

```sh
sudo pacman -Syu     # repos
yay -Syu             # repos + AUR
```

Never `pacman -Sy` without `-u` — partial upgrades break Arch.

### Install a package

```sh
pacman -Ss <search>
sudo pacman -S <package>
yay -S <aur-package>
```

### Free disk space

```sh
sudo pacman -Rns $(pacman -Qtdq)    # orphaned dependencies
paccache -r                         # old package cache
dust ~/                             # what's actually big
```

### Get a login prompt back

`/etc/ly/config.ini`, comment out `auto_login_user` and `auto_login_session`.

---

## Emergencies

### Hyprland won't start

1. `Ctrl + Alt + F3` for a text console, log in
2. `cat ~/ly-session.log` and `cat /run/user/1000/hypr/*/hyprland.log`
3. `luac -p ~/.config/hypr/hyprland.lua` to check for syntax errors
4. `cd ~/.config && git diff` — see what you changed
5. `git checkout -- hypr/` — undo it
6. `sudo systemctl restart ly@tty2`

### The bar disappeared

```sh
pkill -SIGUSR1 waybar     # it may just be hidden
killall waybar; waybar &  # restart it
waybar                    # run in the foreground to see errors
```

### The screen is stuck locked

`Ctrl + Alt + F3`, log in, `killall hyprlock`.

### Screen sharing shows black

```sh
systemctl --user restart xdg-desktop-portal xdg-desktop-portal-hyprland
```

### No audio

```sh
systemctl --user restart pipewire wireplumber
wpctl status                  # is a sink there?
wpctl set-default <id>        # pick the right output
```

### The keyboard seems dead

You're probably in the presentation submap. Press `Escape`.

### A theme switch left things inconsistent

```sh
theme-set "$(theme-set)"     # re-apply the current theme
```

Every write is idempotent, so re-running is always safe. If you ran `nwg-look`,
this is the fix.

### Undo everything since the last commit

```sh
cd ~/dotfiles
git diff                  # look first
git checkout -- .         # revert all tracked files
```

⚠ There is no remote, so a commit is your only backup. See
[12-system-layer.md](12-system-layer.md#backups).

---

**Next:** [15-gotchas-and-known-issues.md](15-gotchas-and-known-issues.md).
