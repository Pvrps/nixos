---
name: Workarounds and pins
description: Add, remove or review entries in WORKAROUNDS.md and MAINTENANCE.md. Use when adding an overlay, patch, fork, overrideAttrs or version pin, and when asked whether existing workarounds can be removed.
---

## What counts

A workaround exists only because something upstream is broken, missing or
unmerged: an overlay, `overrideAttrs`, a patch, a pinned nixpkgs input, a
forked package, an env var that dodges a bug. Plain preferences and ordinary
overrides are not workarounds.

A maintenance pin is anything `nix flake update` will not bump: an image
digest or tag, a release zip, a tag-pinned input.

## Adding

Workaround:

1. Put `# WORKAROUND: <short reason>, see WORKAROUNDS.md` at the site. Keep
   long explanations out of the code.
2. Add an entry to `WORKAROUNDS.md` with **Where**, **Why** and
   **Remove when**. Add **Bump** if it pins a revision.

Pin:

1. Put `# MAINTENANCE: see MAINTENANCE.md` at the site.
2. Add a row to `MAINTENANCE.md`.

A pin that is also a workaround is documented in `WORKAROUNDS.md` only.

## Removing

Delete the code, the comment and the doc entry together. `grep -rn WORKAROUND`
and `grep -rn MAINTENANCE` should match the two files one to one.

## Reviewing

For each entry, check its **Remove when** condition against upstream. Do not
guess; look it up:

- Package versions in the locked nixpkgs:
  `nix eval --raw .#nixosConfigurations.<host>.pkgs.<pkg>.version`
- Issue and pull request state: the GitHub API
  (`https://api.github.com/repos/<owner>/<repo>/issues/<n>`).
- Whether a fix is in a release: fetch the file at the release tag and look
  for the change.
- Whether nixpkgs gained a package or option: the `nixos` MCP server.

Report each entry as removable, not yet, or cannot be determined (for
example when the condition depends on a private service or needs a runtime
test). Only remove the ones whose condition is met, and say what the user
should test afterwards.
