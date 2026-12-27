# naktam-neve

A Naktam port of the enabled editor configuration in [redyf/Neve at 95a8f87](https://github.com/redyf/Neve/tree/95a8f874a837f424638731fc5375fff9e4bfc2da). Original configuration and dashboard by Mateus Alves, MIT (see LICENCE). This is not a Nixvim module or a wrapper around the upstream flake. Nixpkgs supplies artifacts, Naktam constructs the editor and tool closures, and Neovim runs the generated Lua.

## Use the package — no Naktam installation required

Neve is one example configuration of
[naktam-neovim](https://github.com/naktam-community/naktam-neovim), not a
configuration framework. For your own editor, start with that library's
`examples/Main.nk` and configure it in Naktam. There are no Neve options to
set in Nix.

From this checkout on x86-64 Linux with Nix flakes enabled:

```sh
nix run .                    # default launcher
nix run .#full               # same init, more tools
nix shell . -c nvim --version
nix build .#init             # inspect result/init.lua
```

For NixOS, add an input to your existing `flake.nix`. Use a revision that
includes the package flake. While developing locally, use e.g.
`git+file:///absolute/path/to/naktam-neve` instead of the GitHub URL.

```nix
inputs.neve.url = "github:naktam-community/naktam-neve";
```

Bind `neve` in your existing `outputs = { self, nixpkgs, neve, ... }: ...`.
Where you already define `environment.systemPackages` inside that scope, add
the package directly (or use `.full`):

```nix
environment.systemPackages = [
  neve.packages.${pkgs.stdenv.hostPlatform.system}.default
];
```

If your configuration is in a separate file, pass `neve` through your existing
`specialArgs` and accept it alongside `pkgs`. No Neve module, overlay, or
build-time Naktam evaluation is needed. Avoid installing two providers of
`bin/nvim` in the same profile. The launcher keeps its data under
`NVIM_APPNAME=naktam-neve`.

## Build from the Naktam sources

On x86-64 Linux, use Git, Nix with flakes enabled and a Naktam CLI that supports `naktam inputs` and `naktam sync --locked`. If you're working from a sibling `naktam-lang` checkout with provider support, build the CLI and language server first:

```sh
(cd ../naktam-lang && nix develop -c cargo build --release --locked -p naktam-cli -p naktam-lsp)
export PATH="$PWD/../naktam-lang/target/release:$PATH"
```

From this directory:

```sh
naktam sync --locked
naktam check
naktam build
./result/bin/nvim
```

`sync --locked` restores the pinned `naktam-neovim` source and missing artifact inputs, including the `nvim-naktam` Git snapshot. It needs access to the upstream repositories on a fresh machine. If you have `../naktam-neovim` and `../nvim-naktam` Git checkouts instead, run `./provision-naktam.sh` in place of `naktam sync --locked`. It uses the sibling repositories as local mirrors for that command only. Both routes use the same revisions, not uncommitted files. `naktam sync --offline` checks local availability without fetching.

The launcher sets `NVIM_APPNAME=naktam-neve`, not `nvim`. Use a Nerd Font for icons. Run `naktam build . --output full` for the profile closest to upstream, or `naktam build . --output init` to inspect `result/init.lua`. Each build replaces `result`. `naktam graph .` shows the three outputs and their edges.

Both launchers share a single init and prepend packaged tools to PATH. The default includes the Naktam CLI and native language server, Git, LazyGit, rg, fd, Node, Python, debugpy, StyLua, nixfmt, prettierd, LuaLS and nixd. The full profile additionally packages clangd, TypeScript, ESLint, Pyright, Ruff, Rust Analyzer, Rust tooling, JDT LS and the extra formatters/linters. Servers and linters activate only when their executables are available, including on the inherited PATH.

## Editing Naktam

Both profiles load `nvim-naktam` automatically for `.nk` files. Try `:NaktamSnippet proof` in an empty buffer, then `K` over `?` for the goal and `<leader>ca` for the `Refl` fix. Use `gd` to jump to definitions, including read-only `naktam-std://` sources. `:checkhealth naktam` reports the selected server.

The CLI and server **inside the launcher** are pinned separately from the build tools. To preserve the original editor outputs, those pins still predate provider syntax. To edit Neve itself with provider diagnostics and completion, use the newer server from the build instructions:

```sh
NAKTAM_LSP="$(command -v naktam-lsp)" ./result/bin/nvim \
  --cmd "lua vim.lsp.config('naktam', {cmd = {vim.env.NAKTAM_LSP}})" src/Syntax.nk
```

## Configuration

[Main.nk](src/Main.nk) combines seven profiles and builds one shared init. [Tools.nk](src/Tools.nk) defines the host, base PATH and additional full-profile tools. Each feature module selects its own plugins; there is no package record to thread through `Main.nk`.

[naktam.toml](naktam.toml) declares the sources. `plugins`, `parsers` and `queries` are views of the same `tools` flake; `commands` selects `bin` instead of `out` for ShellCheck. For example, [Syntax.nk](src/Syntax.nk) pairs `parsers.rust` with `queries.rust`. To add a language, add its pair there and update the language checks in `tests/`.

```sh
naktam inputs                              # declared providers
naktam inputs plugins --search telescope   # locked or cached names
naktam inputs parsers --refresh            # explicitly discover more names
naktam inputs queries --refresh
```

Completion after `plugins.` or `parsers.` uses local names only. Discovery caches live under `.naktam/` and do not change the locks. After adding inputs run `naktam lock` (or `./provision-naktam.sh lock` with local mirrors) and review `src/naktam.lock`. Use `naktam lock --update` to accept changed providers. `naktam.package.lock` separately records the source library digest.

The editor library resolves keys, options, setup claims and deferred dependencies. Plugin-specific functions and event callbacks use trusted Lua; Naktam encodes settings, declares triggers and owns the runtime roots. No plugin manager or parser download is needed on startup.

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

To publish changes, regenerate the package flake **from this checkout**, not
from a local substitution of the editor library. The published library
revision remains pinned in `naktam.toml`. Use a CLI with `export flake`:

```sh
naktam export flake . --output . --main-program default=nvim --main-program full=nvim
git add flake.nix naktam.generated.nix naktam-builder-*
nix flake lock
git add flake.lock
tests/flake.sh
```

The generated executable files are native Naktam builders, not copies of
Neovim or the plugins. Keep them executable and remove obsolete builders when
they are no longer referenced by `naktam.generated.nix`. `flake.lock` pins
Nix sources separately from Naktam's source and artifact locks. `tests/flake.sh`
checks freshness, compares every `.drv` path with `naktam add`, runs both
launchers and a shell, and evaluates an external NixOS configuration with
import-from-derivation disabled. It doesn't build an OS image.

`python3 tests/check.py` checks the graph and runs the default build. Add `--full` to run both. Each headless case uses a fresh home with no host commands on PATH. Checks include actual picker windows, dashboard bindings, parser loading, LuaLS attachment, the packaged Naktam plugin’s native LSP and editor suite, save formatting, breakpoint toggling and Neotest adapter loading. They do not validate every language server, GUI, browser, remote debug session or project test run.

## Feedback for Naktam

* `StoreRef` does not distinguish an executable output from documentation or support files. ShellCheck's `out` evaluated successfully but only `bin` supplied the command. A reusable executable capability with a checked relative path would catch this before editor startup.
* Plugin setup dependencies and command conflicts are already checkable in the library. Cycle detection before activation and source locations for conflicting claims would be valuable follow-ups. Runtime plugin maps can still shadow declared keys; the tmux collision required an actual editor test.
