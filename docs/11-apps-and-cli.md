# 11 — Applications and CLI tools

The smaller pieces: the launcher, terminal utilities, media players, and which
application opens which file.

---

## Rofi — the launcher

`SUPER + Space`. Also does the clipboard history picker and the power menu.

`~/.config/rofi/config.rasi` is 174 lines, of which **almost everything is
commented-out reference documentation**. Only three things are live:

```rasi
configuration {
  timeout     { action: "kb-cancel"; delay: 0; }
  filebrowser { directories-first: true; sorting-method: "name"; }
}

@theme "/home/gaurab/.local/share/rofi/themes/gruvbox-material.rasi"
```

**The mode list is commented out**, meaning Rofi has no configured modes. Each
caller passes what it needs:

| Caller | Invocation |
|---|---|
| `SUPER + Space` | `rofi -show drun -show-icons` |
| `SUPER + SHIFT + Space` | `rofi -show run` |
| `SUPER + V` | `rofi -dmenu -display-columns 2` (clipboard history) |
| Waybar power button | `rofi -dmenu -i -p "Power" -no-custom` |

`drun` searches desktop applications by name; `run` executes a raw command.

### ⚠ Theming

Two generated things and one you should edit:

| File | Status |
|---|---|
| `~/.local/share/rofi/themes/<slug>.rasi` | ⚠ **Fully generated** — regenerated on every switch |
| The `@theme` line in `rofi/config.rasi` | ⚠ **Generated** — `sed`-patched. The rest of the file is yours |
| `~/.config/theme/templates/rofi-<launcher>.rasi` | ★ **Edit this** — which one is active comes from `theme/launchers/<slug>.sh` |

Three layouts ship: `squared` (the "Rofi Squared / Nord" theme by Newman
Sanchez, the original), `spotlight` and `grid`. Switch with
`theme-set --launcher <slug>` or `launcher-pick` (`SUPER + CTRL + R`).
`gen_rofi()` substitutes exactly six lines into the active template — `font`,
`bg0`, `bg1`, `fg0`, `accent-color`, `urgent-color` — and passes everything
else through.

So to change the launcher's font, width or number of visible entries, edit the
template:

```rasi
font: "FiraCode Nerd Font Medium 12";
window   { width: 480; }
listview { lines: 8; columns: 1; }
```

Then `theme-set <current-theme>` to regenerate. Changes apply on Rofi's **next
launch** — it's a short-lived process, so just close and reopen it.

> `~/.local/share/rofi/themes/` also holds about twenty unrelated pre-existing
> themes (`spotlight-dark`, `windows11-*`, `rounded-*`) that `theme-set` never
> touches. The two commented `//@theme` lines above the active one are leftovers
> from that era.

---

## btop — system monitor

```sh
btop
```

Live CPU, memory, network and process view. Configured with **vim keys enabled**
(`j`/`k` to move), rounded corners, braille graphs, transparent background, and
processes sorted by memory.

| Setting | Value |
|---|---|
| `shown_boxes` | `net proc mem cpu` |
| `update_ms` | 2000 |
| `proc_sorting` | `memory` |
| `vim_keys` | true |
| `theme_background` | false — transparent, so your wallpaper shows through |

⚠ **`color_theme` is generated** by `theme-set`. Everything else in
`btop.conf` is yours — though note btop also rewrites the file itself whenever
you change a setting in its UI.

⚠ **`btop/themes/catppuccin.theme` and `rose-pine.theme` are fully generated.**
Those two palettes have no stock btop theme, so `theme-set` synthesises them.
Don't edit them; the other six themes use stock files from
`/usr/share/btop/themes/`.

btop reads its theme at startup, so a theme switch takes effect next launch.

---

## fastfetch — system info

```sh
fastfetch
```

The distro logo plus system specs. `config.jsonc` is 321 lines, entirely
hand-maintained — `theme-set` doesn't touch it.

Shows: OS, host, kernel, uptime, packages, shell, display, DE/WM, theme, icons,
font, cursor, terminal, CPU, GPU, memory, swap, disk, local IP, battery, power
adapter, locale, and a colour bar. Each row has a nerd-font icon.

Disk display hides `/efi`, `/boot` and `/boot/*`. Local IP shows IPv4 on the
default route only.

To remove a row, delete its object from the `modules` array.

---

## mpv — video player

`~/.config/mpv/mpv.conf`. Hand-maintained, and tuned for this specific laptop.

```ini
sub-font="Iosevka Nerd Font"     # matches the terminal
sub-font-size=25
sub-border-size=2
sub-shadow-offset=1

hwdec=auto-safe                  # hardware decoding where it's known safe
vo=gpu                           # deliberately NOT gpu-next
gpu-api=vulkan

scale=bilinear                   # cheap scaling
cscale=bilinear
dscale=bilinear
tone-mapping=clip                # HDR content on an SDR screen

save-position-on-quit=yes
autofit-larger=90%x90%
```

⚠ **The comment in the file is worth quoting:**

> DO NOT use `profile=gpu-hq` on a laptop. It will overheat it.

`gpu-hq` enables expensive scalers. On an i3-1215U with integrated graphics
that means sustained high temperatures. The bilinear scalers here are the
deliberate opposite choice.

`save-position-on-quit` means closing a video and reopening it resumes where you
were.

---

## zathura — PDF reader

The default PDF handler. Vim-style keys: `j`/`k` scroll, `/` searches, `Tab`
shows the index.

```ini
set selection-clipboard clipboard
set recolor true                     # invert white pages to dark
set recolor-lightcolor "#1e1e2e"
set recolor-darkcolor  "#cdd6f4"
set scroll-step 300
```

`recolor` is the important one — it inverts documents so white PDF pages become
dark. Toggle it at runtime with `Ctrl + R`.

⚠ **The eight colour lines are generated** by `theme-set`'s `gen_zathura()`
step — they used to be hardcoded Catppuccin, so zathura stayed Catppuccin no
matter the desktop theme. Everything else in `zathurarc` (keybindings, scroll
step, `recolor`) is hand-maintained. Zathura reads its config at startup, so a
theme switch applies on next launch.

---

## Music

Three ways to play Spotify, which is more than necessary:

| Tool | Status |
|---|---|
| **spotify-launcher** | The official client. `SUPER + S`, and what the window rule targets |
| `spotify-player` | A TUI client. Configured (`theme = "dracula"`, 320 kbps, media controls, cover art cache) |
| `ncspot` | Another TUI client. Config file is **0 bytes** — all defaults. Effectively abandoned |

`spicetify` customises the official client: `color_scheme = Retro`, the
`marketplace` and `lyrics-plus` custom apps, and various UI tweaks.

> `spotify-player/app.toml` contains a `client_id` — a Spotify OAuth application
> identifier. It's public by design rather than secret, but treat the file as
> sensitive if you ever share it. Actual OAuth tokens live in
> `~/.cache/spotify-player/`, not in the config.

None of these follow the desktop theme.

---

## Other tools

| Tool | Config | Notes |
|---|---|---|
| `htop` | `htop/htoprc` | **Self-rewriting** — htop overwrites it whenever you change a setting in its UI. Two-column layout, mouse enabled, 1.5 s refresh |
| `yazi` | none | Terminal file manager. Launch with `y` (the shell wrapper that follows its directory) |
| `yay` | none | AUR helper, running on defaults |
| `thefuck` | all defaults | Every setting commented out. Aliased as `fuck` and `fk` |
| `rclone` | `rclone/rclone.conf` | One remote, `gdrive` (personal Google Drive). Mount point appears to be `~/GDRIVE` |
| `nemo` | — | The graphical file manager. `SUPER + F` |

> **`rclone.conf` contains an OAuth token.** Its permissions are correctly
> `-rw-------`, and the repo's `.gitignore` excludes it. Leave both as they are —
> don't add it to the whitelist.

---

## Default applications

`~/.config/mimeapps.list` decides what opens when you double-click a file.

| File type | Opens in |
|---|---|
| PDF | zathura |
| `.docx`, `.doc` | **Word Online** (browser) |
| `.xlsx`, `.xls` | **Excel Online** |
| `.pptx`, `.ppt` | **PowerPoint Online** |
| `discord://` links | Vesktop |
| `claude://` links | Claude Desktop |
| `claude-cli://` links | The Claude Code URL handler |

> Office used to be inconsistent: double-clicking a `.docx` opened Word Online,
> but the Waybar office icon launched `onlyoffice-desktopeditors` — which isn't
> even installed, so it did nothing. The Waybar button now opens `office.com`,
> matching `mimeapps.list`. To go the other way instead, install OnlyOffice and
> point the six office lines here at `onlyoffice-desktopeditors.desktop`.

### Changing a default

```sh
# what handles this type now?
xdg-mime query default application/pdf

# list available handlers
ls /usr/share/applications/ ~/.local/share/applications/

# set a new one
xdg-mime default org.gnome.Evince.desktop application/pdf
```

`xdg-mime default` edits `mimeapps.list` for you — usually easier than editing
it by hand.

---

## GTK and Qt appearance

Linux applications come from two toolkits and each needs telling separately.

### GTK apps (Nemo, Nautilus, most GNOME apps)

| File | Generated part | Yours |
|---|---|---|
| `gtk-3.0/settings.ini` | ⚠ `gtk-theme-name=` | icon theme (Adwaita), font (Segoe UI Variable Static Text 10), cursor, hinting |
| `gtk-4.0/settings.ini` | ⚠ `gtk-theme-name=` | same |
| `gtk-4.0/gtk.css`, `gtk-dark.css`, `assets` | ⚠ **symlinks**, created *or deleted* per theme | nothing — don't hand-create these |
| `xsettingsd/xsettingsd.conf` | ⚠ `Net/ThemeName` | icon theme, cursor, Xft |
| `~/.gtkrc-2.0` | ⚠ `gtk-theme-name=` | GTK2 apps |

GTK4 resolves themes **by file, not by name**, which is why the symlinks exist.
Themes ship different subsets, so anything the incoming theme lacks must be
*removed* — otherwise a stale link blends the previous theme in. You can see this
right now: Gruvbox-Material-Dark ships no `gtk-dark.css`, so only two of the
three links exist.

`~/.gtkrc-2.0` (for legacy GTK2 apps) is written by **both** nwg-look and
`theme-set` — it used to be nwg-look only, so GTK2 apps were stuck on whatever
theme nwg-look last set. Its own header says not to edit it; put customisations
in `~/.gtkrc-2.0.mine` instead.

### Qt apps (Kvantum-themed)

Qt theming here is **entirely indirect**, which explains why it's the weakest
link:

```
theme-set  ──writes──►  Kvantum/kvantum.kvconfig  (theme= line only)
                                  ▲
                                  │ qt5ct/qt6ct defer to Kvantum
                                  │
              qt5ct.conf:  style=kvantum
              qt6ct.conf:  style=kvantum-dark
```

`theme-set` **never touches qt5ct or qt6ct**. They're configured once to hand
control to Kvantum, and their `color_scheme_path` points at a *static*
`darker.conf`.

⚠ **Only catppuccin and gruvbox-material have real Kvantum themes.** The other
six palettes carry `KVANTUM="__fallback__:Kv*"` and get a generic dark theme with
a warning. Nothing can be installed to fix this — no Kvantum theme exists for
them. See [06-theme-system.md](06-theme-system.md#known-limitations).

### nwg-look no longer fights the theme switcher

`nwg-look` is a GUI theme-setting tool. Its config used to have
`export-settings-ini`, `export-gtkrc-20`, `export-index-theme`,
`export-xsettingsd` and `export-gtk4-symlinks` all enabled — so running it
**rewrote exactly the files and symlinks `theme-set` owns**, silently desyncing
the desktop from `theme/state`.

All five are now `false`. nwg-look still previews themes and shows you what's
installed; `theme-set` owns the files.
→ [15-gotchas](15-gotchas-and-known-issues.md#nwg-look-silently-fought-theme-set)

---

**Next:** [12-system-layer.md](12-system-layer.md).
