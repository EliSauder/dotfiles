{
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # D&D Beyond MCP server. Upstream installs via
      #   npm install -g "https://github.com/ddb-mcp/ddb-mcp/archive/refs/heads/main.tar.gz"
      # and ships no `bin`, so we add a `ddb-mcp` wrapper around dist/index.js.
      #
      # Playwright needs a Chromium matching its own version (1.58.x per the
      # upstream lockfile), which nixpkgs' playwright-driver may not match, so
      # the browser is installed into Playwright's normal cache with the
      # bundled CLI instead:
      #   ddb-mcp-install-browser
      # Register with Claude Code:
      #   claude mcp add dndbeyond ddb-mcp
      ddb-mcp = final.buildNpmPackage rec {
        pname = "ddb-mcp";
        version = "1.0.2-unstable-2026-02-22";

        src = final.fetchFromGitHub {
          owner = "ddb-mcp";
          repo = "ddb-mcp";
          rev = "f0925a5c520d13152a6ac9ff75fec20469940f3e";
          hash = "sha256-uawudox+AayZi9gn0hBPPBLJofEtmWUbqx9nuJAlmgI=";
        };

        npmDepsHash = "sha256-aWDAAltsnpQyRI+6hRJstS5p9HYcvIrhAF/YBbV8CpI=";

        # dist/ is committed upstream; skip the tsc build.
        dontNpmBuild = true;
        npmFlags = [ "--omit=dev" ];

        env.PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";

        nativeBuildInputs = [ final.makeWrapper ];

        postInstall = ''
          makeWrapper ${final.nodejs}/bin/node $out/bin/ddb-mcp \
            --add-flags "$out/lib/node_modules/ddb-mcp/dist/index.js"

          makeWrapper ${final.nodejs}/bin/node $out/bin/ddb-mcp-install-browser \
            --add-flags "$out/lib/node_modules/ddb-mcp/node_modules/playwright/cli.js install chromium"
        '';

        meta = {
          description = "D&D Beyond MCP server";
          homepage = "https://github.com/ddb-mcp/ddb-mcp";
          mainProgram = "ddb-mcp";
          platforms = lib.platforms.unix;
        };
      };
    })
  ];
}
