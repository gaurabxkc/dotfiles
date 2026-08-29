# 16 — Desk menu

The control surface: one nested rofi menu over the desktop, plus a direct
keybind per common action. Package: `desk/`, deep dive in
[`desk/.config/desk/README.md`](../desk/.config/desk/README.md).

`SUPER + ALT + Space` opens the root.

```
Style                        System                      Session
  Theme      → theme-pick      Wi-Fi                       → powermenu.sh
  Wallpaper  → wall-pick       Bluetooth
  Font       → desk-font       Audio
  Wall audit → wall-audit      Power
                               Displays
                               Night light
```

## Keybindings

All on `SUPER + ALT`, because `SUPER` and `SUPER + SHIFT` are both crowded.

| Bind | Action |
|---|---|
| `SUPER + ALT + Space` | the root menu |
| `SUPER + ALT + W` | font picker — joins `SUPER+W` theme, `SUPER+SHIFT+W` wallpaper |
| `SUPER + ALT + N` | Wi-Fi |
| `SUPER + ALT + B` | Bluetooth |
| `SUPER + ALT + A` | audio devices |
| `SUPER + ALT + D` | displays |
| — | `desk-menu system doctor` — the desktop check, no keybind |
| `SUPER + ALT + Q` | session / power menu |

Already taken on the same modifier, do not reuse: `ALT + L` lock, `ALT + M`
exit, `ALT + F` maximise, `ALT + P` the presentation submap (`input.lua`).

## Why the keybinds are not duplicated entries

`desk-menu`'s argv **is** the path into the tree — `desk-menu system wifi` is
the same script entered two levels down. Every keybind above is that, so the
menu and the keys cannot drift apart.

## Displays

`desk-monitor` owns `~/.config/hypr/monitors.conf`, and so does nwg-displays.
It is hyprlang; this config is Lua, so `hypr/modules/monitors.lua` parses it
back into `hl.monitor()` calls — the same trick `env.lua` uses on
`environment.d`, for the same reason. Delete the file to fall back to the
defaults at the bottom of `monitors.lua`.

Nothing here uses `hyprctl keyword monitor`: those are runtime-only and
`theme-set` runs `hyprctl reload` on every theme switch, so a keyword-only
layout would silently revert.

## Needs installing

Two entries degrade to a notification explaining the install rather than
failing silently:

```sh
sudo pacman -S power-profiles-daemon
sudo systemctl enable --now power-profiles-daemon   # Power → Power profile
sudo pacman -S nwg-displays                         # Displays → Arrange
```

## See also

- [06 — Theme system](06-theme-system.md) — font profiles live there, not here
- [03 — Keybindings](03-keybindings.md) — the full bind table
