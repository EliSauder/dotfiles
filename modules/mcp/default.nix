# Declarative MCP servers, shared by every MCP client.
#
# Servers and clients are enabled independently, and only the combination of
# the two is written out: every enabled server is registered with every enabled
# client, in that client's own shape, so `claude mcp add --scope user ...`
# never has to be run by hand.
#
#   mcp.clients.claude-code.enable = true;   # which AI clients to configure
#   mcp.servers.dnd-oracle.enable = true;    # which servers they should carry
#
# Nothing here is switched on implicitly: enabling Claude Code doesn't enable
# its MCP config, and enabling a server doesn't pull in a client. A server that
# belongs in only some of the enabled clients narrows the list itself:
#
#   mcp.servers.dnd-oracle.clients = [ "claude-code" "claude-desktop" ];
{
  config,
  lib,
  pkgs,
  ...
}:
let
  mcpLib = import ./lib.nix { inherit lib pkgs; };
  jsonConfig = import ../lib/json-config.nix { inherit lib pkgs; };
  cfg = config.mcp;

  clientNames = lib.attrNames cfg.clients;

  clientType = lib.types.submodule (
    { name, ... }:
    {
      options = {
        enable = lib.mkEnableOption "writing the enabled MCP servers into ${name}'s configuration";

        configFile = lib.mkOption {
          type = lib.types.str;
          example = "$HOME/.claude.json";
          description = ''
            Config file this client keeps its MCP servers in. Expanded by the
            shell during activation, so `$HOME` and `''${VAR:-default}` work.
          '';
        };

        key = lib.mkOption {
          type = lib.types.str;
          default = "mcpServers";
          description = "Top-level key the client keeps its servers under.";
        };

        formatServer = lib.mkOption {
          type = lib.types.functionTo (lib.types.attrsOf lib.types.anything);
          default = mcpLib.serverAttrs;
          defaultText = lib.literalExpression "server: { inherit (server) command args; } // optional env and settings";
          description = ''
            Turns an `mcp.servers.<name>` definition into the attrs this client
            expects, which is where clients disagree: Claude Code wants
            `type = "stdio"`, Copilot CLI wants `type = "local"`, and the Claude
            app wants no `type` at all.
          '';
        };
      };
    }
  );

  serverType = lib.types.submodule (
    { name, config, ... }:
    {
      options = {
        enable = lib.mkEnableOption "the ${name} MCP server";

        package = lib.mkOption {
          type = lib.types.nullOr lib.types.package;
          default = null;
          description = ''
            Package holding the server. Installed when the server is enabled,
            and where `command` is taken from. Servers that come from another
            module (or aren't a local program at all) leave this null and set
            `command` themselves.
          '';
        };

        exe = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Binary within `package`, when it isn't the package's mainProgram.";
        };

        command = lib.mkOption {
          type = lib.types.str;
          default =
            if config.package == null then
              ""
            else if config.exe == null then
              lib.getExe config.package
            else
              lib.getExe' config.package config.exe;
          defaultText = lib.literalExpression "lib.getExe package";
          description = ''
            Command that starts the server. Must be an absolute path: clients
            launched from a GUI (the Claude app, an editor) don't see the
            home-manager PATH.
          '';
        };

        args = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Arguments passed to `command`.";
        };

        env = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          description = ''
            Environment for the server. These land in the world-readable nix
            store, so keep credentials out of them and point the server at a
            secret file instead.
          '';
        };

        settings = lib.mkOption {
          type = lib.types.attrsOf lib.types.anything;
          default = { };
          example = {
            type = "http";
            url = "https://example.com/mcp";
          };
          description = "Extra keys merged into the server entry, for anything the options above don't cover.";
        };

        clients = lib.mkOption {
          type = lib.types.nullOr (lib.types.listOf (lib.types.enum clientNames));
          default = null;
          example = [
            "claude-code"
            "claude-desktop"
          ];
          description = "Clients to register this server with; null means every enabled client.";
        };
      };
    }
  );

  enabledClients = lib.filterAttrs (_: client: client.enable) cfg.clients;
  enabledServers = lib.filterAttrs (_: server: server.enable) cfg.servers;

  # One update per server, so a client's own additions to an entry survive.
  targets = lib.mapAttrsToList (name: client: {
    inherit name;
    file = client.configFile;
    updates =
      lib.mapAttrsToList
        (server: definition: {
          path = [
            client.key
            server
          ];
          value = client.formatServer definition;
        })
        (
          lib.filterAttrs (_: server: server.clients == null || lib.elem name server.clients) enabledServers
        );
  }) enabledClients;

  wanted = builtins.filter (target: target.updates != [ ]) targets;
in
{
  imports = [ ./servers ];

  options.mcp = {
    clients = lib.mkOption {
      type = lib.types.attrsOf clientType;
      default = { };
      description = "MCP clients whose configuration is managed here.";
    };

    servers = lib.mkOption {
      type = lib.types.attrsOf serverType;
      default = { };
      description = "MCP servers available to the enabled clients.";
    };
  };

  config = {
    # The clients themselves. Defined, not enabled: which ones to write is left
    # to the profile that wants them.
    mcp.clients = {
      claude-code = {
        configFile = "$HOME/.claude.json";
        formatServer = server: { type = "stdio"; } // mcpLib.serverAttrs server;
      };

      # The Claude desktop app, which resolves its config through Electron's
      # userData directory and drops an entry carrying unknown keys.
      claude-desktop = {
        configFile =
          if pkgs.stdenv.hostPlatform.isDarwin then
            "$HOME/Library/Application Support/Claude/claude_desktop_config.json"
          else
            "\${XDG_CONFIG_HOME:-$HOME/.config}/Claude/claude_desktop_config.json";
      };

      copilot = {
        configFile = "\${COPILOT_HOME:-$HOME/.copilot}/mcp-config.json";
        formatServer = server: { type = "local"; } // mcpLib.serverAttrs server;
      };
    };

    assertions = lib.mapAttrsToList (name: server: {
      assertion = server.command != "";
      message = "mcp.servers.${name}: set a command, or a package to take it from.";
    }) enabledServers;

    home.packages = lib.filter (package: package != null) (
      lib.mapAttrsToList (_: server: server.package) enabledServers
    );

    home.activation.mcpServers = lib.mkIf (wanted != [ ]) (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${
          lib.getExe (
            jsonConfig.mkConfigScript {
              name = "mcp-config";
              targets = wanted;
            }
          )
        }
      ''
    );
  };
}
