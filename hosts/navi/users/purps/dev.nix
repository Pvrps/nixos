# Development tools: VS Code, OpenCode, Claude Code and devenv.
{
  pkgs,
  inputs,
  lib,
  osConfig,
  ...
}: let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  # MAINTENANCE: pinned npm tool versions live in opencode/package.json, see MAINTENANCE.md
  opencodeTools = pkgs.buildNpmPackage {
    pname = "opencode-pinned-tools";
    version = "1.0.0";
    src = ./opencode;
    npmDepsHash = "sha256-sv9Rgy+f7tx93yrUQDOkQFKF06LnwhwGe1ogcZR8jvw=";
    dontNpmBuild = true;
    nativeBuildInputs = [pkgs.makeWrapper];
    installPhase = ''
      runHook preInstall

      mkdir -p $out/lib/node_modules/opencode-pinned-tools $out/bin
      cp -r node_modules package.json package-lock.json $out/lib/node_modules/opencode-pinned-tools

      makeWrapper ${pkgs.nodejs}/bin/node $out/bin/context7-mcp \
        --add-flags $out/lib/node_modules/opencode-pinned-tools/node_modules/@upstash/context7-mcp/dist/index.js

      runHook postInstall
    '';
  };

  # Instructions every agent session starts with, whatever the project.
  agentInstructions = ''
    ## Hard constraints
    - apt/brew/yum are unavailable on NixOS — use `nix-shell -p <package>` for missing tools
    - Never push directly to `main`/`master`/`dev`; all changes on a `feature/<desc>` or `fix/<desc>` branch. This can be overridden.
    - One logical task per session; ignore unrelated issues
  '';

  # Project templates: each modules/devenv/<lang>/init.sh becomes a
  # `dev-init-<lang>`
  # command that scaffolds a devenv.sh project of that kind.
  devInit = lang:
    pkgs.writeShellApplication {
      name = "dev-init-${lang}";
      runtimeInputs = [pkgs.devenv pkgs.direnv pkgs.git pkgs.gum];
      text = builtins.readFile ../../../../modules/devenv/${lang}/init.sh;
    };
in {
  # ---------------------------------------------------------------------------
  # VS Code
  # ---------------------------------------------------------------------------

  programs.vscode = {
    enable = true;
    package = pkgs.vscode.override {commandLineArgs = "--password-store=\"gnome-libsecret\"";};
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        davidanson.vscode-markdownlint
        naumovs.color-highlight
        esbenp.prettier-vscode
        oderwat.indent-rainbow
        # devenv's recommended integration: propagates devenv env vars (like
        # JAVA_HOME) to language servers, not just the terminal.
        mkhl.direnv
      ];
      userSettings = {
        "editor.formatOnSave" = true;
        "editor.formatOnSaveMode" = "modificationsIfAvailable";
        "java.cleanup.actions" = [
          "qualifyStaticMembers"
          "addOverride"
          "addDeprecated"
          "stringConcatToTextBlock"
          "invertEquals"
          "addFinalModifier"
          "lambdaExpressionFromAnonymousClass"
          "lambdaExpression"
          "switchExpression"
          "tryWithResource"
          "renameFileToType"
          "organizeImports"
          "renameUnusedLocalVariables"
          "useSwitchForInstanceofPattern"
        ];
        "java.format.settings.url" = "/home/purps/.config/Code/User/eclipse-formatter.xml";
        "redhat.telemetry.enabled" = false;
        "window.restoreWindows" = "none";
        "git.confirmSync" = false;
        "editor.codeActionsOnSave" = {
          "source.generate.finalModifiers" = "explicit";
          "source.organizeImports" = "explicit";
        };
      };
    };
  };

  home.file.".config/Code/User/eclipse-formatter.xml".source = ./files/eclipse-formatter.xml;

  # ---------------------------------------------------------------------------
  # OpenCode
  # ---------------------------------------------------------------------------

  home.file.".config/opencode/opencode.json".text = builtins.toJSON {
    "$schema" = "https://opencode.ai/config.json";
    mcp.servers = {
      context7 = {
        type = "local";
        # Pass the API key via env var (CONTEXT7_API_KEY) rather than
        # --api-key, so it never appears in the process argv / ps output.
        command = [
          "${pkgs.bash}/bin/bash"
          "-c"
          "CONTEXT7_API_KEY=$(cat ${osConfig.sops.secrets."context7-api-key".path} | tr -d '\n') ${opencodeTools}/bin/context7-mcp"
        ];
      };
      nixos = {
        type = "local";
        command = ["${pkgs.mcp-nixos}/bin/mcp-nixos"];
      };
    };
  };

  home.file.".config/opencode/AGENTS.md".text =
    agentInstructions
    + ''

      ## Pre-task
      - Use the `context7` MCP server for up-to-date library docs before writing code
    '';

  # ---------------------------------------------------------------------------
  # Claude Code
  # ---------------------------------------------------------------------------

  # Claude Code is only the runtime behind OpenCode's Claude provider (and its
  # login). It gets no MCP servers of its own: OpenCode already provides
  # context7/nixos, and anything given to Claude Code would be loaded a second
  # time on every request.
  #
  # ~/.claude/settings.json is left unmanaged: Claude Code writes to it
  # (/model, /config, permission prompts).
  home.file.".claude/CLAUDE.md".text = agentInstructions;

  # ---------------------------------------------------------------------------
  # devenv
  # ---------------------------------------------------------------------------

  # direnv + nix-direnv for fast, reliable shell activation.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # ---------------------------------------------------------------------------
  # Packages and state
  # ---------------------------------------------------------------------------

  home.packages =
    [
      llmAgents.opencode2
      opencodeTools
      llmAgents.claude-code
      pkgs.devenv
    ]
    ++ map devInit (lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../../../../modules/devenv)));

  home.persistence."/persist" = {
    directories = [".vscode" ".claude"];
    files = [".claude.json"];
  };
}
