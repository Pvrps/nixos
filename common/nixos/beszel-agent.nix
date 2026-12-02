# navi, ciela: Beszel monitoring agent reporting to the hub on windwaker.
# (windwaker runs hub and agent side by side and configures its own agent.)
{
  config,
  lib,
  ...
}: {
  sops.secrets."beszel-agent-token" = {
    owner = "beszel-agent";
    group = "root";
    mode = "0600";
  };

  services.beszel.agent = {
    enable = true;
    openFirewall = false;
    extraPath = [];
    environment = {
      # Public key of the hub on windwaker. Not secret.
      KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEQAj+3OR1B8cBF0GrVs1jmTuy5snr6zoRaK67v+j42D";
      TOKEN_FILE = config.sops.secrets."beszel-agent-token".path;
      HUB_URL = "http://windwaker:8090";
    };
  };

  # GPU monitoring: let the agent reach /dev/dri and /dev/nvidia*.
  systemd.services.beszel-agent.serviceConfig = {
    PrivateDevices = lib.mkForce false;
    PrivateUsers = lib.mkForce false;
    ProtectKernelModules = lib.mkForce false;
    SystemCallFilter = lib.mkForce [];
  };
}
