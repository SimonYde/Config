# AGENTS.md

This repository is Simon Yde's personal NixOS and home-manager configuration. It
is a single flake that builds all machines, desktop environments, home-manager
profiles, and shared services.

## Version control

Jujutsu (`jj`) is the VCS used for this repository. It is co-located with Git;
keep the Git metadata intact because Nix flakes rely on Git tracking. Use `jj`
for normal status/diff/commit/history operations.

## Non-negotiable rules

- **Deploy with `arcana` only.** It is provided by the dev shell. Do not deploy
  with `nixos-rebuild switch`, `nh os switch`, or by manually running
  `switch-to-configuration` on a remote host.
- **Do not deploy unless the user explicitly asks for it.** Building and
  evaluating are safe; changing a remote machine is not.
- **Always name the target host explicitly** with `--on <host>` (or a `just`
  recipe target). Avoid the Justfile default target list, which includes
  several machines.
- **Build before applying.** Run `arcana build --on <host>` first, then apply
  only after the build succeeds.
- **Flakes ignore untracked files.** A new `.nix` file must be tracked by Git
  (or Jujutsu) before Nix can see it. Stage new files before evaluating,
  building, or deploying.
- **Never print, commit, or copy secret values.** Secrets are managed outside
  this repository with agenix. Do not put secrets in `settings`, Nix strings,
  or the Nix store.
- **Do not change `system.stateVersion`** unless the user explicitly asks for a
  state migration.
- **Do not edit the generated `.pre-commit-config.yaml`.** It is a generated
  symlink.
- **Do not update `flake.lock`** unless the user asks to update inputs.
- **Do not commit, amend, rebase, push, or change VCS state** unless asked.
  See [Version control](#version-control).
- Read-only SSH inspection of a host is fine for diagnosis. Mutations belong
  in the flake and go through `arcana`.

## Dev shell

The flake exposes a dev shell with `arcana`, `just`, `nixfmt`, `statix`,
`deadnix`, `prek`, `cachix`, `stow`, and the Kanidm CLI.

Enter it with:

```bash
direnv allow   # once, if direnv is available
# or:
nix develop
```

An agent that does not have the shell loaded can run tools through it:

```bash
nix develop --command arcana ...
nix develop --command nixfmt ...
nix develop --command prek run --all-files
```

## Deployment with arcana

`arcana` is a Colmena-compatible deployment tool that reads the flake's
`arcanaHive` output. The NixOS configurations themselves are exposed as
`nixosConfigurations = self.arcanaHive.nodes`.

Canonical commands:

```bash
# Build only
arcana build --on hestia --show-trace

# Activate without making it the boot default
arcana apply --on hestia test --show-trace

# Activate and make it the boot default
arcana apply --on hestia switch --show-trace

# Show what would happen
arcana apply --on hestia dry-activate --show-trace

# Deploy to the machine you are currently on
arcana apply-local --sudo

# Inspect configuration
arcana eval -E '{ nodes, ... }: nodes.hestia.config.networking.hostName'
```

The repository Justfile provides thin wrappers around arcana:

```bash
just build hestia       # arcana build --on hestia ...
just deploy hestia      # arcana apply --on hestia ...
just local              # arcana apply-local --sudo
just wat OPTION hestia  # read a config option with nix eval
```

`just deploy` with no target defaults to the current host plus `perdix`,
`hestia`, and `eunomia`; prefer an explicit target.

Prefer plain `arcana` commands for scripted work, and `just` for convenience
when its extra flags are wanted.

## Hosts

The current `arcanaHive` nodes are:

| Node | Role |
| --- | --- |
| `eunomia` | Public edge host; Kanidm, NetBird, Dex, exit node |
| `hestia` | Home server; media, Nextcloud, PostgreSQL, Gramps Web |
| `perdix` | Secondary server / laptop |
| `icarus` | Desktop |
| `talos` | Desktop/laptop |
| `icarus-wsl` | WSL system |
| `sisyphos-wsl` | WSL system |
| `iso` | Installer image |

`icarus` and `talos` have `allowLocalDeployment = true`.

## Repository layout

```text
common/
  base/               Nix settings and base configuration
  applications/       Desktop/server application modules
  hardware/           CPU/GPU/laptop hardware profiles
  home-manager/       Home-manager modules and GUI/shell configs
  services/           Shared NixOS service modules
  default.nix         Common NixOS configuration imported by all machines
  desktop.nix         Desktop-specific defaults
  server.nix          Server-specific defaults and `syde.server` options

devices/
  <host>.nix          Single-file host configuration
  <host>/default.nix  Multi-file host entry point
  <host>/*.nix        Host-specific services/settings

dotfiles/             GNU Stow-managed XDG config files
utils/
  mkConfig.nix        Flake evaluation, hive, and home-manager plumbing
  upgrade-postgres.nix
overlays.nix          Package overlays
keys.nix              SSH public keys for hosts
Justfile              Common build/deploy/update commands
flake.nix             Inputs, outputs, dev shell, checks, hive
```

When adding a host, add it to `arcanaHive` in `flake.nix` and add a matching
`devices/<host>.nix` or `devices/<host>/default.nix`.

When adding a shared service:

- Put the reusable NixOS module in `common/services/`.
- Add it to `common/services/default.nix` if it should be available everywhere.
- Put host-specific enablement/configuration in `devices/<host>/`.

## Configuration conventions

- Use `config.syde.server.*` on servers instead of hardcoding domains:
  - `baseDomain`
  - `authDomain`
  - `internalDomain`
  - `user`
  - `group`
- Internet-facing services generally use `*.${server.baseDomain}`.
- Internal-only services use `*.${server.internalDomain}` (`i.simonyde.com`).
  On hestia, internal nginx virtual hosts normally set `isInternal = true`;
  restrict locations further with `internalOnly = true` when appropriate.
- Use the custom nginx module conventions:
  - `services.nginx.upstreams.<name>.servers`
  - `services.nginx.virtualHosts.<domain>.locations`
- Prefer existing modules and `mkEnableOption`/`mkOption` patterns over ad-hoc
  systemd units.
- Use agenix for secrets:
  - Declare `age.secrets.<name>.file = "${inputs.secrets}/...";`
  - Set `owner`, `group`, and `mode` when needed.
  - Reference `config.age.secrets.<name>.path`.
- Do not rely on secrets existing in the Nix store unless the service module
  explicitly reads a file at runtime.
- Keep changes consistent with surrounding formatting, naming, and module
  structure.

## Secrets

The `secrets` flake input is a separate private repository. Secret files live
there, not here. `keys.nix` in this repository contains public host keys only.

Adding or rotating a secret requires coordinated changes in the secrets
repository and, when recipients change, its `secrets.nix`. Do not invent or
write secret material.

## Formatting and checks

The flake checks include:

- `nixfmt` for Nix files
- `statix`
- `deadnix`
- `stylua` for Lua files
- `pretty-format-json`

Before considering work complete:

```bash
nixfmt <changed-nix-files>
prek run --all-files
# or:
nix flake check
```

For quick evaluation of one host:

```bash
nix eval --raw .#nixosConfigurations.hestia.config.system.build.toplevel.drvPath
```

For a full build, prefer `arcana build --on <host>` over direct
`nixos-rebuild` invocations.

## After deployment

Verify the actual service state instead of assuming activation succeeded:

```bash
systemctl status <service>
journalctl -u <service> -n 100 --no-pager
```

For nginx services, also check the rendered vhost and the endpoint, e.g.:

```bash
curl -kfsS --resolve <host>:443:127.0.0.1 https://<host>/
```
