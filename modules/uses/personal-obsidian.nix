# The personal vault's Obsidian configuration, captured from the vault as it
# stands. Split out of personal.nix because it is bulk data rather than policy.
#
# Obsidian owns these files and rewrites them when a setting changes, so a
# setting changed in the app's UI is reverted by the next activation unless it
# is also changed here. State Obsidian keeps for itself (workspace.json,
# vault-stats.json, types.json, each plugin's data.json) is not managed, nor is
# the code under .obsidian/plugins, the themes, or the CSS snippets.
{
  config,
  lib,
  ...
}:
{
  config = lib.mkIf config.module.personal.enable {
    prog.obsidian.vaults = {
      notes = {
        path = "${config.home.homeDirectory}/Documents/自分";
        settings = {
          app = {
            alwaysUpdateLinks = true;
            vimMode = false;
            attachmentFolderPath = "４　その他/アセート";
            mobileToolbarCommands = [
              "editor:insert-wikilink"
              "editor:insert-embed"
              "editor:insert-tag"
              "editor:attach-file"
              "editor:set-heading"
              "editor:toggle-bold"
              "editor:toggle-italics"
              "editor:toggle-strikethrough"
              "editor:toggle-highlight"
              "editor:toggle-code"
              "editor:toggle-blockquote"
              "editor:insert-link"
              "editor:toggle-bullet-list"
              "editor:toggle-numbered-list"
              "editor:toggle-checklist-status"
              "editor:indent-list"
              "editor:unindent-list"
              "editor:undo"
              "editor:redo"
              "editor:configure-toolbar"
              "command-palette:open"
            ];
            showLineNumber = false;
            newLinkFormat = "shortest";
            newFileLocation = "folder";
            newFileFolderPath = "０　受信箱";
            rightToLeft = false;
            showUnsupportedFiles = true;
            userIgnoreFilters = [
              "/{.*}/"
              "５　資料/"
            ];
            pdfExportSettings = {
              includeName = true;
              pageSize = "Letter";
              landscape = false;
              margin = "0";
              downscalePercent = 100;
            };
          };
          appearance = {
            showRibbon = false;
            accentColor = "";
            cssTheme = "ITS Theme";
            enabledCssSnippets = [
              "custom-rainbow-colors"
              "extended-colorschemes"
            ];
            theme = "obsidian";
            nativeMenus = true;
            translucency = false;
          };
          graph = {
            collapse-filter = false;
            search = "";
            showTags = false;
            showAttachments = false;
            hideUnresolved = false;
            showOrphans = true;
            collapse-color-groups = false;
            colorGroups = [
              {
                query = "path:\"６　領域/学校\"  ";
                color = {
                  a = 1;
                  rgb = 14701138;
                };
              }
              {
                query = "file:ＭＯＣ";
                color = {
                  a = 1;
                  rgb = 14725458;
                };
              }
              {
                query = "file:ホーム";
                color = {
                  a = 1;
                  rgb = 5431378;
                };
              }
              {
                query = "[\"campaigns\":\"Icewind Dale\"\"]";
                color = {
                  a = 1;
                  rgb = 49883;
                };
              }
              {
                query = "[\"campaign\":\"Icewind Dale\"]";
                color = {
                  a = 1;
                  rgb = 64511;
                };
              }
              {
                query = "[\"setting\":\"Forgotten Realms\"";
                color = {
                  a = 1;
                  rgb = 5017699;
                };
              }
            ];
            collapse-display = false;
            showArrow = false;
            textFadeMultiplier = 0.2;
            nodeSizeMultiplier = 1.38501383463542;
            lineSizeMultiplier = 1;
            collapse-forces = false;
            centerStrength = 0.273666932836483;
            repelStrength = 7.49445479549286;
            linkStrength = 1;
            linkDistance = 77;
            scale = 0.1587431685812661;
            close = true;
          };
          backlink = {
            backlinkInDocument = true;
          };
          canvas = {
            snapToObjects = true;
            snapToGrid = true;
            newFileLocation = "folder";
            newFileFolderPath = "０　受信";
          };
          templates = {
            folder = "４　その他/テンプレート";
            dateFormat = "YYYY年MM月DD日";
            timeFormat = "HH:mm";
          };
        };
        corePlugins = {
          file-explorer = true;
          global-search = true;
          switcher = true;
          graph = true;
          backlink = true;
          canvas = true;
          outgoing-link = true;
          tag-pane = true;
          footnotes = false;
          properties = true;
          page-preview = true;
          daily-notes = false;
          templates = true;
          note-composer = true;
          command-palette = true;
          slash-command = false;
          editor-status = true;
          bookmarks = true;
          zk-prefixer = false;
          random-note = true;
          outline = true;
          word-count = true;
          slides = false;
          audio-recorder = false;
          workspaces = false;
          file-recovery = true;
          publish = false;
          sync = true;
          bases = true;
          webviewer = false;
          markdown-importer = false;
        };
        communityPlugins = [
          "simple-timeline"
          "calendarium"
          "obsidian-5e-statblocks"
          "initiative-tracker"
          "fantasy-content-generator"
          "ttrpg-ui-toolkit"
          "ttrpg-tools-time"
          "town-forge"
          "zoom-map"
          "obsidian-excalidraw-plugin"
          "templater-obsidian"
          "dataview"
          "obsidian-style-settings"
          "omnisearch"
          "homepage"
          "tag-wrangler"
          "highlightr-plugin"
          "better-word-count"
          "obsidian-zotero-desktop-connector"
          "obsidian-dice-roller"
          "randomness"
          "heraldry-weaver"
          "recipe-view"
          "realclaudian"
          "archivist-gg"
        ];
      };
    };
  };
}
