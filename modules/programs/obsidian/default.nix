{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.prog.obsidian;
  jsonConfig = import ../../lib/json-config.nix { inherit lib pkgs; };

  vaultType = lib.types.submodule (
    { name, ... }:
    {
      options = {
        path = lib.mkOption {
          type = lib.types.str;
          example = "/Users/me/Documents/Notes";
          description = ''
            Absolute path to the ${name} vault. It must already contain an
            `.obsidian` directory; Obsidian creates that the first time it
            opens the vault, and nothing here is written before it exists.
          '';
        };

        settings = lib.mkOption {
          type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
          default = { };
          example = lib.literalExpression ''
            {
              app.alwaysUpdateLinks = true;
              appearance.cssTheme = "ITS Theme";
            }
          '';
          description = ''
            Settings files under `.obsidian`, keyed by file name without the
            `.json`: `app`, `appearance`, `graph`, and the core plugins that
            keep their own file. Only the keys declared here are written, so
            settings Obsidian adds on its own survive.
          '';
        };

        corePlugins = lib.mkOption {
          type = lib.types.attrsOf lib.types.bool;
          default = { };
          example = {
            daily-notes = false;
            graph = true;
          };
          description = "Core plugins, by id, as they appear in `core-plugins.json`.";
        };

        communityPlugins = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "dataview" ];
          description = ''
            Community plugins to enable, by id. This is the whole of
            `community-plugins.json`, so a plugin dropped from the list is
            switched off. It enables plugins, it does not install them: the
            code still has to be in `.obsidian/plugins/<id>`, whether from
            Obsidian's own browser or from somewhere else.
          '';
        };
      };
    }
  );

  vaultTargets =
    id: vault:
    let
      dir = "${vault.path}/.obsidian";
      target = base: updates: {
        name = "${id}-${base}";
        file = "${dir}/${base}.json";
        requirePath = dir;
        inherit updates;
      };
    in
    lib.mapAttrsToList (
      base: value:
      target base [
        {
          path = [ ];
          inherit value;
        }
      ]
    ) vault.settings
    ++ lib.optional (vault.corePlugins != { }) (
      target "core-plugins" [
        {
          path = [ ];
          value = vault.corePlugins;
        }
      ]
    )
    # An array rather than an object, so it is written whole.
    ++ lib.optional (vault.communityPlugins != [ ]) (
      target "community-plugins" [
        {
          path = [ ];
          value = vault.communityPlugins;
          replace = true;
        }
      ]
    );

  targets = lib.concatLists (lib.mapAttrsToList vaultTargets cfg.vaults);
in
{
  options.prog.obsidian = {
    enable = lib.mkEnableOption "Obsidian";

    package = lib.mkPackageOption pkgs "obsidian" { };

    vaults = lib.mkOption {
      type = lib.types.attrsOf vaultType;
      default = { };
      description = ''
        Vaults, keyed by the id assistants refer to them by: a letter followed
        by lowercase letters, digits, `_` or `-`. Also read by
        `mcp.servers.obsidian`, which allowlists them at startup.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    # Obsidian rewrites these files whenever a setting changes, so they are
    # merged in on activation rather than linked from the store. State it
    # keeps next to them - workspace.json, vault-stats.json, types.json, the
    # plugins' own data.json - is left alone.
    home.activation.obsidianSettings = lib.mkIf (targets != [ ]) (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${
          lib.getExe (
            jsonConfig.mkConfigScript {
              name = "obsidian-config";
              inherit targets;
            }
          )
        }
      ''
    );
  };
}
