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

## Theme

Not set here — `theme-set` owns it, writing `theme = "…"` into `config.toml`
via `gen_cliamp`, so cliamp follows a theme switch like everything else. Eight
of the nine palettes map to a cliamp theme by exact name; `gruvbox-material`
maps to `gruvbox`. cliamp does not watch the file, so it applies at next
launch.

## Untracked runtime state

| file | contents |
|---|---|
| `spotify_credentials.json` | **live OAuth refresh token** — never commit |
| `config.toml` | client_id, EQ, audio chain, and the `theme` line theme-set rewrites |
| `resume.json`, `history.toml`, `cliamp.log`, `cliamp.sock*` | runtime state |
