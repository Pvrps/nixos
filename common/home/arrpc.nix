# arRPC: Discord Rich Presence server. Detects running games and feeds them to
# the Vencord `webRichPresence` plugin enabled in discord.nix.
{pkgs, ...}: let
  # WORKAROUND: arrpc PR #143 (Linux/Proton game detection), see WORKAROUNDS.md
  arrpc = pkgs.arrpc.overrideAttrs (old: {
    src = pkgs.fetchFromGitHub {
      owner = "OpenAsar";
      repo = "arrpc";
      # Bump rev+hash together, see WORKAROUNDS.md
      rev = "d2ecb61697f3986149350078dd9853592a9086ea";
      hash = "sha256-wDNt9kTccDTn1nQb8KCMhrSJ3YPfhxikuZBzBV8/EWo=";
    };

    patches = [./arrpc.patch];
  });
in {
  home.packages = [arrpc];

  systemd.user.services.arrpc = {
    Unit = {
      Description = "arRPC local Rich Presence server";
      After = ["network.target"];
    };
    Service = {
      ExecStart = "${arrpc}/bin/arrpc";
      Restart = "on-failure";
      RestartSec = "5s";
    };
    Install = {
      WantedBy = ["default.target"];
    };
  };
}
