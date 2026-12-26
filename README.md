# naktam-neve

A Naktam port of the enabled editor configuration in [redyf/Neve at 95a8f87](https://github.com/redyf/Neve/tree/95a8f874a837f424638731fc5375fff9e4bfc2da). Original configuration and dashboard by Mateus Alves, MIT (see LICENCE). This is not a Nixvim module or a wrapper around the upstream flake. Nixpkgs supplies artifacts, Naktam constructs the editor and tool closures, and Neovim runs the generated Lua.

## Run

On x86-64 Linux with Nix flakes enabled, keep this directory alongside the matching `../naktam-neovim` library and `../nvim-naktam` checkout. From here:

```sh
export PATH="$(nix build --no-link --print-out-paths github:naktam-community/naktam-lang/62a72c7f1abedeb55e041e258e0ce55e32d80029)/bin:$PATH"
./provision-naktam.sh
naktam sync
naktam check .
naktam build .
./result/bin/nvim
```

The launcher sets `NVIM_APPNAME=naktam-neve`, not `nvim`. Use a Nerd Font for icons. Run `naktam build . --output full` for the profile closest to upstream, or `naktam build . --output init` to inspect `result/init.lua`. Each build replaces `result`. `naktam graph .` shows the three outputs and their edges. Use `naktam lock .` when adding artifact imports, not on every build.

Both launchers share a single init and prepend packaged tools to PATH. The default includes the Naktam CLI and native language server, Git, LazyGit, rg, fd, Node, Python, debugpy, StyLua, nixfmt, prettierd, LuaLS and nixd. The full profile additionally packages clangd, TypeScript, ESLint, Pyright, Ruff, Rust Analyzer, Rust tooling, JDT LS and the extra formatters/linters. Servers and linters activate only when their executables are available, including on the inherited PATH.

## Editing Naktam

Open `./result/bin/nvim src/Main.nk` or start a new `proof.nk`. Both profiles load `nvim-naktam` automatically for `.nk` files. Try `:NaktamSnippet proof` in an empty buffer, then `K` over `?` for the goal and `<leader>ca` for the `Refl` fix. Use `gd` to jump to definitions, including read-only `naktam-std://` sources. `:checkhealth naktam` reports the selected server.

`./provision-naktam.sh` imports the tracked plugin files at `ca7071e` from the sibling Git repository and verifies the resulting store path against `src/naktam.lock`. Run it before the first build on a fresh machine or if the snapshot has been garbage-collected. The built editor does not read the checkout or require a separate `naktam-lsp` installation.

## Configuration

[Main.nk](src/Main.nk) selects 149 outputs from one pinned Nixpkgs revision plus the compiler flake and local plugin snapshot and passes only the required inputs to each module. The editor library resolves keys, options, setup claims and deferred dependencies. Plugin-specific functions and event callbacks use trusted Lua; Naktam encodes settings, declares triggers and owns the runtime roots. No plugin manager or parser download is needed on startup.

| Module | What to try |
| --- | --- |
| [Editing](src/Editing.nk) | Space is leader. `Ctrl-s` saves, `jk` or `jj` exits insert, `<leader>qs` restores a session, `Alt-i` toggles the terminal. |
| [Interface](src/Interface.nk) | Transparent Catppuccin Mocha, Neve dashboard, bufferline, lualine, breadcrumbs, which-key and notifications. `Tab` / `Shift-Tab` cycle buffers. |
| [Explore](src/Explore.nk) | `<leader>ff` files, `<leader>/` grep, `<leader>o` Oil, `<leader>ha` Harpoon, `<leader>gh` hunk group, `<leader>gg` LazyGit. |
| [Languages](src/Languages.nk) | `gd`, `gI`, `K`, `<leader>ca` on LSP attach. `<leader>uf` toggles format on save globally, `<leader>uF` per buffer. |
| [Completion](src/Completion.nk) | Insert and command-line cmp, LuaSnip, friendly-snippets and Tab fallback. |
| [Syntax](src/Syntax.nk) | 24 parser/query pairs, context, autotag, text objects, `Ctrl-Space` expand and Backspace shrink. |
| [Testing](src/Testing.nk) | `<leader>db` breakpoint, `<leader>du` DAP UI, `<leader>tr` nearest test, `<leader>ts` summary. |

## Differences and limits

* WakaTime and Discord presence are omitted. Disabled upstream alternatives such as Neo-tree, Copilot and extra colorschemes are not included.
* tmux directions use `<leader>w` then `h/j/k/l` so Vimscript cannot overwrite Harpoon's Ctrl-j/k/l/m. LSP signature help intentionally shadows Ctrl-k in attached buffers.
* Uses native Neovim 0.13 LSP configuration, current Tree-sitter APIs and Python's `json.tool` instead of `jsonlint`. Some UI details and loading times differ. The loader defers main plugin scripts, not every supporting runtime file.
* Browser preview expects Firefox; terminal multiplexing and the sessionizer shortcut require external programs. Project runners (pytest, Vitest, JUnit and build tools) and a Java debug adapter are not provisioned. The Java attach configuration is not an adapter implementation.

## Checks

`python3 tests/check.py` checks the graph and runs the default build. Add `--full` to run both. Each headless case uses a fresh home with no host commands on PATH. Checks include actual picker windows, dashboard bindings, parser loading, LuaLS attachment, the packaged Naktam plugin’s native LSP and editor suite, save formatting, breakpoint toggling and Neotest adapter loading. They do not validate every language server, GUI, browser, remote debug session or project test run.

## Feedback for Naktam

* The entry-only artifact rule makes dependencies auditable but requires 48 imports for 24 parser/query pairs. A typed package family that expands to ordinary named selections would reduce duplication while preserving lock and graph visibility.
* `StoreRef` does not distinguish an executable output from documentation or support files. ShellCheck's `out` evaluated successfully but only `bin` supplied the command. A reusable executable capability with a checked relative path would catch this before editor startup.
* Plugin setup dependencies and command conflicts are already checkable in the library. Cycle detection before activation and source locations for conflicting claims would be valuable follow-ups. Runtime plugin maps can still shadow declared keys; the tmux collision required an actual editor test.
