# desk — the control menu

One nested rofi menu over the whole desktop, plus a direct keybind for each
common action. `SUPER + ALT + Space` opens it.

```sh
desk-menu                    the root menu
desk-menu style              open a submenu directly
desk-menu system wifi        jump straight to a leaf

desk-font [slug]             font profile picker (no slug = menu)
desk-wifi  desk-bluetooth  desk-audio  desk-power  desk-monitor
```

```
Style                          System                      Session
  Theme      → theme-pick        Wi-Fi        → nmcli        → powermenu.sh
  Wallpaper  → wall-pick         Bluetooth    → bluetoothctl
  Font       → desk-font         Audio        → wpctl
  Bar        → bar-pick          Power        → powerprofilesctl
  Launcher   → launcher-pick     Displays     → hyprctl
  Prompt     → prompt-pick       Night light  → nightlight.sh
  Panel      → panel-pick
  Wall audit → wall-audit
```

## How it works

**argv is the path into the tree.** `desk-menu system wifi` is the same script
as `desk-menu`, entered two levels down — which is why the keybinds do not
duplicate the menu's entries and the two can never drift apart.

Everything the menu reaches already existed or is a thin rofi frontend over a
CLI that was already installed. Nothing here is a second source of truth: the
Wi-Fi entries drive NetworkManager (so nm-applet agrees), the volume entries
drive `wpctl` with the same `@DEFAULT_AUDIO_SINK@` target as the media keys in
`binds.lua`, and Session delegates to the existing `powermenu.sh` rather than
reimplementing its five actions.

`lib/menu.sh` holds the five helpers every tool talks to the user through —
`menu` `ask` `getpass` `confirm` `note` — so all the levels look identical and
there is one place to change that.

```
~/.config/desk/
  lib/menu.sh      shared rofi helpers -- source, don't execute
  bin/desk-menu    the entry point; argv is the path into the tree
  bin/desk-font    font profile picker (the profiles live in theme/fonts/)
                   -- the only style axis with a rofi picker rather than a
                   carousel; the rest live in theme/bin/*-pick
  bin/desk-{wifi,bluetooth,audio,power,monitor}
```

`bin/` is symlinked into `~/.local/bin`, same arrangement as the `theme`
package, so the tools are on `$PATH` while living in the repo.

## Fonts and elements

`desk-font` is only the picker. The profiles and every generated file live in
the theme system — see [`theme/README.md`](../../../theme/.config/theme/README.md). A profile is
families + sizes the way a palette is colours, and `theme-set --font <slug>`
regenerates ghostty, waybar, GTK 2/3/4, xsettingsd and rofi from it.

**Bar, Launcher, Prompt and Panel** are not `desk-*` scripts at all. Each is a
`*-pick` in `theme/bin/` alongside `theme-pick` and `wall-pick`, because they are
the same GTK carousel rather than a rofi list. The Style entries just spawn them
by absolute path, the way Theme and Wallpaper already do, and each has its own
keybind — `SUPER + CTRL` plus the element's initial: `B` bar, `R` rofi, `P`
prompt, `N` notification panel. Font is the odd one out at `SUPER + ALT + W`,
because it is the only one that really is a rofi list.

## Displays

`desk-monitor` writes `~/.config/hypr/monitors.local.lua` and reloads. It never uses
`hyprctl keyword monitor`: runtime keywords are lost on the next `hyprctl
reload`, and `theme-set` reloads on **every theme switch**, so a keyword-only
preset would silently revert minutes later.

That file is plain Lua returning a list of `hl.monitor()` tables, which
`hypr/modules/monitors.lua` merges field by field over its defaults — so the
presets record only position, `disabled` or `mirror`, plus any scale picked in
the Scale menu. Delete it to fall back to the defaults in `monitors.lua`.

## Gotchas worth remembering

- **Hyprland's own `PATH` has no `~/.local/bin`**, so every keybind in
  `binds.lua` spells the script out as `~/.config/desk/bin/…`. `exec_cmd("desk-menu")`
  fails silently, with no error anywhere. Same trap the theme tools hit.
- **`-no-custom` on every menu**, copied from `powermenu.sh`. Without it a stray
  Enter on typed text returns that text, which then matches no `case` arm and
  the script exits having silently done nothing.
- **`wpctl status` is the only place the device id and the default marker
  exist** — there is no `--json`. Parsing it has to be bounded by *both* the
  top-level group and the section: `Video` has its own `Sources:` header (the
  webcam) and `Filters` carries its own `*` default marker.
- **One SSID usually appears twice**, once per band, and the connected one is
  not necessarily the stronger. `desk-wifi` keeps the strongest row per SSID and
  carries the in-use marker over from whichever row had it.
- **`nmcli -t` escapes colons inside SSIDs as `\:`** but awk still splits on
  them, so the tail has to be rejoined and the backslashes dropped.
- **Bluetooth's soft-block lives in rfkill, not bluetoothctl.** `bluetoothctl
  power on` fails while the adapter is blocked, so `desk-bluetooth` unblocks
  first — the order `sway/scripts/bluetooth-toggle.sh` already used.
- **"Keep awake" kills hypridle** rather than editing `hypridle.conf`, so the
  6-stage idle ladder is never mutated and restarting restores it exactly.
- **Mirror re-enables a disabled external.** Asking to mirror onto an output you
  previously disabled turns it back on, which is almost always what was meant.

## Known limitations

- **Power profiles need `power-profiles-daemon`**, which is a separate install
  (`sudo pacman -S power-profiles-daemon` then `sudo systemctl enable --now
  power-profiles-daemon`). Until then the Power profile entry explains that
  rather than failing silently. `tlp` is not used here.
- **No drag-to-arrange.** nwg-displays only writes hyprlang, and this config is
  pure Lua, so layouts come from the presets (left-to-right for Extend). For
  anything else, edit `monitors.local.lua` or the defaults by hand.
- **Bluetooth pairing only covers the "just works" case.** A device that needs a
  passkey confirmation has nowhere to display it from a rofi menu; the menu
  offers Blueman for that.
