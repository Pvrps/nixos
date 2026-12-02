# Working on this repo

NixOS and Home Manager configuration for four machines (navi, ciela,
windwaker, mickey). README.md describes the layout.

## Where things go

- One machine: `hosts/<host>/`. One user on one machine:
  `hosts/<host>/users/<user>/`.
- Identical on two or more machines: `common/nixos/` or `common/home/`.
- One person on several machines: `users/<name>.nix`.
- Never put something in `common/` or `users/` for a single consumer. Move it
  there when a second consumer appears, and keep the comment at the top of the
  file accurate.

## Rules

1. No new options. A file is a plain module and importing it enables it. Set
   upstream NixOS and Home Manager options directly; a shared file uses
   `lib.mkDefault` where hosts are expected to differ.
2. Check upstream first. Look up the nixpkgs or Home Manager option before
   writing config by hand.
3. No dormant code in active files. A feature may be parked only as a
   self-contained file whose import line is commented out.
4. KDL, shell and JSON stay in their own format, in one place: an inline
   string or a file next to the module, not assembled from several modules.
5. Comments say why, not what. Leave the existing explanatory comments in
   place when moving code.

## Hard constraints

- mickey is a remote machine that someone else relies on. Its system must not
  change unless the task says so; `just verify` has to report it as unchanged.
- You cannot edit sops files. Ask the user to run `just secrets`.
- Build only (`just build`). The user switches and tests.
- Leave `hardware.nix` and `disko.nix` alone unless asked.
- `modules/devenv/` is imported by other projects from GitHub by path. Do not
  move or rename it.

## Before calling a change done

Run `just verify --diff` and report which hosts changed and why. Use the
`verify` skill for how to read the result.

## Skills

- `verify`: prove what a change affects
- `place`: decide where new config goes
- `workarounds`: add, review and remove workarounds and pins
- `container`: add or change a windwaker container
- `update`: update inputs and deal with the fallout
