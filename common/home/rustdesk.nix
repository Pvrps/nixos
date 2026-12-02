# RustDesk client, pointed at the household server. Server address and key
# are read from the host's sops secrets at activation time.
{
  pkgs,
  lib,
  osConfig,
  ...
}: let
  scripts = import ../rustdesk-scripts.nix;
in {
  home.packages = [pkgs.rustdesk-flutter];

  # Write RustDesk2.toml when it is missing or points at the wrong server.
  # RustDesk owns the file otherwise.
  home.activation.rustdeskConfig = lib.hm.dag.entryAfter ["writeBoundary"] (scripts.mkConfigScript {
    configFile = "$HOME/.config/rustdesk/RustDesk2.toml";
    serverFile = osConfig.sops.secrets."rustdesk-server".path;
    keyFile = osConfig.sops.secrets."rustdesk-key".path;
  });
}
