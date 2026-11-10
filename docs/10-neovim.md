# 10 — Neovim

The editor. `EDITOR=nvim`, so it's also what git, `crontab -e` and friends open.

**Neovim is an ordinary stow package**, as of 22 August 2026. It lives at
`nvim/.config/nvim/` in this repo, is symlinked into `~/.config/nvim` like every
other config, and `install.sh` lays it down with the rest. Commit changes to it
from `~/dotfiles`, the same as anything else.

It used to be a separate repository, and the change was not a plain copy:

> **Nine of its ten commits had never been pushed anywhere.** Copying the files
> and deleting the nested `.git` would have kept the config and destroyed the
> only copy of that history, so it was imported with `git subtree add` instead —
> all ten commits are now reachable in this repo's history.

That also retires the old gotcha about its `origin` pointing at the same URL as
the parent repo: there is only one repository now, so there is nothing to
confuse. `lazy-lock.json` is tracked deliberately — it pins all 57 plugins to
exact commits, which is the entire point of having it on a second machine.

---

## Structure

```
~/.config/nvim/
├── init.lua                    entry point — 3 lines
├── lazy-lock.json              50 plugins, pinned to exact commits
├── snippets/                   custom snippets
└── lua/gaurab/
    ├── core/
    │   ├── init.lua            requires the three below
    │   ├── compat.lua          Neovim 0.11+ API shims
    │   ├── options.lua         editor settings
    │   └── keymaps.lua         keybindings
    ├── lazy.lua                plugin manager bootstrap
    ├── lsp.lua                 LSP keymaps + diagnostics
    └── plugins/
        ├── core/               plenary, autopairs, sessions
        ├── ui/                 colorschemes, statusline, file tree, dashboard
        ├── editor/             surround, flash, comments, formatting, linting
        ├── lsp/                mason, blink-cmp, lazydev
        ├── tools/              telescope, trouble, gitsigns, todo
        └── lang/               treesitter, markdown, Jupyter
```

Load order:

```lua
-- init.lua
require("gaurab.core")    -- compat → options → keymaps
require("gaurab.lazy")    -- plugin manager, imports the 6 folders in order
require("gaurab.lsp")     -- LspAttach autocmd + diagnostic config
```

`lazy.lua` bootstraps [lazy.nvim](https://github.com/folke/lazy.nvim), cloning it
on first run if missing, then imports the six plugin folders in order: `core`,
`ui`, `editor`, `lsp`, `tools`, `lang`.

**To add a plugin:** drop a new `.lua` file returning a spec into the appropriate
folder. No registration needed — the folder is imported wholesale.

```lua
-- lua/gaurab/plugins/tools/myplugin.lua
return {
    "author/myplugin",
    config = function()
        require("myplugin").setup({})
    end,
}
```

---

## Managing plugins

```
:Lazy          the plugin manager UI
:Lazy sync     install missing, update existing, clean removed
:Lazy update   update only
:Lazy profile  what's slowing startup
:Mason         install/remove language servers and formatters
:checkhealth   diagnose problems
```

`lazy-lock.json` pins every plugin to an exact commit, so the setup is
reproducible. It's committed — after `:Lazy update`, commit the changed lockfile.

`checker = { enabled = true, notify = false }` means lazy checks for updates in
the background but doesn't nag you about them.

---

## Options

`lua/gaurab/core/options.lua`:

| Option | Value | Effect |
|---|---|---|
| `relativenumber` + `number` | on | Current line's absolute number, others relative — makes `5j`, `12k` easy |
| `tabstop` / `shiftwidth` | 2 | Two-space indentation |
| `expandtab` | on | Spaces, not tabs |
| `wrap` | on | Long lines wrap (toggle with `<leader>xx`) |
| `ignorecase` + `smartcase` | on | Searches ignore case unless you type a capital |
| `cursorline` | on | Highlights the current line |
| `termguicolors` | on | 24-bit colour |
| `signcolumn` | `yes` | Always reserved, so text doesn't jump when a diagnostic appears |
| `splitright` / `splitbelow` | on | New splits open right and below |
| `swapfile` | off | No `.swp` files |
| `clipboard` | `unnamedplus` | Yank and paste use the system clipboard |
| `conceallevel` | 2 | Markdown renders `**bold**` without the asterisks |

> `vim.g.python3_host_prog` used to point at `C:/Users/gaura/anaconda3/python.exe`
> — a Windows path on an Arch machine — which broke Neovim's Python remote plugin
> host and with it molten-nvim. It is now `/usr/bin/python3`. The duplicate
> `clipboard` assignment beside it has also been removed.

### `compat.lua`

A shim layer for Neovim 0.11+, which removed some old APIs. It reimplements
`vim.tbl_flatten` and wraps `vim.validate` to accept the old table-spec form, so
plugins that haven't caught up still work.

---

## Keymaps

**Leader is `<Space>`.** `<leader>ff` means: press space, then f, then f.

### Core — `lua/gaurab/core/keymaps.lua`

| Key | Mode | Does |
|---|---|---|
| `jk` | insert | Escape to normal mode |
| `<leader>nh` | n | Clear search highlights |
| `x` | n | Delete a character **without** clobbering the clipboard |
| `<leader>+` / `<leader>-` | n | Increment / decrement the number under the cursor |
| `<C-d>` / `<C-u>` | n | Half-page down/up, **re-centred** |
| `<A-j>` / `<A-k>` | n, v, i | Move the line or selection down / up |
| `<leader>xx` | n | Toggle word wrap |
| `<leader>os` | n | Save |
| `<leader>v` | n | Visual block mode |
| `<leader>th` | n | Theme picker (Telescope) |
| `<leader>uh` | n | Toggle LSP inlay hints |

Splits and tabs:

| Key | Does |
|---|---|
| `<leader>sv` / `<leader>sh` | Split vertical / horizontal |
| `<leader>se` | Equalise split sizes |
| `<leader>sx` | Close split |
| `<leader>to` / `<leader>tx` | New tab / close tab |
| `<leader>tn` / `<leader>tp` | Next / previous tab |
| `<leader>tf` | Current buffer in a new tab |

### LSP — active in any file with a language server

| Key | Does |
|---|---|
| `gd` | Go to definition |
| `gD` | Go to declaration |
| `gR` | Find references (Telescope) |
| `gi` | Go to implementations |
| `gt` | Go to type definition |
| `K` | Hover documentation |
| `<leader>ca` | Code action |
| `<leader>rn` | Rename symbol everywhere |
| `<leader>d` | Show the diagnostic on this line |
| `<leader>D` | All diagnostics in this buffer |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>rs` | Restart the language server |

### Files and search

| Key | Does |
|---|---|
| `<leader>ff` | Find files |
| `<leader>fr` | Recent files |
| `<leader>fs` | Live grep — search **inside** files |
| `<leader>fc` | Grep the word under the cursor |
| `<leader>ft` | Find TODO comments |
| `<leader>ee` | Toggle the file tree |
| `<leader>ef` | File tree, focused on the current file |
| `<leader>ec` / `<leader>er` | Collapse / refresh the tree |

The file tree opens on the **right**, not the left.

### Git

| Key | Does |
|---|---|
| `]h` / `[h` | Next / previous changed hunk |
| `<leader>hs` / `<leader>hr` | Stage / reset hunk |
| `<leader>hS` / `<leader>hR` | Stage / reset whole buffer |
| `<leader>hu` | Undo stage |
| `<leader>hp` | Preview hunk |
| `<leader>hb` | Blame this line |
| `<leader>hd` | Diff this file |
| `<leader>tb` | Toggle inline blame |

### Editing

| Key | Does |
|---|---|
| `gcc` | Comment/uncomment the line |
| `gc` (visual) | Comment the selection |
| `ys{motion}{char}` | Surround with a character |
| `cs{old}{new}` | Change surrounding |
| `ds{char}` | Delete surrounding |
| `s{motion}` | Substitute with register contents |
| `<C-n>` | Multi-cursor: select next occurrence |
| `zk` | Flash jump — type two characters to leap anywhere on screen |
| `<leader>mp` | Format file or selection |
| `<leader>l` | Run the linter |
| `<leader>sm` | Maximize/restore the current split |

### Diagnostics list

| Key | Does |
|---|---|
| `<leader>xw` | Workspace diagnostics (Trouble) |
| `<leader>xd` | Document diagnostics |
| `<leader>xq` | Quickfix list |
| `<leader>xl` | Location list |
| `<leader>xt` | TODOs |

**Forgotten a key?** Press `<Space>` and wait — **which-key** pops up showing
every continuation.

⚠ **`<leader>t` is busy.** It's used for tabs (`to tx tn tp tf`), gitsigns
(`tb td`), treesitter (`ti tI`) and theme (`th`). The treesitter node inspector
used to be `<leader>tp`, colliding with "previous tab"; it is now `<leader>tI`.

---

## Language support

### Servers (via Mason)

| Server | Language |
|---|---|
| `basedpyright` | Python — `typeCheckingMode = "standard"`, workspace diagnostics |
| `ruff` | Python linting and formatting |
| `lua_ls` | Lua — knows `vim` as a global |
| `ts_ls` | TypeScript / JavaScript — inlay hints for parameters and types |
| `html`, `cssls`, `tailwindcss`, `emmet_ls` | Web |
| `eslint` | JS/TS linting |

Mason installs them automatically (`automatic_installation = true`). Manage them
with `:Mason`.

The Mason config file's header notes that the explicit `handlers` function was
"the missing piece that was causing LSP to be unreliable" — worth knowing if you
add a server and it doesn't attach.

### Completion — blink.cmp

**Not** nvim-cmp. Sources: LSP, path, snippets, buffer, and lazydev (for editing
Neovim config itself).

| Key | Does |
|---|---|
| `<C-j>` / `<C-k>` | Next / previous suggestion |
| `<Tab>` | Accept |
| `<C-b>` / `<C-f>` | Scroll the docs popup |
| `<C-p>` | Toggle docs |
| `<C-e>` | Dismiss |

Snippets use Neovim's native engine plus `friendly-snippets`. Custom snippets go
in `~/.config/nvim/snippets/`.

> ⚠ `snippets/package.json` references `./js-ts.json` and `./lua.json`, which
> don't exist — only `c.json` is present. Harmless, but those two snippet sets
> silently don't load.

### Formatting and linting

**Format-on-save is ON.** Every write runs conform.nvim.

| Formatter | Files |
|---|---|
| `prettier` | js, ts, jsx, tsx, svelte, css, html, json, yaml, markdown, graphql |
| `stylua` | lua |
| `ruff_format` | python |

| Linter | Files |
|---|---|
| `ruff` | python |
| `eslint_d` | js, ts, jsx, tsx, svelte |

Linting runs on `BufEnter`, `BufWritePost` and `InsertLeave`.

To disable format-on-save, edit `plugins/editor/formatting.lua` and remove the
`format_on_save` block.

---

## Colorschemes

**Eleven are installed**, all with transparency enabled: tokyonight, vesper,
catppuccin, gruvbox-material, rose-pine, everforest, nord, kanagawa, dracula,
bamboo, monochrome.

Ten of them match the ten desktop themes. Vesper is a bonus. Monochrome ships no
transparency option of its own, so its spec clears the background groups on
`ColorScheme` instead.

### ⚠ The colorscheme follows the desktop theme

```
theme-set gruvbox-material
      │
      ▼
~/.local/share/nvim/last_theme.txt   ← just the name, e.g. "gruvbox-material"
      │
      ▼
a local pseudo-plugin, "Custom/ThemePersistence", reads it at startup
```

The spec lives in `plugins/ui/colorscheme.lua`. It reads the file, applies the
scheme, falls back to tokyonight if that fails, and registers a `ColorScheme`
autocmd that **writes your choice back** — so `<leader>th` also persists.

Two consequences:

- Switching desktop themes changes Neovim's colours **on next launch** (Neovim
  can't be signalled to reload).
- Picking a theme with `<leader>th` sticks — until the next `theme-set` run
  overwrites it.

This is also why every colorscheme is `lazy = false`: the persistence plugin may
ask for any of them at startup, so they all have to be loaded.

---

## Plugin inventory

### core/

| Plugin | Does |
|---|---|
| `plenary.nvim` | Lua utility library (a dependency of many others) |
| `vim-tmux-navigator` | `<C-hjkl>` moves between vim splits *and* tmux panes |
| `nvim-web-devicons` | Filetype icons |
| `nvim-autopairs` | Auto-closes brackets and quotes, treesitter-aware so it skips strings |
| `auto-session` | Save/restore sessions. `<leader>ws` save, `<leader>wr` restore |

### ui/

| Plugin | Does |
|---|---|
| `alpha-nvim` | Start screen with shortcuts |
| 9× colorschemes | Themes |
| `Custom/ThemePersistence` | Local pseudo-plugin — remembers the colorscheme |
| `lualine.nvim` | Statusline. `theme = "auto"`, follows the colorscheme |
| `nvim-tree.lua` | File explorer, width 30, **right side** |
| `nvim-colorizer.lua` | Shows colour swatches next to hex codes |
| `tiny-inline-diagnostic.nvim` | Pretty inline diagnostics — LSP virtual text is off in favour of this |
| `indent-blankline.nvim` | Indent guides |
| `smear-cursor.nvim` | Animated cursor trail — **disabled** |

### editor/

| Plugin | Does |
|---|---|
| `Comment.nvim` + `ts-context-commentstring` | Commenting, correct in mixed files like JSX |
| `todo-comments.nvim` | Highlights TODO/FIX/HACK/NOTE, searchable |
| `flash.nvim` | Two-character jumps. `s`/`S` deliberately left free |
| `conform.nvim` | Formatting |
| `nvim-lint` | Linting |
| `vim-maximizer` | Zoom a split |
| `substitute.nvim` | `s` as a replace-with-register operator |
| `nvim-surround` | Add/change/delete surrounding pairs |
| `vim-visual-multi` | Multiple cursors |
| `which-key.nvim` | The keybinding popup. Helix preset, 500 ms delay |

### tools/

| Plugin | Does |
|---|---|
| `telescope.nvim` | Fuzzy finder for everything |
| `gitsigns.nvim` | Git gutter, blame, hunk staging |
| `trouble.nvim` | A proper diagnostics list |

### lang/

| Plugin | Does |
|---|---|
| `nvim-treesitter` | Syntax parsing for ~20 languages |
| `treesitter-textobjects` | `af`/`if` function, `ac`/`ic` class, `aa`/`ia` argument; `]f`/`[f` to jump between functions |
| `otter.nvim` | LSP inside markdown code blocks |
| `jupytext.nvim` | Opens `.ipynb` notebooks as markdown |
| `molten-nvim` | Run Jupyter cells in-buffer. `<leader>mi` init, `<leader>me` evaluate |
| `markdown-preview.nvim` | Preview markdown in the browser |
| `render-markdown.nvim` | Disabled — the file returns `{}` and keeps the config commented below it |

---

## Recently fixed

These were real defects; details in
[15-gotchas](15-gotchas-and-known-issues.md#fixed).

**Two treesitter specs were being merged.** `lang/treesitter.lua` said
`enable = false`, but lazy.nvim's key is **`enabled`** — so it was never
disabled, and `lang/treesitter-new.lua` declared the same plugin against a
different API. Lazy merged both and one `config` function silently won.
Consolidated into a single `lang/treesitter.lua` on the current API, with the
folding and indent setup from the never-required `treesitter-autocmd.lua` folded
in as a `FileType` autocmd, and the large-file highlight guard preserved.

**`todo-comments` was configured twice** — a bare `setup()` in
`tools/todo-comments.lua` could clobber the detailed config in
`editor/comments.lua`. The bare one is deleted; `]t` / `[t` survive.

**Molten couldn't work at all.** `python3_host_prog` pointed at a Windows
Anaconda path, breaking the Python remote plugin host, and
`molten_image_provider` was `wezterm` with WezTerm not installed. Now
`/usr/bin/python3` and `image.nvim`, which drives the Kitty graphics protocol
that Ghostty speaks.

**Snippets referenced missing files** — `snippets/package.json` pointed at
`js-ts.json` and `lua.json`, neither of which exists. The dead entries are gone.

**Every startup printed a spec error.** `lang/markdown-render.lua` was commented
out in its entirety, so it returned `nil` — and lazy.nvim requires every file
under a `plugins/` folder to return a table:

```
Invalid spec module: `gaurab.plugins.lang.markdown-render`
Expected a `table` of specs, but a `nil` was returned instead
```

It now returns `{}` with the commented config kept below, which is the supported
way to say "nothing here". Uncomment the block and drop the `return {}` to
re-enable it.

**`<leader>tp` collided** with "previous tab"; the treesitter node inspector is
now `<leader>tI`.

---

**Next:** [11-apps-and-cli.md](11-apps-and-cli.md).
