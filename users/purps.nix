# purps on every host: identity, shell, git, ssh, editor and CLI tools.
# What purps has on one particular machine lives in hosts/<host>/users/purps/.
{
  pkgs,
  osConfig,
  ...
}: {
  imports = [../common/home/shell.nix];

  home = {
    username = "purps";
    homeDirectory = "/home/purps";
    stateVersion = "26.05";

    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      noto-fonts
      ripgrep
      fd
      just
      fastfetch
      btop
      wget
      jq
    ];
  };

  programs.helix = {
    enable = true;
    defaultEditor = true;

    settings = {
      editor = {
        line-number = "relative";
        cursor-shape.insert = "bar";
        indent-guides.render = true;
        lsp.display-messages = true;
        color-modes = true;

        soft-wrap = {
          enable = true;
          wrap-indicator = "    ↪ ";
        };

        statusline = {
          left = ["mode" "spinner"];
          center = ["file-name"];
          right = ["diagnostics" "selections" "position" "file-encoding" "file-line-ending" "file-type"];
          separator = "│";
        };
      };
    };
  };

  programs.yazi = {
    enable = true;
    enableBashIntegration = true;
    enableZshIntegration = true;
    enableFishIntegration = true;
  };

  programs.git = {
    enable = true;
    attributes = [
      "* text=auto eol=lf"
    ];
    settings = {
      user = {
        name = "purps";
        email = "github@purps.ca";
      };
      core = {
        whitespace = "fix,-indent-with-non-tab,trailing-space,cr-at-eol";
        autocrlf = false;
        sshCommand = "ssh";
      };
      init = {
        defaultBranch = "main";
      };
      commit = {
        gpgsign = false; # TODO: configure GPG signing
      };
      push = {
        default = "current";
        autoSetupRemote = true;
      };
      fetch = {
        prune = true;
      };
      status = {
        showUntrackedFiles = "all";
      };
      http = {
        lowSpeedLimit = 1000;
        lowSpeedTime = 60;
        postBuffer = 524288000;
      };
      url = {
        "git@github.com:".insteadOf = [
          "gh:"
          "git://github.com/"
        ];
      };
      credential."https://github.com".helper = "!f() { test \"$1\" = get && test -f /run/secrets/github-token && echo \"username=x-access-token\" && echo \"password=$(cat /run/secrets/github-token)\"; }; f";
      # The repo is root-owned.
      safe.directory = ["/persist/etc/nixos"];
    };
  };

  programs.ssh = {
    enable = true;

    enableDefaultConfig = false;

    settings = {
      "*" = {
        AddKeysToAgent = "yes";
        ForwardAgent = false;
        Compression = false;
        ServerAliveInterval = 60;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };
      "github.com" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = osConfig.sops.secrets."github-ssh-key".path;
      };
    };
  };
  services.ssh-agent.enable = true;

  programs.lazygit = {
    enable = true;

    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
  };
}
