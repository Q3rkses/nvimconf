template for getting started with [AstroNvim](https://github.com/AstroNvim/AstroNvim)

## ⚡ Requirements (copied from the official AstroNvim github)

- [Nerd Fonts](https://www.nerdfonts.com/font-downloads) (_Optional with manual intervention:_ See [Documentation on customizing icons](https://docs.astronvim.com/Recipes/icons)) <sup>[[1]](#1)</sup>
- [Neovim 0.10+ (_Not_ including nightly)](https://github.com/neovim/neovim/releases/tag/stable)
- [Tree-sitter CLI](https://github.com/tree-sitter/tree-sitter/blob/master/cli/README.md) (_Note:_ This is only necessary if you want to use `auto_install` feature with Treesitter)
- A clipboard tool is necessary for the integration with the system clipboard (see [`:help clipboard-tool`](https://neovim.io/doc/user/provider.html#clipboard-tool) for supported solutions)
- Terminal with true color support (for the default theme, otherwise it is dependent on the theme you are using) <sup>[[2]](#2)</sup>
- Optional Requirements:
  - [ripgrep](https://github.com/BurntSushi/ripgrep) - live grep picker search (`<leader>fw`)
  - [lazygit](https://github.com/jesseduffield/lazygit) - git ui toggle terminal (`<leader>tl` or `<leader>gg`)
  - [go DiskUsage()](https://github.com/dundee/gdu) - disk usage toggle terminal (`<leader>tu`)
  - [bottom](https://github.com/ClementTsang/bottom) - process viewer toggle terminal (`<leader>tt`)
  - [Python](https://www.python.org/) - python repl toggle terminal (`<leader>tp`)
  - [Node](https://nodejs.org/en/) - node repl toggle terminal (`<leader>tn`)

#### Dependencies

I recommend installing tree-sitter-cli through cargo and installing rust through rustup if you intend to use rust again later, this is simply done by

```shell
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
cargo install tree-sitter-cli
```

and then the other apt dependencies,

```shell
sudo apt install ripgrep fzf npm python3-pip python3.14-venv python3-full gdu imagemagick ghostscript fd-find wl-clipboard -y
```

#### To use astrovim need nvim >= 0.10

If you installed nvim through apt it is likely an old version, therefore we want to delete it first.

```shell
sudo apt remove neovim -y  # if installed via apt
```

```shell
curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo rm -rf /opt/nvim
sudo tar -C /opt -xzf nvim-linux-x86_64.tar.gz
sudo mv /opt/nvim-linux-x86_64 /opt/nvim
echo 'export PATH="$PATH:/opt/nvim/bin"' >> ~/.bashrc
source ~/.bashrc
nvim --version
```

#### A Nerd Font

Here i show how to install JetBrainsMono but you can pick any you like:

```bash
mkdir -p ~/.local/share/fonts && cd ~/.local/share/fonts
curl -fLO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
unzip -o JetBrainsMono.zip -d JetBrainsMono && rm JetBrainsMono.zip && fc-cache -f
```

#### My Mason Installs

```shell
:MasonInstall clangd clang-format basedpyright black ruff lua-language-server stylua shfmt jq yamlfmt rust-analyzer
```

#### Recommended terminal emulator (skip this step if you have your own emulator)

I recommend using kitty as the terminal emulator and have added a folder called nvim_kitty_config, which one can easily simlink to the correct position in .config/kitty.
https://sw.kovidgoyal.net/kitty/

First backup your own kitty files

```shell
mv ~/.config/kitty/kitty.conf ~/.config/kitty/kitty.conf.bak 2>/dev/null
mv ~/.config/kitty/theme.conf ~/.config/kitty/theme.conf.bak 2>/dev/null
```

```shell
ln -s ~/.config/nvim/kitty_nvim_conf/kitty.conf ~/.config/kitty/kitty.conf
ln -s ~/.config/nvim/kitty_nvim_conf/theme.conf ~/.config/kitty/theme.conf
```

#### Useful aliases

in ~/.bashrc or ~/.zshrc or ~/.bashaliases

```shell
code() { nvim "$@"; }
```

## For automatic code completion

```shell
# Bash completions
if ! shopt -oq posix; then
	if [ -f /usr/share/bash-completion/bash_completion ]; then
		. /usr/share/bash-completion/bash_completion
	elif [ -f /etc/bash_completion ]; then
		. /etc/bash_completion
	fi
fi
[ -f ~/.local/share/bash-completion/completions/rustup ]
```

# For fuzzy reverse-search using fzf

```shell
# fzf (Ctrl+R fuzzy history search)
[ -f /usr/share/doc/fzf/examples/key-bindings.bash ] && source /usr/share/doc/fzf/examples/key-bindings.bash
export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --glob "!.git/*"'
```

#### Set nvim as the default text editor

For git

```bash
git config --global core.editor "nvim"
```

For systemwide

```bash
sudo update-alternatives --install /usr/bin/editor editor $(which nvim) 100
sudo update-alternatives --config editor
```

#### Start Neovim

```shell
nvim
```

## 🎨 Themes

Two themes ship with the config, picked per machine with `:Theme` (tab-completes):

| Theme | Look |
|---|---|
| `neon` (default) | [ayu-dark](https://github.com/Shatur/neovim-ayu) darkened a few steps, as in the screenshots below |
| `cream` | [zenwritten](https://github.com/zenbones-theme/zenbones.nvim) on warm creams and layered greys with aluminium accents; orange keywords, purple literals, sage strings |

```vim
:Theme cream   " switch now, remembered for next time
:Theme         " show the active theme
```

| neon | cream |
|---|---|
| ![neon dashboard](images/themes/neon_dashboard.png) | ![cream dashboard](images/themes/cream_dashboard.png) |
| ![neon editor](images/themes/neon_editor.png) | ![cream editor](images/themes/cream_editor.png) |
| ![neon file picker](images/themes/neon_picker.png) | ![cream file picker](images/themes/cream_picker.png) |

The choice is stored in `~/.local/state/nvim/theme`, outside the repo, so switching never shows up as a git
change. `NVIM_THEME=cream nvim` overrides it for one session. Each theme is a module in `lua/themes/`
(`colorscheme`, highlight overrides and statusline colours); add a file there and its name to
`lua/themes/init.lua` to make another one.

## 🖼️ What this setup looks like

Everything below is this config as-is: [ayu-dark](https://github.com/Shatur/neovim-ayu) darkened a few
steps, an nvchad-style [heirline](https://github.com/rebelot/heirline.nvim) statusline, neo-tree on the
right, and snacks for the dashboard and pickers.

### Dashboard

`nvim` with no arguments — ASCII banner, `n`/`f`/`q` shortcuts, startup time, and a random quote.

![Dashboard](images/dashboard.png)

### Editing

Two Rust buffers side by side: winbar breadcrumbs (`impl Config` › `build`), a rust-analyzer hover, the
codelens line above the struct, relative numbers, and the statusline listing the attached LSP and
formatter.

![Editing a file](images/editor.png)

### Fuzzy finding

`<leader>ff` with a `lua` query — matches on the left, live preview of the highlighted file on the right,
filling 95% of the window.

![File picker](images/filepicker.png)

The same picker with the window border and the neo-tree column visible along the edge:

![File picker with border](images/filepicker_with_border.png)

### Markdown rendering

`render-markdown.nvim` on this very README — heading icons, bulleted lists, and full-style fenced code
blocks.

![Markdown rendering](images/markdown.png)

### Symbol outline and TODOs

Aerial on the right listing the symbols of a C++ file, with a `TODO` comment picked out by
todo-comments.

![Aerial outline and todo-comments](images/extras.jpg.png)
