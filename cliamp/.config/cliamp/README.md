# cliamp — configuration

A retro terminal music player (Winamp 2.x). This package tracks **nothing but
this README**: `config.toml` holds live credentials and is rewritten by
`theme-set`, so it stays untracked, and everything else in `~/.config/cliamp/`
is runtime state.

```sh
cliamp                  the TUI
cliamp status           subcommands work as normal
cliamp spotify reset    clear credentials and force re-auth
```

## There is no wrapper any more

There used to be a `bin/cliamp-launch` script here, on the belief that
cliamp's `config.toml` accepted only a `theme` key plus the per-provider
sections, and that every behavioural setting therefore had to be a CLI flag.

**That belief was wrong.** `config/config.go` reads all of these from
`config.toml`, in v1.63.2 as well as v2.x:

```
volume  volume_min  vis_volume_linked  repeat  shuffle  mono  auto_play
seek_large_step_sec  eq  eq_preset  theme  provider  visualizer
sample_rate  buffer_ms  resample_quality  bit_depth  speed  simplified
hide_help_bar  audio_device  initial_directory  padding_horizontal
padding_vertical  log_level  low_power
```

The wrapper was passing `--provider`, `--visualizer`, `--eq-preset` and
`--vol`, all of which have config keys. Worse, flags override the config
file, so `--eq-preset Flat` silently discarded the EQ curve in `config.toml`
for as long as the wrapper existed. It is gone; `config.toml` is the single
source of truth and the `.desktop` entry calls `cliamp` directly.

## EQ: cut, never boost

`player/eq.go` chains ten Audio-EQ-Cookbook peaking biquads straight into the
sample buffer. There is no preamp, no limiter and no clamp anywhere after
them, so a positive band gain clips on peaks — and the 12k/14k/16k filters
overlap, so their boosts stack well past their nominal value.

Keep a 0 dB ceiling, cut the other bands, and make the loudness back up with
`volume`.

Note also that the custom `eq` array only applies when `eq_preset` is `""` or
`"Custom"` (`config.go:915`). Naming a real preset silently discards it.

## Spotify

Authenticates against a personal Developer app rather than the shared
librespot keymaster ID, which is rate-limited globally across every
librespot-derived client and hands out a 24-hour ban on first use.

**Search works on this app.** An earlier note here claimed Spotify's
2024-11-27 change blocked `/v1/search` for apps registered afterwards. It does
not — verified directly, `/v1/search` returns 200. That change removed
Recommendations, Audio Features/Analysis, Related Artists, Featured and
Category playlists, and 30-second preview URLs; those do return 403/404.
Development Mode apps only get a smaller `limit` cap on search.

What actually blocked search was cliamp itself: up to and including v1.63.2,
`spotify.friendlySearchError` refused client-side, before any HTTP request,
whenever `client_id` was not the built-in one. Its advice to delete
`client_id` would have traded the private quota for the rate-limited shared
pool and gained nothing.

v2.0.0 pages around the Development Mode limit instead (upstream #315, #337),
so **this setup needs cliamp ≥ v2.0.0**. Do not delete `client_id`.

## Local patch: tracks before albums in search

Upstream's `SearchTracks` (`external/spotify/provider.go`) appends album
placeholders **before** tracks, on the grounds that a query is usually an
artist or record name. There is no config key for the order, so `build/`
carries a patch that swaps the two loops, plus `rebuild.sh` to apply it:

```sh
sudo pacman -S --needed go     # cliamp's makedepends, not installed by default
~/.config/cliamp/build/rebuild.sh --install
```

The script clones the AUR package, injects the patch into `source=()` and a
generated `prepare()`, stamps `pkgrel` with `.tracksfirst` so `pacman -Qi
cliamp` shows the build is not stock, and builds.

⚠ **Every cliamp upgrade silently reverts this.** `yay -Syu` installs the
stock AUR package and album-first ordering comes back with no warning — the
same trap as the libfprint patch. Re-run `rebuild.sh` after any cliamp update.
`pacman -Qi cliamp | grep Version` ending in `.tracksfirst` means the patch is
in place.

## Theme

Not set here — `theme-set` owns it, writing `theme = "…"` into `config.toml`
via `gen_cliamp`, so cliamp follows a theme switch like everything else. Eight
of the ten palettes map to a cliamp theme by exact name; `gruvbox-material`
maps to `gruvbox`, and `monochrome` maps to `vantablack` — cliamp's own pure
black-and-white theme, and the only one with no colour in it. cliamp does not
watch the file, so a switch made while it is closed lands at next launch.

⚠ **This file has two owners, and cliamp is the stronger one.** While the player
is running it rewrites `config.toml` from its own in-memory state — so a write
from `theme-set` is not merely "applied at next launch", it is *reverted* the
next time that instance saves, with nothing reporting a failure. Seen live:
`theme-set` wrote `vantablack`, the running player put `matte-black` back.

`gen_cliamp` therefore does both. It writes the file (the only path that works
when nothing is running), and if a player is up — `cliamp.sock` exists and a
`cliamp` process is alive — it also sends `cliamp theme <name>` over that socket
and lets the instance persist the file itself. That run reports `(live)` instead
of `(applies next launch)`. Same shape as `gen_ghostty` synthesising a reload
keypress: tell the live process rather than fight it.

⚠ It also matches the key **with its padding** (`theme[[:space:]]*=`), not as the
literal `theme = `. The assignments here were once aligned in a column, so an
exact-spacing match found nothing and every switch skipped the step silently,
reporting only "no theme line in config.toml". The generator preserves whatever
spacing it finds — though cliamp's own rewrite flattens it.

## Untracked runtime state

| file | contents |
|---|---|
| `spotify_credentials.json` | **live OAuth refresh token** — never commit |
| `config.toml` | client_id, EQ, audio chain, and the `theme` line theme-set rewrites |
| `resume.json`, `history.toml`, `cliamp.log`, `cliamp.sock*` | runtime state |
