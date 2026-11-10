# 08 — The shell: zsh and Starship

Your default shell is **zsh**, with a **Starship** prompt. `bash` is installed and
configured but effectively unused.

**Files:**

| File | Role |
|---|---|
| `~/.zshrc` | The whole zsh setup — 190 lines |
| `~/.config/starship.toml` | The prompt. ⚠ Partly generated |
| `~/.bashrc` | bash, kept for the rare bash session |
| `~/.zsh/fzf-tab/` | A cloned plugin |

---

## No plugin manager

There is no oh-my-zsh, no zinit, no antidote. Plugins are three `source` lines
with absolute paths, and that's the entire mechanism.

| Plugin | Where from | Does |
|---|---|---|
| `fzf-tab` | cloned to `~/.zsh/fzf-tab/` | Replaces Tab-completion with a fuzzy-searchable menu with previews |
| `zsh-autosuggestions` | pacman | Greys out a suggestion from history as you type; `→` accepts it |
| `zsh-syntax-highlighting` | pacman | Colours commands as you type — green if valid, red if not |

This is a deliberate trade: startup is fast and there's no framework to debug,
but you update plugins yourself (`git pull` in `~/.zsh/fzf-tab`, `pacman` for the
other two).

There used to be a `~/.zshrc.pre-oh-my-zsh` backup beside it, made by the
oh-my-zsh installer before an install that was later reverted. It has been
deleted.

---

## Load order

`.zshrc` runs top to bottom. The order is load-bearing in two places:

| Lines | What |
|---|---|
| 4 | **Starship prompt** — first, explicitly "for performance" |
| 9–15 | History settings |
| 20–28 | `compinit` (completion engine) |
| 31–32 | Arrow-key history search |
| 37–49 | Aliases |
| 58 | **Theme colours** — sources `theme/generated/shell.sh` |
| 68–79 | fzf-tab + its zstyles |
| 81 | zsh-autosuggestions |
| 86–91 | Environment variables |
| 95–130 | fzf setup, `fd` integration, preview functions |
| 135–142 | zoxide, thefuck |
| 145–152 | The `y()` yazi wrapper |
| 157–181 | NVM lazy-load shims |
| 194 | **zsh-syntax-highlighting — must be last** |

Two positions matter. **zsh-syntax-highlighting must be last** — it wraps the
line editor, so anything sourced after it isn't highlighted. And the **theme
colours must come before fzf-tab**, which passes `$FZF_DEFAULT_OPTS` straight
through to fzf; that source line used to sit *after* the fzf-tab block, so the
variable was still empty and fzf-tab silently got no colours at all.
→ [15-gotchas](15-gotchas-and-known-issues.md#fzf-tab-got-no-colours-at-all)

---

## Aliases

| Alias | Runs | Notes |
|---|---|---|
| `ls` | `eza --icons=always` | `eza` is a modern `ls` with icons and colours |
| `la` | `eza -a --icons=always` | Including hidden files |
| `ll` | `eza -l --icons=always` | Long format |
| `lsd` | `eza -d --icons=always` | ⚠ Shadows the real `lsd` binary |
| `tree` | `eza --tree --icons=always` | |
| `cd` | `z` | **zoxide** — see below |
| `..` | `cd ..` | Which expands to `z ..` |
| `clear` | `clear -x` | Keeps scrollback instead of wiping it |
| `nano` | `vim` | Typing `nano` gets you vim |
| `python` | `python3` | |
| `reload-zsh` | `source ~/.zshrc` | |
| `edit-zsh` | `nvim ~/.zshrc` | |
| `wlin` | `python ~/Projects/login.py` | A captive-portal login script |
| `fuck` | thefuck | Retype the last command corrected |
| `fk` | thefuck | Shorter alias for the same |

### `cd` is zoxide

`alias cd="z"` replaces `cd` with **zoxide**, which remembers where you've been
and ranks directories by frequency:

```sh
cd ~/Projects/dev/some/deep/folder   # visit it once, normally
cd deep                              # later, from anywhere — jumps straight there
cd folder                            # any distinctive fragment works
```

Plain `cd` behaviour still works for real paths. To bypass zoxide entirely, use
`builtin cd`.

---

## Functions

### `y` — yazi with directory following

```sh
y          # opens the yazi file manager
```

The wrapper's whole purpose: when you quit yazi, **your shell moves to whatever
directory you were browsing**. Yazi writes its final path to a temp file
(`--cwd-file`), the function reads it and `builtin cd`s there.

### NVM lazy loading

```sh
nvm() {
    unset -f nvm node npm npx
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
    nvm "$@"
}
```

Four identical shims for `nvm`, `node`, `npm` and `npx`. NVM's real init script
takes roughly 200 ms — noticeable on every single shell. So instead each command
is a stub that, on first use, deletes all four stubs, loads NVM properly, and
re-runs what you asked for.

You pay the 200 ms once per shell, only if you actually use Node.

### fzf preview helpers

`_fzf_compgen_path`, `_fzf_compgen_dir` and `_fzf_comprun` teach fzf to use `fd`
(faster than `find`, respects `.gitignore`) and to preview differently per
command: directories get an `eza` tree, files get `bat`, `ssh` gets `dig`.

---

## Interactive keys

| Key | Does |
|---|---|
| `Tab` | fzf-tab: fuzzy completion menu with a live preview |
| `↑` / `↓` | History search **filtered by what you've typed** |
| `→` | Accept the greyed-out autosuggestion |
| `Ctrl + R` | Fuzzy-search all history |
| `Ctrl + T` | Fuzzy-find a file, insert its path |
| `Alt + C` | Fuzzy-find a directory and `cd` into it |

The `↑` binding is `history-search-backward`, not plain "previous command". Type
`git` then press `↑` and you cycle only through commands starting with `git`.

---

## Environment variables

| Variable | Value | Purpose |
|---|---|---|
| `EDITOR` | `nvim` | Default editor for git, crontab, etc. |
| `PATH` | prepends `~/.rbenv/shims`, `~/.local/bin` | `~/.local/bin` is what puts `theme-set` on your path |
| `QT_QPA_PLATFORMTHEME` | `qt5ct` | Qt apps read their theme from qt5ct |
| `MANPAGER` | `sh -c 'col -bx \| bat -l man -p'` | Syntax-highlighted man pages |
| `BAT_THEME` | follows the theme | from `theme/generated/shell.sh` |
| `FZF_DEFAULT_COMMAND` | `fd --hidden --strip-cwd-prefix --exclude .git` | fzf uses fd |
| `NVM_DIR` | `$HOME/.nvm` | |

### The CLI follows the theme too

`BAT_THEME` and `FZF_DEFAULT_OPTS` are **not** set in `.zshrc` any more. They come
from a generated file, sourced in section 3.5:

```zsh
[[ -f ~/.config/theme/generated/shell.sh ]] && source ~/.config/theme/generated/shell.sh
```

⚠ `theme/generated/shell.sh` is fully generated — edit
`theme/palettes/<slug>.sh` instead. Then `theme-set <slug>` and open a new shell.

`shell.sh` is only the part that has to be an environment variable. Four more
tools are themed by generated **files**, so they need no shell involvement at
all:

| Tool | File | Note |
|---|---|---|
| `bat` | `~/.config/bat/themes/desk.tmTheme` | only when the palette says `BAT="__generate__"` |
| `eza` | `~/.config/eza/theme.yml` | the five `ls` aliases in section 4 |
| `git` | `~/.config/git/theme.gitconfig` | pulled in by an `[include]` in `~/.gitconfig` |
| `yazi` | `~/.config/yazi/flavors/desk.yazi/` | `flavor.toml` + `tmtheme.xml` |

#### ⚠ `BAT=` stopped being a guess

A palette's `BAT=` used to name the nearest stock bat theme, and only three of
the nine then were honest: catppuccin, dracula and nord name their real upstream
themes. The other six were approximations — tokyo-night on `TwoDark`, kanagawa
on `Catppuccin Frappe`, everforest and osaka-jade both on `zenburn`.

Those six now say `BAT="__generate__"` — as does monochrome, which has no stock
bat theme to name either — the same sentinel `BTOP=` has always used, and
`gen_tmtheme` builds a TextMate theme from the palette instead. bat
identifies a theme by the `name` key *inside* the file, so `BAT_THEME=desk` is
what `shell.sh` exports.

The same generated file is written a second time as yazi's `tmtheme.xml`, which
is what its preview pane highlights with — one theme, two consumers. That copy
is written **unconditionally**, even when a palette names a stock bat theme;
skipping it left yazi previewing in the previous theme's colours.

`bat cache --build` takes seconds, so it only runs when the colours actually
moved. Re-running `theme-set` for a new wallpaper does not rebuild it.

#### ⚠ Two ways to silently defeat this

- **`LS_COLORS` or `EZA_COLORS`** take precedence over `eza/theme.yml` and turn
  it off completely. Neither is set anywhere here; `desk-doctor` checks it stays
  that way.
- **git config treats `#` as a comment.** Every colour in `theme.gitconfig` is
  quoted (`new = "#549e6a"`) for that reason. Unquoted, git parses the value as
  empty, loads the file without complaint, and colours nothing.

> These used to be hardcoded here — `BAT_THEME` pinned to Catppuccin Mocha and a
> fixed navy fzf palette — so both stayed put through every theme switch.
> → [15-gotchas](15-gotchas-and-known-issues.md#bat-fzf-and-zathura-ignored-the-theme)

---

## Alternate prompt configs

`~/.config/starship.toml` is live. Three others sit beside it, unused and safe to
edit or delete:

| File | What it is |
|---|---|
| `starship-gaurab.toml` | A Powerlevel10k-style replica attempt |
| `starship-red.toml` | Boxed two-line variant with `╭─`/`╰─` corners |
| `starship1.toml` | A minimal experiment |

---

## The prompt

`~/.config/starship.toml`, 187 lines. A single-line powerline with a line break
before the cursor, so it reads as two lines:

```
 󰣇  gaurab   ~/Projects/dev   main [!2]   v22.11.0   14:32
❯
```

Segments, left to right:

| Segment | Shows |
|---|---|
| OS icon | A nerd-font glyph per distro (`󰣇` for Arch) |
| Username | Always shown |
| Directory | Truncated to 3 levels with `…/`; Documents/Downloads/Music/Pictures get icons |
| Git branch + status | Branch name, then ahead/behind and dirty markers |
| Languages | `c rust golang nodejs php java kotlin haskell python` — whichever the project uses |
| Docker context | If in one |
| Time | `%R` (24-hour) |
| Character | `❯`, red on a failed command. Has vim-mode variants too |

`palette = 'theme'` means every colour is a *name*, resolved from a
`[palettes.theme]` block at the bottom of the file.

### ⚠ The bottom of starship.toml is generated

```toml
# >>> theme-set palette >>>
# Regenerated by theme-set (gruvbox-material) -- do not edit by hand.
[palettes.theme]
…
# <<< theme-set palette <<<
```

Everything from that opening fence (**around line 154**) to the end of the file is
replaced on every theme switch. Everything above it — the whole prompt layout,
every module, every icon — is preserved byte-for-byte.

So: **edit above line 154 freely; never edit at or below it.**

One consequence: if you add a new named colour to a `format` string up top, you
must also add it to the `gen_starship()` heredoc in `theme/bin/theme-set` — not
to `starship.toml`, where it would be wiped.

Check the boundary before editing:

```sh
grep -n 'theme-set palette' ~/.config/starship.toml
```

---

## bash

`~/.bashrc` (148 lines) is maintained but barely used — `.bash_history` was last
touched in May. You'd only land in bash by running `bash` explicitly or by a
script with a `#!/bin/bash` shebang.

It has its own hand-written ~85-line `update_prompt()` function that builds a
PS1 with a git status icon, language icons and a coloured `❯`. It predates
Starship and duplicates its job.

It had three defects, now fixed: `EDITOR` was `nano` (contradicting zsh's
`nvim`), `PATH` was prefixed with an MSYS2 Windows path, and `vimrc` aliased to
a Windows directory. It also appended `~/.spicetify` twice.

Its `ls` aliases still use `lsd` rather than `eza`, so the two shells format
listings differently. Not a problem in practice, but don't be surprised.

---

## Making changes

```sh
edit-zsh        # alias for: nvim ~/.zshrc
reload-zsh      # alias for: source ~/.zshrc
```

⚠ Some changes don't survive a `source` — removing an alias, or anything the
plugins wrap. Open a new terminal if a change doesn't seem to take.

### Adding an alias

Put it in the aliases block (lines 37–49) to keep things tidy:

```sh
alias gs="git status"
alias dc="docker compose"
```

### Adding to PATH

```sh
export PATH="$HOME/my/bin:$PATH"
```

Add it near line 77 with the others.

> `.spicetify` used to be added to `PATH` three times here and twice in
> `.bashrc`. Both are down to once.

### Measuring startup time

```sh
time zsh -i -c exit
```

If it's slow, the usual suspects are `compinit` and `eval "$(…)"` calls.

> The daily-cache guard around `compinit` used to test `${ZDOTDIR}`, which is
> unset — so it globbed `/.zcompdump`, which never exists, and the slow full
> `compinit` ran on every shell. It now uses `${ZDOTDIR:-$HOME}`.

### fzf-git bindings

`Ctrl-G` prefixes twenty fuzzy git pickers, from `~/fzf-git.sh/fzf-git.sh`:

| Keys | Picks |
|---|---|
| `Ctrl-G Ctrl-F` | files |
| `Ctrl-G Ctrl-B` | branches |
| `Ctrl-G Ctrl-T` | tags |
| `Ctrl-G Ctrl-H` | commit hashes |
| `Ctrl-G Ctrl-R` | remotes |
| `Ctrl-G Ctrl-S` | stashes |

⚠ **This lives outside the dotfiles repo**, at `~/fzf-git.sh`. `.zshrc` sources
it only if present, so on a new machine the bindings silently don't exist until
you clone it:

```sh
git clone --depth 1 https://github.com/junegunn/fzf-git.sh.git ~/fzf-git.sh
```

---

**Next:** [09-terminals.md](09-terminals.md).
