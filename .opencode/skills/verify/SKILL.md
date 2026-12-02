---
name: Verify a change
description: Prove which hosts a change to this NixOS repo affects, and read the result. Use before reporting any change to hosts/, common/, users/ or flake.nix as done.
---

Nix builds are deterministic, so a host whose system derivation hash did not
change would build exactly the same system. That is the proof that a change
left a host alone.

## Steps

1. `git add` any new files. Nix does not see untracked files.
2. Run `just verify --diff`. It compares every host against `HEAD` without
   building anything. To compare against an older commit, pass it:
   `just verify --diff main~1`.
3. Read the result:
   - `unchanged`: nothing to do for that host.
   - `CHANGED`: the list below it names the derivations that differ. Check
     that each one is explained by the change you made.
   - mickey must be `unchanged` unless the task was about mickey. If it is
     not, find out why before going further.
4. Build the host you are on with `just build`. Evaluation catches type and
   option errors; only a build catches packages that fail to compile and
   scripts that fail shellcheck.
5. Do not switch. Report which hosts changed and why, and what the user
   should test.

## Reading a diff

- A derivation such as `system-path` or `home-manager-path` differing means
  the package list changed, or only its order did. Reordering imports or
  moving a `home.packages` line reorders the list and changes the hash without
  changing the result.
- `etc`, `system-units` and `home-manager-files` differ whenever anything
  inside them does. Look at the more specific names next to them.
- Lines starting with `-` or `+` are derivations that were removed or added.

For a full textual diff of one host:

```sh
nix shell nixpkgs#nix-diff -c nix-diff <old .drv> <new .drv>
```

The `.drv` paths come from
`nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`
on each side.
