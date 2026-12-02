{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # WORKAROUND: mickey's KDE stack held on the last nixpkgs with Plasma X11, see WORKAROUNDS.md
    nixpkgs-plasma-x11.url = "github:nixos/nixpkgs/55bfb4d7437bd4e09ab7cba58a43bd68eb310044";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    nixcord = {
      url = "github:kaylorben/nixcord";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        treefmt-nix.follows = "treefmt-nix";
      };
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # MAINTENANCE: tag-pinned, see MAINTENANCE.md
    nix-flatpak.url = "github:gmodena/nix-flatpak/v0.7.0";

    # v5 rewrite: native C++/Wayland shell (no Qt/Quickshell), config in TOML,
    # plugins in Luau. Not following nixpkgs here is required to hit the
    # noctalia.cachix.org binary cache (see common/nixos/base.nix).
    # MAINTENANCE: `cachix` branch is deliberate, see MAINTENANCE.md
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    # WORKAROUND: niri fork with screen tearing, see WORKAROUNDS.md
    niri-tearing = {
      url = "github:urayde/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # OpenCode and Claude Code packages
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sls-steam = {
      url = "github:AceSLS/SLSsteam";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    quadlet-nix.url = "github:SEIAROTg/quadlet-nix";
  };

  outputs = {
    self,
    nixpkgs,
    ...
  } @ inputs: let
    system = "x86_64-linux";

    # A host is hosts/<name>/default.nix. That file imports everything else
    # the machine uses, so its import list is the machine's inventory.
    mkHost = host:
      nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs self;};
        modules = [
          ./hosts/${host}
          inputs.disko.nixosModules.disko
          inputs.sops-nix.nixosModules.sops
          inputs.home-manager.nixosModules.home-manager
        ];
      };
  in {
    nixosConfigurations = nixpkgs.lib.genAttrs ["navi" "ciela" "windwaker" "mickey"] mkHost;

    formatter.${system} = inputs.treefmt-nix.lib.mkWrapper nixpkgs.legacyPackages.${system} {
      projectRootFile = "flake.nix";
      # sops-encrypted secrets are managed by sops, not the formatter.
      settings.global.excludes = ["*secrets.yaml"];
      programs = {
        alejandra.enable = true;
        statix.enable = true;
        shfmt = {
          enable = true;
          indent_size = 2;
        };
        prettier = {
          enable = true;
          includes = ["*.md" "*.yaml" "*.yml" "*.json"];
        };
      };
    };
  };
}
