#!/bin/bash
# Run by `devcontainer features test`.
set -e
source dev-container-features-test-lib

check "neovim is installed" nvim --version
check "neovim satisfies LazyVim" nvim --headless \
  '+lua local v = vim.version(); if v.minor < 11 or (v.minor == 11 and v.patch < 2) then vim.cmd("cquit 1") end' +qa
check "LazyVim configuration is installed" test -f "$HOME/.config/nvim/init.lua"
check "LazyVim is owned by the remote user" test -O "$HOME/.config/nvim"
check "LazyVim core plugins are preloaded" test -d "$HOME/.local/share/nvim/lazy/LazyVim"
check "lazy.nvim is preloaded" test -d "$HOME/.local/share/nvim/lazy/lazy.nvim"
check "LazyVim starts headlessly" nvim --headless \
  "+lua local plugins = require('lazy.core.config').plugins; if not plugins.LazyVim then vim.cmd('cquit 1') end" +qa
check "C compiler is installed" cc --version
check "C++ compiler is installed" c++ --version
check "cmake is installed" cmake --version
check "git is installed" git --version
check "ripgrep is installed" rg --version
check "fd is installed" fd --version
check "fzf is installed" fzf --version
check "lazygit is installed" lazygit --version
check "node is installed" node --version
check "python is installed" python3 --version
check "tree-sitter CLI is installed" tree-sitter --version

reportResults

