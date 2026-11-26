# LazyVim

Installs the [LazyVim](https://www.lazyvim.org/) starter and the full set of system tools
used by its core and optional plugins.

```jsonc
"features": {
  "ghcr.io/craigloewen-msft/neovim-container-feature/lazyvim:1": {}
}
```

The default installation includes:

- Neovim with LuaJIT, current enough for LazyVim (`0.11.2+`)
- The official `LazyVim/starter` configuration in the remote user's
  `$HOME/.config/nvim`
- Pre-downloaded base plugins
- Git, `curl`, Python 3, Node.js, GCC/G++, CMake, and make
- ripgrep, fd, fzf, lazygit, and the tree-sitter CLI

Use `:LazyExtras` inside Neovim to enable optional language, debugger, UI, editor, and AI
integrations. They are intentionally not all enabled by default: some extras replace each
other, and several AI providers require authentication.

| Option | Default | Description |
|---|---|---|
| `neovimVersion` | `latest` | Neovim release tag or version |
| `starterRef` | `main` | Branch or tag of the official starter |
| `installTools` | `true` | Install compilers and recommended command-line tools |
| `preloadPlugins` | `true` | Download base plugins during image build |
| `nodeVersion` | `22` | Node.js major version when Node.js is missing/old |
| `npmRegistry` | `https://packagefeedproxy.microsoft.io/npm/` | Registry for the tree-sitter CLI |

If `$HOME/.config/nvim` already exists, it is never replaced. In that case,
`preloadPlugins` still runs the existing configuration once; set it to `false` if that
configuration should not be initialized during the build.

The default npm registry is Microsoft's package feed proxy for compatibility with the
author's corporate environment. Set `npmRegistry` to `https://registry.npmjs.org/` or
another mirror when appropriate. A Nerd Font must be installed on the host terminal;
the dev container feature does not change the host terminal's font.

