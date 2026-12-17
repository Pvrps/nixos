# Discord Phoenix (Discord's native Rust client) with the Sunbird plugin
# runtime, via nixcord, with the household plugin set.
#
# Sunbird runs the Phoenix build it is pinned against, not the newest one, and
# opens Phoenix's early-access gate at startup, so this works without Nitro.
{inputs, ...}: {
  imports = [inputs.nixcord.homeModules.nixcord];

  programs.nixcord = {
    enable = true;
    # Phoenix replaces the Electron client, and Vencord cannot load into it.
    discord.enable = false;

    discord.phoenix = {
      enable = true;
      sunbird = {
        enable = true;
        # Activation rewrites Sunbird's plugins.json from this set, so a plugin
        # toggled or configured inside Discord only stays that way until the
        # next activation. Anything meant to last goes here.
        config.plugins = {
          always-super.enable = true;
          anonymise-file-names.enable = true;
          bigger-stream-preview.enable = true;
          call-timer.enable = true;
          clear-urls.enable = true;
          collapse-channels.enable = true;
          dearrow.enable = true;
          disable-call-idle.enable = true;
          fix-embeds.enable = true;
          game-activity-toggle.enable = true;
          member-count.enable = true;
          message-logger.enable = true;
          # Newly joined servers start fully muted.
          new-guild-settings = {
            enable = true;
            guild = true;
            everyone = true;
            role = true;
            highlights = true;
            events = true;
          };
          # Only the Nitro row and the Gift button; Shop and Quests stay visible.
          no-ads = {
            enable = true;
            nitro = true;
            gift = true;
            shop = false;
            quests = false;
          };
          permissions-viewer.enable = true;
          platform-indicators.enable = true;
          read-all.enable = true;
          relationship-notifier.enable = true;
          show-me-your-name.enable = true;
          silent-message-toggle.enable = true;
          silent-typing.enable = true;
          spotify-tweaks.enable = true;
          valid-user.enable = true;
          voice-indicator.enable = true;
        };
      };
    };
  };
}
