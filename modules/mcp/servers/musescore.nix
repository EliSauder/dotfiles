# Edits the scores open in MuseScore (4.7 or newer), through a plugin that is
# installed and switched on here as well. MuseScore reads plugins at startup, so
# restart it after a change; then each window is connected by hand, with
# "Start bridge" on its MCP tab.
#
# Hand-written rather than an mk-server.nix call, for the plugin and for the path
# to MuseScore, which the server only finds by itself on Windows and on PATH.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  server = config.mcp.servers.musescore;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  dataDir =
    if isDarwin then
      "$HOME/Library/Application Support/MuseScore/MuseScore4"
    else
      "\${XDG_DATA_HOME:-$HOME/.local/share}/MuseScore/MuseScore4";

  # When MuseScore runs each of the two: the bridge from the Plugins menu, and
  # the hook that shows its panel whenever a score opens.
  execPoints = {
    "musescore://extensions/v1/musescore-mcp-multi.qml" = "manually";
    "action://extensions/mcp-autostart" = "onpost_project_opened";
  };

  installPlugin = pkgs.writeShellApplication {
    name = "musescore-mcp-plugin";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      source=${server.package}/share/mcp-musescore
      plugins="$HOME/Documents/MuseScore4/Plugins"
      extensions="${dataDir}/extensions"
      config="$extensions/config.json"

      # Copied rather than linked: MuseScore caches compiled QML by modification
      # time, which is the same for everything in the store.
      copy() {
        mkdir -p -- "$2" || return
        for file in "$1"/*; do
          target="$2/$(basename -- "$file")"
          cmp -s -- "$file" "$target" || install -m 644 -- "$file" "$target" || return
        done
      }

      # macOS can keep the terminal out of ~/Documents; that shouldn't take the
      # rest of the activation down with it.
      if ! copy "$source/plugin" "$plugins"; then
        echo "musescore-mcp: could not write to $plugins; allow this terminal to access Documents and switch again" >&2
        exit 0
      fi
      copy "$source/extension" "$extensions/mcp-autostart"

      # MuseScore owns this file and lists every other plugin in it too, so only
      # these two entries are touched.
      current='[]'
      if [ -s "$config" ]; then
        current="$(cat -- "$config")"
      fi
      updated="$(jq --argjson points ${lib.escapeShellArg (builtins.toJSON execPoints)} '
        reduce ($points | to_entries[]) as $point (.;
          if any(.[]; .uri == $point.key) then . else . + [{ uri: $point.key, actions: [] }] end
          | map(
              if .uri == $point.key then
                .actions = [.actions[] | select(.code != "main")] + [{ code: "main", exec_point: $point.value }]
              else . end
            )
        )
      ' <<<"$current")"
      if [ "$(jq -S . <<<"$current")" != "$(jq -S . <<<"$updated")" ]; then
        tmp="$(mktemp -- "$extensions/.config.XXXXXXXX")"
        printf '%s\n' "$updated" >"$tmp"
        chmod 644 "$tmp"
        mv -f -- "$tmp" "$config"
        echo "musescore-mcp: updated $config"
      fi
    '';
  };
in
{
  config = {
    mcp.servers.musescore = {
      package = lib.mkDefault pkgs.mcp-musescore;
      env = lib.mkIf isDarwin {
        MUSESCORE_EXECUTABLE = lib.mkDefault "/Applications/MuseScore 4.app/Contents/MacOS/mscore";
      };
    };

    home.activation = lib.mkIf server.enable {
      musescoreMcpPlugin = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${lib.getExe installPlugin}
      '';
    };
  };
}
