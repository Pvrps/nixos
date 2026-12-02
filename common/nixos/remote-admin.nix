# ciela, windwaker, mickey: SSH server + passwordless sudo for wheel. For
# hosts administered remotely over SSH keys, where local account passwords are
# random and unknown. Port 22 is not opened here; each host opens it on the
# interface it wants.
{
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PermitRootLogin = "prohibit-password";
      PasswordAuthentication = false;
    };
  };

  security.sudo.wheelNeedsPassword = false;
}
