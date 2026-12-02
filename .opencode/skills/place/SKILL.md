---
name: Place new config
description: Decide where a new program, service, package or setting goes in this NixOS repo. Use when adding or moving any configuration.
---

## Decide

1. Who uses it?
   - One machine: `hosts/<host>/default.nix`, or a new file beside it that
     `default.nix` imports.
   - One user on one machine: `hosts/<host>/users/<user>/`.
   - purps on every machine: `users/purps.nix`.
   - Two or more machines or users, identically: `common/nixos/` or
     `common/home/`, imported by each of them.
2. Is it system or user level? Anything a user could run without root
   (apps, dotfiles, user services) is Home Manager. Drivers, kernel settings,
   system services, firewall and accounts are NixOS.
3. Does an upstream option exist? Search before writing anything by hand:
   the `nixos` MCP server covers NixOS and Home Manager options and packages.
   Prefer `programs.<x>` / `services.<x>` over a package plus a config file.

## Write

- A plain module: no `options`, no `mkEnableOption`, no `mkIf cfg.enable`.
  Importing the file is what enables it.
- If only a package is needed, add it to an existing package list
  (`common/home/apps.nix`, or the user's `default.nix`) instead of creating a
  file.
- If two consumers need different values, the shared file sets the common
  part (with `lib.mkDefault` where needed) and each consumer sets the upstream
  option in its own file.
- If one file needs another, import it (`imports = [./flatpak.nix];`). The
  module system ignores duplicate imports of the same file.
- State that must survive a reboot needs a persistence entry
  (`home.persistence."/persist"` or `environment.persistence."/persist"`).
  `~/.config`, `~/.local` and `~/.var` are already persisted for desktop
  users; anything directly under `~` or in `~/.cache` is not.
- A secret needs a `sops.secrets."<name>"` declaration in the host's
  `default.nix`, and the user has to add the value with `just secrets`.
- niri key binds, window rules and autostart entries go in
  `hosts/navi/users/purps/niri.nix`, not in the app's own file.

## Finish

Run the `verify` skill.
