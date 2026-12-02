# Maintenance: things `nix flake update` will NOT bump

The nightly CI updates branch-tracking flake inputs only. These pins need
manual attention. Each site in the code carries a
`# MAINTENANCE: ... see MAINTENANCE.md` comment, so
`grep -rn MAINTENANCE` lists them all.

Pins that are also workarounds (arrpc, wallpaperengine-gui) are documented,
with their bump commands, in [WORKAROUNDS.md](WORKAROUNDS.md).

When adding a pin that won't be auto-bumped: tag the site, add an entry here.
When removing one: delete both.

| Pin                              | Where                                            | How to bump                                                                                                                                                                                                               |
| -------------------------------- | ------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Millennium plugin zips           | `common/home/steam.nix`                          | new release URL + `just hash <url>`; bump url and sha256 together                                                                                                                                                         |
| OpenCode npm tools (context7)    | `hosts/navi/users/purps/opencode/package.json`   | `just update` handles it                                                                                                                                                                                                  |
| Nuvio AppImage                   | `common/home/nuvio-package.nix`                  | set `version` to the new NuvioDesktop release tag and `hash` to `nix hash to-sri --type sha256 <hex>` of the `.AppImage` line in that release's `SHA256SUMS.txt`                                                          |
| Valkey image digest              | `hosts/windwaker/containers/immich.nix`          | update digest manually                                                                                                                                                                                                    |
| Skyrim Together server image tag | `hosts/windwaker/containers/skyrim-together.nix` | parked container; exact tag (so podman-auto-update leaves it alone); must match the clients' STR version; list tags with `nix shell nixpkgs#skopeo -c skopeo list-tags docker://docker.io/tiltedphoques/st-reborn-server` |
| `noctalia` input on `cachix`     | `flake.nix`                                      | deliberate (guarantees a cached build, see docs.noctalia.dev/noctalia/getting-started/nixos#binary-cache); `nix flake update` still auto-bumps within the branch                                                          |
| `nix-flatpak` tag                | `flake.nix`                                      | bump tag when upstream releases                                                                                                                                                                                           |
