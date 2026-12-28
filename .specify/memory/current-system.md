# Current System

This document describes implemented reality for the Nix configuration. Source code and
executable checks remain the evidence; this file is the canonical prose projection of
that evidence. Update it only when implemented behavior changes.

## Capability Status

| Capability                    | Status            | Supported path                                                                                       | Verification                                      |
| ----------------------------- | ----------------- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| Bare-metal NixOS host         | Operational       | `nixosConfigurations.nixos`                                                                          | `nix build .#nixos-build`                         |
| WSL NixOS host                | Operational       | `nixosConfigurations.nixos-wsl`                                                                      | `nix build .#nixos-wsl-build`                     |
| Shared Home Manager layer     | Operational       | Home Manager as a NixOS module for the configured user                                               | Both host builds and focused configuration checks |
| Automatic module discovery    | Operational       | `lib.internal.scanPaths` for NixOS and Home Manager trees                                            | Fixture-based discovery contract check            |
| Docker container runtime      | Operational       | Conventional rootful Docker Engine and Compose v2                                                    | Both VM targets check configured-user access      |
| Central MCP registry          | Operational       | `programs.mcp.servers` shared by Codex and OpenCode, including CodeGraph                             | Both host policy evaluations                      |
| Global Codex skills           | Operational       | Home Manager exposes pinned .NET, Modern Web Guidance, Nuxt UI, Vue, and Nuxt skills through Codex   | Both host configuration evaluations               |
| Headroom integration          | Retired           | Intentionally removed; MCP server, proxy, and packages pruned                                        | Removed from configuration                        |
| Local developer workflow      | Operational       | Flake dev shell, `nh`, treefmt (excluding `.serena/**`), Actionlint, Gitleaks, and Git hooks         | Targeted checks and host-specific pre-push build  |
| VM integration verification   | Operational in CI | Bare-metal VM behavior plus WSL-mock Docker access and WSL shell-to-user-manager display environment | `nix build .#vm-test-nixos .#vm-test-wsl-mock`    |
| Spec-driven change governance | Operational       | Spec Kit Codex skills, Nix templates, and system-memory hook                                         | `.specify/scripts/bash/validate-project.sh`       |

Status vocabulary: **Operational** is supported and verifiable; **Partial** works with a
documented limitation; **Planned** is accepted but not implemented; **Retired** is
intentionally removed and retained only in feature history.

## Architecture

`flake.nix` is the configuration entrypoint and uses `flake-parts` for the
`x86_64-linux` per-system outputs. It imports `lib/internal/default.nix` and passes the
repository values and Home Manager activation helper through named module arguments.
Nixpkgs `lib` remains the standard module-system library.

The shared NixOS core combines:

- `modules/nixos/default.nix`, which auto-discovers shared system modules;
- Home Manager as a NixOS module;
- nix-index integration; and
- shared Home Manager modules including the MCP registry bridge.

Host entrypoints live under `systems/x86_64-linux/`:

- `nixos` is the bare-metal graphical host. It owns hardware, EFI/systemd-boot, desktop,
  gaming, Docker, its physical Niri output, and its host-specific Noctalia Home Manager import.
- `nixos-wsl` is the WSL host. It owns the upstream NixOS-WSL import, disables graphical
  Home Manager defaults, and enables WSL-specific user behavior including GNOME Keyring,
  libsecret, and Seahorse. It explicitly registers the `WSLInterop` binfmt handler so
  Windows executables can run from Linux shells. Its Home Manager Bash and Nushell startup
  imports only `DISPLAY`, `WAYLAND_DISPLAY`, and `XAUTHORITY` into the configured user's
  systemd and D-Bus activation environments so keyring prompts can use WSLg. Unlocking the
  persistent default keyring still requires its password from the user.

The upstream WSL module is intentionally absent from the shared core.

## Module Discovery and Internal Values

`lib.internal.scanPaths` imports all `.nix` files except `default.nix` plus directories
containing a `default.nix`. Both `modules/nixos/default.nix` and
`modules/home/default.nix` use this helper. Unit tests cover the inclusion and exclusion
rules with a fixture; adding an eligible module does not require a full live-path inventory
update.

`lib/internal/default.nix` owns the configured username, default editor and terminal,
theme flavor, cache projection, exact unfree-package policy, system and Home Manager state
versions, and discovery helper. Git name and email are intentionally repository-local rather
than global. Both state versions are `26.05`. They remain fixed until an intentional,
release-note-informed state migration is specified.

## Home Manager and Agent Tooling

Home Manager owns user configuration and treats generated runtime files as read-only.
Shared defaults enable shells, command-line utilities, development tools including `uv`,
Node.js, .NET, DuckDB, and the Vercel Skills CLI, plus direnv, editors, terminal/session
tools, Codex, OpenCode, CodeGraph, and Spec Kit. Home Manager owns global skills through
two mechanisms:

- `programs.nix-skills` installs the selected curated Nix skills for Codex only. The
  current list is `nix-language`, `nix-workflow`, `nixpkgs-development`,
  `nixos-operations`, `home-manager`, and `devenv-project`.
- Other global skills are declared with an agent's native Home Manager option.
  `programs.codex.skills` includes every plugin skill with a `SKILL.md` from the official
  `dotnet/skills` repository, Modern Web Guidance, and the official Nuxt UI skill. Their
  repositories are non-flake pins in `.tack/pins.toml` and `.tack/pins.lock.json`; the
  generated `.tack/default.nix` resolver exposes them to the flake. `nix-skills` is also a
  Tack pin. .NET skill links include the plugin name and are derived by scanning the pinned
  catalog at evaluation time; plugin MCP servers and host-specific agents are not installed.
  These skill source pins therefore use evaluation-time fetching. The scheduled/manual Tack
  updater refreshes pins in its pull request, where normal CI evaluates both hosts. OpenCode
  remains installed, but has no global skills assigned.

Home Manager links managed skill directories into agent-specific configuration paths;
update them through their Nix source declarations rather than editing generated links.
The Vercel Skills CLI remains available for project-level skill discovery and use. The
Modern Web Guidance skill installs its instructions and guides without bundling the CLI
or adding Node; agents can follow its upstream CLI guidance when relevant. The central MCP
integration provides agent tools. Git is installed and configured by the shared Home
Manager `programs.git` module for the configured user.
The shared Home Manager layer generates global instructions for Codex at
`~/.codex/AGENTS.md` and OpenCode at `~/.config/opencode/AGENTS.md` from one Nix string
template. Home Manager interpolates the target NixOS host name and whether it uses WSL at
evaluation time, so both agents receive the configured host context. OpenCode also loads the
repository's `AGENTS.md`, the Spec Kit constitution, and current-system document.
GUI-aware modules follow `internal.gui.enable`; the WSL host disables it, including pointer
cursor configuration and the Bibata cursor package.

The reusable Niri module owns compositor behavior but no physical output identity. Its
checked-in `niri.kdl` source contains a marker where the bare-metal host supplies its
`eDP-1` mode and scale through the module's output fragment. Niri's idle resume action uses
`niri msg action power-on-monitors`.

Agent applications are selected explicitly from the Tack-pinned `llm-agents.nix` input.
Packaged MCP servers come from `mcp-servers-nix`; hosted servers remain explicit registry
entries. CodeGraph uses its pinned `codegraph serve --mcp` stdio command in the same shared
registry. Local MCP commands resolve to Nix store binaries rather than `npx`, `uvx`, or
similar runtime resolvers. GitHub credentials are obtained by the GitHub MCP wrapper from
`gh auth token` instead of being exported at shell startup. Managed Bash and Nushell
shells also pass `gh auth token` to each `nix` invocation through process-scoped
`NIX_CONFIG`; token lookup failure falls back to normal Nix execution, and existing
`NIX_CONFIG` settings are preserved. This does not export a token to standalone `tack`;
local authenticated Tack commands use `GH_TOKEN="$(gh auth token)" tack ...`. The CI updater
provides `${{ github.token }}` as step-scoped `GH_TOKEN`. Tokens are not stored in the flake,
Tack files, or Nix store. Home Manager 26.11 and Nixpkgs 27.05 intentionally remain
mismatched on the Nixpkgs unstable branch; the warning is Home Manager's built-in release
check, and no CI equality check or warning suppression is configured.

Codex consumes the generated Home Manager MCP configuration through a tested merge path
that keeps the user-owned `config.toml` writable. OpenCode consumes the central MCP
registry through its Home Manager integration. The nixd Home Manager module generates its
configuration through a derivation that references the locked-input link farm; host builds
carry the generated file and its referenced inputs.

## Configuration, Caching, and Trust

Home Manager enables native devenv auto-activation in Bash through its startup hook
and in Nushell through a generated `nushell/autoload/devenv-hook.nu` file, alongside
the existing direnv and nix-direnv integrations for both shells. Project trust remains
explicit through `devenv allow` or `direnv allow`; use one activation method per project.

Flake inputs are pinned by Tack: `.tack/pins.toml` declares source refs and follows,
`.tack/pins.lock.json` records resolved revisions, and `.tack/default.nix` supplies the
resolver. Direct pins are grouped as `system`, `desktop`, `agents`, and `tooling`; no global
`all_follow` rules rewrite upstream input trees. `llm-agents.nix` keeps its own pinned
Nixpkgs because its documentation states the Numtide cache only hits when using the Nixpkgs
revision it ships with. Niri's stable/unstable Nixpkgs and Niri/Xwayland branch pairs remain
distinct, and Noctalia keeps its own Nixpkgs input for its dedicated cache. `lib/internal/cache.nix`
is the single source for the public nix-community, Numtide, Noctalia, and Niri caches used by
both hosts; CI's Nix installer is configured with the same substituters and public keys,
alongside the project Cachix cache. The Niri module's
duplicate cache declaration is disabled. Cache settings apply after NixOS activation; the
flake does not duplicate cache values as bootstrap hints. Pull-request CI consumes the public
`u3kkasha` Cachix cache. Verification checks out pull requests without persisting Git
credentials. PRs authored by the repository
owner or `github-actions[bot]` receive the Cachix write token and can publish build results;
other PRs remain read-only. Trusted default-branch pushes and manual Verification runs also
publish.
The bare-metal NixOS host trusts only `root` in the Nix daemon. On WSL, NixOS-WSL also
trusts `ukasha`; trusted-user status is root-equivalent because it allows specifying
additional binary caches and importing unsigned store objects. Wheel membership alone does
not grant those privileges. Unfree evaluation is limited to the exact Steam package family:
`steam`, `steam-original`, and `steam-unwrapped`.

GitHub repository policy requires full commit-SHA Action references and permits GitHub-owned
Actions plus the checked-in Determinate Systems, Cachix, and Gitleaks Actions (along with
the pinned sub-actions required by DeterminateSystems/update-flake-lock). Dependabot
security updates, secret scanning with push protection, and weekly CodeQL default analysis for
GitHub Actions and Python are enabled. The default-branch ruleset requires the aggregate `CI Gate`
status with strict branch freshness.

Docker is the sole container engine. Both hosts enable the conventional rootful Docker daemon
and Compose v2; Podman is not enabled or installed by the configuration. The configured user is
in the `docker` group. This is an explicitly accepted root-equivalent privilege boundary chosen
for maximum Compose, privileged-container, device, and networking compatibility. Podman runtime
state is not migrated automatically.

## Maintenance and Verification

Enter the developer environment with `nix develop`. Supported maintenance commands are:

```bash
nh os switch .
nh home switch .
nh clean all
nix fmt
nix flake check
tack look
tack tree
tack update [<pin-or-group>...]
```

Tack is installed in the developer shell. `tack look` checks for updates without changing
pins, `tack tree` inspects follows, and `tack update` updates all pins or a selected pin/group.
Set `GH_TOKEN="$(gh auth token)"` for authenticated GitHub API access when invoking Tack
directly; the shell's scoped Nix token wrapper only applies when invoking `nix`.

The verification ladder is:

```bash
nix build .#checks.x86_64-linux.formatting --no-link
nix build .#checks.x86_64-linux.actionlint --no-link
nix build .#unit-tests --no-link
nix build .#configuration-tests --no-link
nix build .#token-wrapper-tests --no-link
nix build .#nixos-build .#nixos-wsl-build --no-link
nix build .#vm-test-nixos .#vm-test-wsl-mock
```

Formatting, Actionlint, module-discovery contract and unfree-policy assertions, configuration
security and reproducibility policies, generated Codex merge behavior, shell token-wrapper
behavior, and Gitleaks are flake checks. Actionlint is supplied by the pinned package set and
validates the repository-root GitHub workflows; the pre-commit hook runs it beside formatting
and Gitleaks. `unit-tests` is the quick target. `configuration-tests` evaluates both supported
hosts and checks cache policy, trusted users, local MCP store commands, and the repository's
Codex merge behavior. `token-wrapper-tests` exercises the Bash and Nushell wrappers with stub
commands and no real credentials. These checks do not mirror directly assigned options or
inspect nixd's serialized JSON; host builds validate the generated nixd output. Configuration
checks have medium-to-heavy evaluation cost.
The pre-push hook runs formatting, Actionlint, unit tests, token-wrapper tests, Gitleaks, and only the host build selected
by `hostname` (`nixos` or `nixos-wsl`). Set `NIXOS_HOST` to one of those names to override detection.
Cross-host configuration assertions and VM tests remain CI-oriented because of their cost.

CI jobs have explicit timeouts, and the Tack updater serializes access to its shared update branch.
The weekly pin update refreshes all declared inputs; a manual run can select `system`,
`desktop`, `agents`, or `tooling`, while the default `all` scope refreshes every group. Normal
pull-request checks evaluate candidate sources for both hosts before merge. The updater uses
the `update_tack_pins` branch and may require a maintainer to approve PR workflows created
with the repository `GITHUB_TOKEN`.
Required evaluation plus all four system/VM matrix builds feed the failure-aware `CI Gate` required
by the default-branch ruleset. Automated lock-update PRs publish an `nvd` bare-metal closure diff in
the run summary. CI also checks Spec Kit governance; the same full workflow can be started manually.

## Known Limitations and Planned Hardening

These are current limitations, not implemented capabilities. Their intended outcomes are
preserved in `specs/001-repository-hardening/spec.md`.

- Repeated Home Manager activation replaces the previous `.backup` recovery copy.

## Memory Update Contract

After implementation, the `speckit.system-memory.sync` hook MUST compare the delivered
behavior with this document. It updates capability status, architecture, commands,
policies, verification, and limitations only where the code now proves a different
reality. It removes a limitation only when its acceptance criteria pass. Historical
feature artifacts remain unchanged.
