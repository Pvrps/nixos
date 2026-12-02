# NixOS configuration

NixOS and Home Manager configuration for four machines. The repository is
public, but it is written for these machines and should not be applied as is:
it contains disk layouts, users, secrets wiring and personal choices.

| Host        | Role                                 | Users                | Desktop            |
| ----------- | ------------------------------------ | -------------------- | ------------------ |
| `navi`      | gaming and development PC            | purps                | niri (Wayland)     |
| `ciela`     | gaming PC                            | inori, purps (admin) | Plasma 6 (Wayland) |
| `windwaker` | homelab server, everything in podman | purps (admin)        | none               |
| `mickey`    | remote kiosk-style desktop           | mike, purps (admin)  | Plasma 6.7 (X11)   |

## Layout

```text
flake.nix            inputs and the four hosts
hosts/<host>/        everything about one machine
  default.nix          its import list is the machine's inventory
  hardware.nix, disko.nix, secrets.yaml
  users/<user>/        that user's Home Manager config on this machine
common/nixos/        system config shared by two or more hosts
common/home/         Home Manager config shared by two or more users
users/<name>.nix     one person's baseline on every host they use
modules/devenv/      devenv.sh project templates (see below)
scripts/             repo maintenance scripts
```

Where something goes:

- Used by one machine: `hosts/<host>/`. Used by one user on one machine:
  `hosts/<host>/users/<user>/`.
- Identical on two or more machines: `common/`.
- There are no custom options. A file is a plain module, and importing it
  turns it on. Hosts that need something different set the upstream NixOS or
  Home Manager option directly.
- A feature that is switched off is a file whose import line is commented out
  (for example the parked containers in `hosts/windwaker/containers/`).

Files in `common/nixos/` start with a comment naming the hosts that use them.
Everything in `common/home/` is used by purps on navi and inori on ciela,
except `base.nix` (every user) and `shell.nix` (also purps everywhere).

## Daily use

Commands are run on the machine being changed, through
[`just`](https://github.com/casey/just) and [`nh`](https://github.com/nix-community/nh).

| Command        | What it does                                        |
| -------------- | --------------------------------------------------- |
| `just build`   | build this host's system without activating it      |
| `just switch`  | build and switch                                    |
| `just boot`    | build and activate on next boot                     |
| `just verify`  | show which hosts a change affects, without building |
| `just update`  | update flake inputs and the pinned OpenCode tools   |
| `just secrets` | edit this host's `secrets.yaml`                     |
| `just format`  | format Nix, shell, YAML, JSON and Markdown          |
| `just cleanup` | delete old generations and collect garbage          |

`just verify` compares every host's system derivation against the last commit.
A host reported as unchanged would build exactly the same system, so there is
nothing to deploy or test there.

## Secrets

Secrets are managed with sops-nix, one `secrets.yaml` per host, encrypted to
that host's age key (`/persist/system/sops/age/keys.txt`, not in this
repository). A host's secrets are edited on that host. Nothing reads a secret
at evaluation time; modules pass the decrypted file's path to a service or
script.

## Impermanence

`/` is wiped on every boot (tmpfs on windwaker and mickey, a recreated btrfs
subvolume on navi and ciela). Only `/persist` survives. The shared list is in
`common/nixos/impermanence.nix`; each host and user adds its own paths.

## Install, backup and restore

- `just backup <dest> [threshold]` writes an encrypted archive of `/persist`
  to another disk.
- `sudo ./install.sh <host> [backup-file]` partitions the disk with disko,
  restores the archive if one is found, generates or reuses the host's
  secrets, and installs.

## devenv templates

`modules/devenv/<lang>/` holds devenv.sh profiles for Java, Python and
SvelteKit projects. Projects created with the `dev-init-<lang>` commands import
them from this repository on GitHub by that path, so the directory must not
move.

## Workarounds and pins

- [WORKAROUNDS.md](WORKAROUNDS.md): forks, patches and pins that exist because
  something upstream is broken or missing, each with its removal condition.
- [MAINTENANCE.md](MAINTENANCE.md): pins that `nix flake update` does not bump.

Each site in the code is tagged `# WORKAROUND:` or `# MAINTENANCE:`.
