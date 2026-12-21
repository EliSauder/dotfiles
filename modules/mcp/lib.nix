# Nix side of MCP client configuration.
#
# MCP clients own and rewrite their own config files (Claude Code's
# ~/.claude.json, the Claude app's claude_desktop_config.json, Copilot CLI's
# mcp-config.json), so those files can't be a read-only symlink into the store.
# `mkConfigScript` instead builds the activation script that merges declared
# servers into them: for every target it renders the servers to a JSON file in
# the store and merges that into the live config.
{ lib, pkgs }:
rec {
  # The server shape every client agrees on. `args` is always written because
  # the clients do too; `env` only when there is something to put in it.
  serverAttrs =
    server:
    {
      inherit (server) command args;
    }
    // lib.optionalAttrs (server.env != { }) { inherit (server) env; }
    // server.settings;

  # Merge `servers` into `.<key>` of every target's config file.
  #
  # Only the keys of a declared server are replaced, so settings the client or
  # the user added to it (an `env` the client fills in, a `disabled` flag)
  # survive, as do unrelated servers and the rest of the file. Servers that
  # disappear from the declaration are left in place rather than pruned.
  #
  # targets :: [ { name; configFile; key; servers; } ]
  #   configFile is expanded by the shell during activation, so it can use
  #   $HOME and overrides like ${COPILOT_HOME:-$HOME/.copilot}.
  mkConfigScript =
    {
      name ? "mcp-config",
      targets,
    }:
    let
      merge = ''
        .[$key] = reduce ($declared[0] | to_entries[]) as $server (
          (.[$key] // {});
          .[$server.key] = ((.[$server.key] // {}) + $server.value)
        )
      '';

      stage =
        target:
        let
          servers = pkgs.writeText "${name}-${target.name}-servers.json" (builtins.toJSON target.servers);
        in
        ''
          stage "${target.configFile}" ${servers} ${lib.escapeShellArg target.key}
        '';
    in
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [ pkgs.jq ];
      text = ''
        # Config files hold tokens and local paths; keep anything we create private.
        umask 077

        # shellcheck disable=SC2016  # a jq program, not shell
        merge=${lib.escapeShellArg merge}

        files=()
        staged=()
        cleanup() {
          if [ ''${#staged[@]} -gt 0 ]; then
            rm -f -- "''${staged[@]}"
          fi
        }
        trap cleanup EXIT

        stage() {
          local file="$1" servers="$2" key="$3" dir tmp
          dir="$(dirname -- "$file")"
          mkdir -p -- "$dir"
          tmp="$(mktemp -- "$dir/.${name}.XXXXXXXX")"
          files+=("$file")
          staged+=("$tmp")
          if [ -e "$file" ]; then
            if [ ! -f "$file" ]; then
              echo "${name}: $file is not a regular file" >&2
              exit 1
            fi
            # Clone the mode the client picked, then overwrite the contents.
            cp -p -- "$file" "$tmp"
            jq --arg key "$key" --slurpfile declared "$servers" "$merge" -- "$file" >"$tmp"
          else
            printf '{}' | jq --arg key "$key" --slurpfile declared "$servers" "$merge" >"$tmp"
          fi
        }

        ${lib.concatMapStrings stage targets}
        # Every config parsed, so nothing is half-written if one of them is broken.
        for i in "''${!files[@]}"; do
          if cmp -s -- "''${staged[$i]}" "''${files[$i]}"; then
            continue
          fi
          mv -f -- "''${staged[$i]}" "''${files[$i]}"
          echo "${name}: updated ''${files[$i]}"
        done
      '';
    };
}
