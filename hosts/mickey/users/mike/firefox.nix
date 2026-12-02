_: let
  homepage = "https://www.google.com";
in {
  xdg.mimeApps.defaultApplications = {
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/about" = "firefox.desktop";
    "x-scheme-handler/unknown" = "firefox.desktop";
  };

  programs.firefox = {
    enable = true;

    profiles.mike = {
      id = 0;
      name = "mike";
      isDefault = true;
      path = "mike";
      settings = {
        # Use the N150 iGPU for hardware video decode (see the host config)
        "media.ffmpeg.vaapi.enabled" = true;
        "media.hardware-video-decoding.force-enabled" = true;
        "browser.startup.page" = 1;
        "browser.startup.homepage" = homepage;
        "browser.newtab.url" = homepage;
      };
    };

    policies = {
      Preferences = {
        "browser.sessionstore.resume_from_crash" = false;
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

      ExtensionSettings = {
        "uBlock0@raymondhill.net" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
          installation_mode = "force_installed";
        };
        # aw-watcher-web, feeds browsing activity to ActivityWatch
        "{ef87d84c-2127-493f-b952-5b4e744245bc}" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/aw-watcher-web/latest.xpi";
          installation_mode = "force_installed";
        };
        # Makes the homepage the new-tab page as well
        "newtaboverride@agenedia.com" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/new-tab-override/latest.xpi";
          installation_mode = "force_installed";
        };
      };

      # Pre-accept aw-watcher-web's consent dialog
      "3rdparty".Extensions."{ef87d84c-2127-493f-b952-5b4e744245bc}" = {
        consentOfflineDataCollection = true;
      };
    };
  };
}
