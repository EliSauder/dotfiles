{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.prog.firefox;
  isLinux = pkgs.stdenv.isLinux;
  # On the Mac the system configuration installs Firefox, from Homebrew: 1Password
  # refuses a browser without its vendor's signature, and wrapping breaks it. The
  # profile, its settings and its extensions still come from here.
  pkg =
    if isLinux then
      pkgs.firefox.override {
        nativeMessagingHosts = [ pkgs.gnome-browser-connector ];
      }
    else
      null;
  configHome =
    if isLinux then
      "${config.xdg.configHome}/mozilla/firefox"
    else
      "${config.home.homeDirectory}/Library/Application Support/firefox";
in
{
  options.prog = {
    firefox.enable = lib.mkEnableOption "Enable firefox";
    firefox.setdefault = lib.mkOption {
      default = false;
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.mimeApps.defaultApplications = lib.mkIf cfg.setdefault {
      "x-www-browser" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "gnome-www-browser" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "default-web-browser" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "text/html" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "x-scheme-handler/http" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "x-scheme-handler/https" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "x-scheme-handler/about" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
      "x-scheme-handler/unknown" = [ "${pkgs.firefox}/share/applications/firefox.desktop" ];
    };
    programs.firefox = {
      enable = true;
      package = pkg;
      configPath = configHome;
      # Home Manager only allows these when it also installs Firefox
      languagePacks = lib.optionals isLinux [
        "en-US"
        "jp-JP"
      ];
      profiles = {
        personal = {
          id = 0;
          name = "personal";
          isDefault = true;
          settings = {
            "browser.search.defaultenginename" = "ddg";
            "browser.search.order.1" = "ddg";
            "signon.rememberSignons" = false;
            "widget.use-xdg-desktop-portal.file-picker" = isLinux;
            "browser.aboutConfig.showWarning" = false;
            "browser.compactmode.show" = true;

            # General
            "browser.startup.homepage" = "about:blank";
            "app.update.auto" = true;
            "general.smoothScroll" = true;
            "media.autoplay.default" = 1;
            "browser.cache.disk.enable" = false;
            "browser.cache.memory.enable" = true;

            # Search
            "browser.search.region" = "US";
            "browser.search.countryCode" = "US";
            "browser.search.isUS" = true;

            "extensions.pocket.enable" = false;
            "extensions.pocket.showHome" = false;

            # Privacy
            "privacy.trackingprotection.enabled" = true;
            "privacy.trackingprotection.socialtracking.enabled" = true;
            "privacy.trackingprotection.socialtracking.annotate.enabled" = true;
            "browser.contentblocking.category" = "strict";
            "privacy.globalprivacycontrol.enabled" = true;

            # Telemetry
            "toolkit.telemetry.enabled" = false;
            "toolkit.telemetry.server" = "data:,";
            "toolkit.telemetry.archive.enabled" = false;
            "toolkit.telemetry.newProfilePing.enabled" = false;
            "toolkit.telemetry.shutdownPingSender.enabled" = false;
            "toolkit.telemetry.updatePing.enabled" = false;
            "toolkit.telemetry.bhrPing.enabled" = false;
            "toolkit.telemetry.firstShutdownPing.enabled" = false;
            "toolkit.telemetry.coverage.opt-out" = true;
            "toolkit.coverage.opt-out" = true;
            "toolkit.coverage.endpoint.base" = "";
            "browser.newtabpage.activity-stream.feeds.telemetry" = false;
            "browser.newtabpage.activity-stream.telemetry" = false;

            "app.shield.optoutstudies.enabled" = false;
            "app.normandy.enabled" = false;
            "app.normandy.api_url" = "";
            "breakpad.reportURL" = "";
            "browser.tabs.crashReporting.sendReport" = false;
            "browser.crashReports.unsubmittedCheck.autoSubmit2" = false;
            "captivedetect.canonicalURL" = "";
            "network.captive-portal-service.enabled" = false;
            "network.connectivity-service.enabled" = false;

            "browser.bookmarks.addedImportButton" = true;

            "browser.display.statusbar" = true;
            "browser.download.panel.shown" = true;
            "browser.download.useDownloadDir" = false;

            "dom.forms.autocomplete.formautofill" = false;
            "extensions.activeThemeID" = "default-theme@mozilla.org";
            "extensions.pictureinpicture.enable_picture_in_picture_overrides" = true;
            "privacy.bounceTrackingProtection.hasMigratedUserActivationData" = true;
            "privacy.sanitize.clearOnShutdown.hasMigratedToNewPrefs2" = true;
            "toolkit.telemetry.pioneer-new-studies-available" = false;

            "userChrome.autohide.back_button" = true;
            "userChrome.autohide.forward_button" = true;
            "userChrome.autohide.navbar" = false;
            "userChrome.autohide.page_action" = true;
            "userChrome.autohide.sidebar" = false;
            "userChrome.autohide.tab" = false;
            "userChrome.hidden.tab_icon" = false;
            "userChrome.hidden.tabbar" = false;
            "userChrome.icon.disabled" = false;
            "userChrome.sidebar.overlap" = false;
            "userChrome.tab.bottom_rounded_corner" = false;
            "userChrome.tab.box_shadow" = false;
            "userChrome.tab.connect_to_window" = false;
            "userChrome.tab.lepton_like_padding" = false;
            "userChrome.tab.newtab_button_like_tab" = false;
            "userChrome.tab.newtab_button_proton" = true;
            "userChrome.tabbar.as_titlebar" = false;
            "userChrome.tabbar.one_liner" = false;
          };
          extensions.force = true;
          extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
            ublock-origin
            noscript
            clearurls
            duckduckgo-privacy-essentials
            canvasblocker
            don-t-fuck-with-paste
            consent-o-matic
            istilldontcareaboutcookies
            wayback-machine
            indie-wiki-buddy

            protondb-for-steam
            modrinthify
            twitch-auto-points
            youtube-shorts-block

            catppuccin-web-file-icons
            github-issue-link-status

            onepassword-password-manager
            multi-account-containers
            languagetool
            flagfox
            zotero-connector
          ];
          containers = {
            personal = {
              color = "blue";
              id = 1;
              icon = "fingerprint";
              name = "Personal";
            };
            work = {
              id = 2;
              color = "orange";
              icon = "briefcase";
              name = "Work";
            };
            lorelei = {
              id = 3;
              color = "pink";
              icon = "tree";
              name = "Lorelei";
            };
          };
          containersForce = true;
          search = {
            engines = {
              google-udm = {
                name = "Google No Ai";
                urls = [
                  {
                    template = "https://www.google.com/search?udm=14&q=%s";
                  }
                ];
                definedAliases = [ "@gudm" ];
              };
            };
            force = true;
            default = "gudm";
            order = [
              "gudm"
              "google"
              "ddg"
              "brave"
            ];
          };
        };
      };
    };
  };
}
