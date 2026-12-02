---
name: Update inputs
description: Update flake inputs for this NixOS repo and handle what breaks. Use when asked to update, bump inputs, fix build warnings or deprecations after an update.
---

A nightly GitHub Action already runs `nix flake update` and pushes the lock
file, so most updates arrive on their own. Use this when updating by hand or
cleaning up afterwards.

## Steps

1. `just update` updates the flake inputs and the pinned OpenCode npm tools.
2. Evaluate every host and read the warnings:

   ```sh
   for h in navi ciela windwaker mickey; do
     nix eval .#nixosConfigurations.$h.config.system.build.toplevel.drvPath
   done
   ```

   Fix deprecations and removed options at their source. Look up the
   replacement in the option's own warning text or with the `nixos` MCP
   server; do not silence a warning without understanding it.

3. `just build` on the current host. For a build failure, `just analyze`
   prints the trace with the repo files involved.
4. Check the pins that an update can break:
   - NVIDIA is pinned to an older driver (`common/nixos/nvidia.nix`) while the
     kernel tracks latest. If the driver no longer builds against the new
     kernel, follow the Bump note in `WORKAROUNDS.md`.
   - mickey's KDE stack comes from a pinned nixpkgs. A change in the shared
     nixpkgs can still break it; evaluating mickey catches that.
   - The niri fork is rebased and force-pushed. If evaluation cannot find a
     git revision, see its entry in `WORKAROUNDS.md`.
5. Review workarounds whose upstream may have moved (the `workarounds` skill).
6. Run the `verify` skill. After an input update every host changes; that is
   expected.

Home Manager silently skips a missing source file. If a program loses a
plugin or config file after an update, check that the path in the package
still exists.
