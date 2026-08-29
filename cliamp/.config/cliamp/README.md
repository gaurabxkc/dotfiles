# cliamp — startup flags

A retro terminal music player (Winamp 2.x). This package is **only**
`bin/cliamp-launch`; everything else in `~/.config/cliamp/` is runtime state and
is deliberately untracked.

```sh
cliamp-launch                 the TUI, on Spotify, ClassicPeak, flat EQ
cliamp-launch status          subcommands pass through unchanged
cliamp-launch spotify reset   clear credentials and force re-auth
```

`bin/` is symlinked into `~/.local/bin`, same arrangement as the `desk` and
`theme` packages.

## Why a wrapper and not config.toml

cliamp's `config.toml` accepts a `theme` key and per-provider sections
(`[spotify]`, `[ytmusic]`, …) — nothing else. `cliamp setup` writes only those,
and the TOML decoder ignores unknown keys **silently**, so a guessed
`provider = "spotify"` looks like it took effect and does nothing at all.

So every behavioural setting is a CLI flag, and flags need somewhere to live.
Putting them in the zsh alias alone would leave rofi launches on the default
provider; putting them in both the alias and the `.desktop` entry means two
copies to keep in sync. One script, called by both, avoids that.

⚠ The `.desktop` entry must use the **absolute** path
`~/.config/cliamp/bin/cliamp-launch`. Hyprland's `PATH` does not include
`~/.local/bin`, so a bare `cliamp-launch` works when typed in a terminal and
fails silently from rofi — see `docs/02-hyprland.md`.

## What is untracked, and why

| file | contents |
|---|---|
| `spotify_credentials.json` | **live OAuth refresh token** — never commit |
| `config.toml` | client_id, bitrate, and the `theme` line theme-set rewrites |
| `resume.json`, `history.toml`, `cliamp.log`, `cliamp.sock*` | runtime state |

Stow folds a single `bin` symlink into the existing real directory, so those
stay put as ordinary files.

## Theme

Not set here — `theme-set` owns it, writing `theme = "…"` into `config.toml` via
`gen_cliamp`, so cliamp follows a theme switch like everything else. Eight of the
nine palettes map to a cliamp theme by exact name; `gruvbox-material` maps to
`gruvbox`. cliamp does not watch the file, so it applies at next launch.

## Spotify

Authenticates against a personal Developer app rather than the shared librespot
keymaster ID, which is rate-limited globally across every librespot-derived
client and handed out a 24-hour ban on first use. The trade-off is that apps
registered after 2024-11-27 cannot call `/v1/search`, so in-app search is
unavailable — browse Liked Songs and playlists, and `/` filters the loaded list
locally. The reasoning is written up in `config.toml`'s own comments.
