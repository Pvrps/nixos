# Zen browser with the household mod, extension and policy set. A user adds
# extensions with `programs.zen-browser.policies.ExtensionSettings`.
{
  inputs,
  config,
  lib,
  ...
}: let
  profileName = "Personal";
  homepage = "https://homepage.windwaker.ca/";

  extension = slug: {
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
    installation_mode = "force_installed";
  };
in {
  imports = [inputs.zen-browser.homeModules.twilight];

  stylix.targets.zen-browser.profileNames = lib.mkIf config.stylix.enable [profileName];

  # Force native Wayland rendering (not Xwayland auto-fallback), so we
  # don't end up mixing an X11-composited GL surface with a Wayland/VRR
  # compositor — a known source of intermittent GPU corruption on NVIDIA.
  home.sessionVariables.MOZ_ENABLE_WAYLAND = "1";

  xdg.mimeApps.defaultApplications = {
    "text/html" = "zen.desktop";
    "x-scheme-handler/http" = "zen.desktop";
    "x-scheme-handler/https" = "zen.desktop";
    "x-scheme-handler/about" = "zen.desktop";
    "x-scheme-handler/unknown" = "zen.desktop";
  };

  programs.zen-browser = {
    enable = true;
    profiles.${profileName} = {
      id = 0;
      name = profileName;
      isDefault = true;
      # Zen Mods store UUIDs
      mods = [
        "a6335949-4465-4b71-926c-4a52d34bc9c0"
        "f7c71d9a-bce2-420f-ae44-a64bd92975ab"
        "c6813222-6571-4ba6-8faf-58f3343324f6"
        "253a3a74-0cc4-47b7-8b82-996a64f030d5"
        "906c6915-5677-48ff-9bfc-096a02a72379"
        "cb15abdb-0514-4e09-8ce5-722cf1f4a20f"
        "803c7895-b39b-458e-84f8-a521f4d7a064"
        "4ab93b88-151c-451b-a1b7-a1e0e28fa7f8"
        "e122b5d9-d385-4bf8-9971-e137809097d0"
        "c8d9e6e6-e702-4e15-8972-3596e57cf398"
        "bd92a9a0-1c00-4187-a66e-94c389fa5a59"
      ];
      settings = {
        # Companion prefs for the autoexpand mod in the mod set above.
        "mod.autoexpand.expanded_width" = "250px";
        "mod.autoexpand.animation_duration" = "100ms";
        "mod.autoexpand.animation_delay" = "100ms";
        "mod.autoexpand.collapse_delay" = "100ms";
        "mod.autoexpand.hide_workspace_indicator" = true;

        # Use the XDG desktop portal for file picker dialogs.
        "widget.use-xdg-desktop-portal.file-picker" = 1;

        "zen.urlbar.replace-newtab" = false;
        "browser.startup.page" = 1;
        "browser.startup.homepage" = homepage;
        "browser.newtab.url" = homepage;
      };
    };

    policies = {
      Preferences = {
        "browser.sessionStore.resume_from_crash" = true;
      };

      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;
      DisableAppUpdate = true;
      DisableFeedbackCommands = true;
      DisableFirefoxStudies = true;
      DisplayBookmarksToolbar = false;
      DisablePocket = true;
      DisableTelemetry = true;
      DontCheckDefaultBrowser = true;
      NoDefaultBookmarks = true;
      OfferToSaveLogins = false;
      PasswordManagerEnabled = false;

      EnableTrackingProtection = {
        Value = true;
        Locked = true;
        Cryptomining = true;
        Fingerprinting = true;
      };

      FirefoxHome = {
        Search = true;
        Pocket = false;
        Snippets = false;
        TopSites = false;
        Highlights = false;
        SponsoredPocket = false;
        SponsoredTopSites = false;
      };

      SearchSuggestEnabled = true;
      DefaultSearchEngine = "Google";

      # Unlisted extensions are blocked.
      ExtensionSettings = {
        "*".installation_mode = "blocked";
        "uBlock0@raymondhill.net" = extension "ublock-origin";
        "sponsorBlocker@ajay.app" = extension "sponsorblock";
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = extension "bitwarden-password-manager";
        "enhancerforyoutube@maximerf.addons.mozilla.org" = extension "enhancer-for-youtube";
        "{aecec67f-0d10-4fa7-b7c7-609a2db280cf}" = extension "violentmonkey";
        "izer@camelcamelcamel.com" = extension "the-camelizer-price-history-ch";
        "webextension@metamask.io" = extension "ether-metamask";
        "windscribe@windscribe.com" = extension "windscribe";
        # Makes the homepage the new-tab page as well
        "newtaboverride@agenedia.com" = extension "new-tab-override";
      };
    };
  };
}
