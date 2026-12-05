{
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # D&D 5e SRD MCP server (offline, bundled SQLite data). Upstream installs via
      #   npx -y dnd-oracle
      # Register with Claude Code:
      #   claude mcp add dnd-oracle dnd-oracle
      dnd-oracle = final.buildNpmPackage rec {
        pname = "dnd-oracle";
        version = "0.2.4-unstable-2026-09-14";

        src = final.fetchFromGitHub {
          owner = "gregario";
          repo = "dnd-oracle";
          rev = "a97d741446704d374228a83de750ebf8c6830e56";
          hash = "sha256-xUXCnQL+juNGmGWwKxLoCrbTUN1xVfi2Mo2RPLITsV4=";
        };

        npmDepsHash = "sha256-Jtun2Mlj2dNzeyf+64nhx6+hg7H6XYHu0rZ51Rm0PbE=";

        # better-sqlite3 is a native addon built with node-gyp.
        nativeBuildInputs = [
          final.python3
          final.makeWrapper
        ];

        # The server opens dnd.sqlite next to its own JS (read-only in the
        # store) and writes to it (WAL pragma + schema init), with no way to
        # relocate it. Add a DND_ORACLE_DATA override.
        postPatch = ''
          substituteInPlace src/data/db.ts \
            --replace-fail "const dir = dataDir ?? __dirname;" \
                           "const dir = dataDir ?? process.env.DND_ORACLE_DATA ?? __dirname;"
        '';

        # Keep a writable copy of the bundled SRD database in the user's data
        # dir, refreshed whenever this package's store path changes.
        postInstall = ''
          wrapProgram $out/bin/dnd-oracle \
            --run 'DND_ORACLE_DATA="''${XDG_DATA_HOME:-$HOME/.local/share}/dnd-oracle"' \
            --run 'if [ "$(cat "$DND_ORACLE_DATA/.source" 2>/dev/null)" != "'"$out"'" ]; then
              mkdir -p "$DND_ORACLE_DATA"
              rm -f "$DND_ORACLE_DATA"/dnd.sqlite*
              install -m 644 "'"$out"'/lib/node_modules/dnd-oracle/dist/data/dnd.sqlite" "$DND_ORACLE_DATA/dnd.sqlite"
              printf %s "'"$out"'" > "$DND_ORACLE_DATA/.source"
            fi' \
            --run 'export DND_ORACLE_DATA'
        '';

        meta = {
          description = "D&D 5e SRD MCP server";
          homepage = "https://github.com/gregario/dnd-oracle";
          license = lib.licenses.mit;
          mainProgram = "dnd-oracle";
          platforms = lib.platforms.unix;
        };
      };
    })
  ];
}
