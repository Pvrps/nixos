{
  config,
  inputs,
  lib,
  ...
}: let
  cfg = config.custom.programs.discord;

  autostartCommand = "nm-online -q --timeout=30 || true; discord --start-minimized > /dev/null 2>&1";
in {
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  options.custom.programs.discord = {
    enable = lib.mkEnableOption "Discord with Vencord via nixcord";
    autostart = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Launch Discord (minimized) at compositor startup.";
    };
    plugins = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      # Shared household plugin set. Setting this option in a user file
      # replaces the whole set — per-user divergence is one override away.
      default = {
        clearUrls.enable = true;
        dearrow.enable = true;
        imageZoom.enable = true;
        onePingPerDm.enable = true;
        pinDms = {
          enable = true;
          canCollapseDmSection = true;
          pinOrder = 1;
        };
        shikiCodeblocks.enable = true;
        betterGifPicker.enable = true;
        biggerStreamPreview.enable = true;
        callTimer.enable = true;
        copyEmojiMarkdown.enable = true;
        copyFileContents.enable = true;
        disableCallIdle.enable = true;
        experiments.enable = true;
        favoriteEmojiFirst.enable = true;
        forceOwnerCrown.enable = true;
        gameActivityToggle.enable = true;
        memberCount.enable = true;
        mentionAvatars.enable = true;
        messageLogger = {
          enable = true;
          collapseDeleted = true;
          ignoreBots = true;
          ignoreSelf = true;
        };
        noUnblockToJump.enable = true;
        permissionsViewer.enable = true;
        petpet.enable = true;
        platformIndicators.enable = true;
        relationshipNotifier = {
          enable = true;
          notices = true;
        };
        reverseImageSearch.enable = true;
        sendTimestamps.enable = true;
        serverListIndicators.enable = true;
        showConnections.enable = true;
        showHiddenChannels.enable = true;
        showHiddenThings.enable = true;
        silentMessageToggle = {
          enable = true;
          autoDisable = false;
        };
        silentTyping.enable = false;
        startupTimings.enable = true;
        superReactionTweaks.enable = true;
        typingIndicator.enable = true;
        typingTweaks.enable = true;
        unlockedAvatarZoom.enable = true;
        whoReacted.enable = true;
        youtubeAdblock.enable = true;
        streamingCodecDisabler = {
          enable = false;
          disableVp8Codec = false;
          disableVp9Codec = false;
          disableAv1Codec = false;
        };
        fakeNitro = {
          enable = true;
          enableStreamQualityBypass = false;
          enableEmojiBypass = true;
          enableStickerBypass = true;
        };
        volumeBooster.enable = true;
        webScreenShareFixes.enable = true;
      };
      description = "Nixcord plugins configuration. Defaults to the shared household set; override per-user to diverge.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.nixcord = {
      enable = true;
      discord = {
        vencord.enable = true;
        settings = {
          arRPC = true;
        };
      };

      config = {
        useQuickCss = true;
        frameless = true;
        themeLinks = [
        ];
        plugins =
          cfg.plugins
          // {
            webRichPresence.enable = true;
            volumeBooster.enable = true;
          };
      };
    };

    custom.programs.niri.startupCommands = lib.mkIf (config.custom.programs.niri.enable && cfg.autostart) [
      ''"bash" "-c" "${autostartCommand}"''
    ];

    custom.programs.niri.windowRulesConfig = lib.mkIf config.custom.programs.niri.enable ''
      window-rule {
          match app-id="discord" title="Discord Updater"
          match app-id="discord" title="Checking for updates..."
          open-floating true
          open-maximized false
      }
    '';

    custom.programs.mango = lib.mkIf config.custom.programs.mango.enable {
      startupCommands = lib.optional cfg.autostart autostartCommand;

      windowRulesConfig = ''
        window_rule=is_floating:1,app_id:^discord$,title:^Discord Updater$
        window_rule=is_floating:1,app_id:^discord$,title:^Checking for updates\.\.\.$
      '';
    };
  };
}
