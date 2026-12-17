# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Portable dotfiles repository for Neovim, Bash (remote Linux servers via SSH/tmux), and Zsh (macOS local).

## Deployment

- `nvim/` is deployed to `~/.config/nvim/` via `sync-nvim.sh` — destructive rsync (`--delete`, prompts for confirmation); `lazy-lock.json` is excluded so each machine keeps its own lock
- `bash/.bashrc` / `bash/.bash_aliases` symlink to `~/`
- `zsh/.zshrc` symlinks to `~/`
- `lazy-lock.json` is not tracked (gitignored); plugin versions follow upstream on install/update

## Architecture

### Neovim

- **Entry**: `nvim/init.lua` → `require("config")` → `lua/config/init.lua`
- **Config load order**: bootstrap lazy.nvim → `globals.lua` → `keymaps.lua` → `options.lua` → `lazy.setup("plugins")`
- **Plugin manager**: lazy.nvim, auto-discovers all files in `lua/plugins/`
- **Completion stack**: blink.cmp (Rust-based, builds from source via cargo) + copilot.lua → blink-cmp-copilot adapter. Copilot's native inline UI is disabled; all suggestions flow through blink.cmp only (score_offset=1000)
- **Clipboard**: OSC 52 for copy and paste (works over SSH). The first paste into each register probes whether the terminal answers OSC 52 read queries (500ms); if not (e.g. herdr, or tmux without `set-clipboard on`), paste returns what this nvim last copied for the rest of the session.
- **Tree-sitter queries**: Custom aerial.scm for C/C++ in `nvim/after/queries/`

### Shell

- **Bash** (remote Linux): custom PS1 prompt with git branch, vi mode, fzf integration, ARM GCC toolchain paths
- **Zsh** (macOS): oh-my-zsh + powerlevel10k, zsh-syntax-highlighting, vi mode, fzf with fd
- Both shells share: `rm -iv`, `cp -iv`, `mv -iv`, `vi=nvim`, `grx='rg -n'`, fzf with gruvbox-like colors

## Coding Conventions

### Lua (Neovim config)
- **Indentation**: Tabs, not spaces (`tabstop=4`, `shiftwidth=4`)
- **Strings**: Double quotes
- **Trailing commas**: Always include in tables and parameter lists
- **Plugin files**: One plugin per file in `lua/plugins/`, each returns a single lazy.nvim spec table

### Shell
- Bash aliases in `.bash_aliases`, shell config in `.bashrc`
- Zsh aliases inline in `.zshrc`

## Key Design Decisions

- **Remote-first**: All config must work over SSH. No GUI assumptions.
- **Probe, don't guess**: Clipboard read support is detected at runtime, not from multiplexer env vars.
- **No expandtab by default**: Uses real tabs. F6 toggles, F7/F8 switch tab size (4/8).
- **Tab-based workflow**: F2/F3 navigate tabs, F9 creates new tab.
- **Black-hole register**: `x`, `c`, `s` use `"_` to prevent clipboard pollution.
- **Leader**: Space
