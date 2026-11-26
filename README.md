# LazyVim Dev Container Feature

This repository provides a dev container feature that installs a complete
[LazyVim](https://www.lazyvim.org/) base environment for Linux development containers.

```jsonc
"features": {
  "ghcr.io/craigloewen-msft/neovim-container-feature/lazyvim:1": {}
}
```

The feature installs Neovim 0.11.2 or newer, the official LazyVim starter configuration,
and its recommended development tools: Git, a C/C++ toolchain, `curl`, ripgrep, fd, fzf,
lazygit, Node.js, Python 3, and the tree-sitter CLI. It also downloads LazyVim's base
plugins during the image build so the first launch is ready to use.

Existing Neovim configuration is preserved. LazyVim's optional, sometimes mutually
exclusive language, editor, UI, debugger, and AI extras can be enabled from Neovim with
`:LazyExtras`.

See [`src/lazyvim/README.md`](src/lazyvim/README.md) for options and behavior.

## Development

Run the feature tests from this directory:

```sh
npx --yes @devcontainers/cli@latest features test \
  --project-folder . \
  --features lazyvim \
  --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
  --remote-user vscode
```
