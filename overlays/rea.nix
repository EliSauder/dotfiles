{
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # REA (Reverse Engineer Anything) CLI + MCP server. Upstream installs via
      #   npx rea-agents setup
      # The npm tarball ships the compiled dist/ and every runtime dependency
      # (bundleDependencies, including prebuilt native addons), so it is
      # installed as-is rather than rebuilt from the TypeScript sources.
      #
      # This is the bare server: it finds analysis tools on PATH or through
      # REA_* settings. modules/programs/rea wraps it with those tools.
      # Register with Claude Code:
      #   claude mcp add --scope user rea -- rea mcp
      rea = final.stdenv.mkDerivation (finalAttrs: {
        pname = "rea";
        version = "7.1.0";

        src = final.fetchurl {
          url = "https://registry.npmjs.org/rea-agents/-/rea-agents-${finalAttrs.version}.tgz";
          hash = "sha256-pd8XwAf9aoUHKjaMm5RPV2mRhZCc3u5pDQuidMvr9Dk=";
        };

        nativeBuildInputs = [
          final.makeWrapper
        ]
        ++ lib.optionals final.stdenv.hostPlatform.isLinux [ final.autoPatchelfHook ];

        buildInputs = lib.optionals final.stdenv.hostPlatform.isLinux [
          final.stdenv.cc.cc.lib
        ];

        dontConfigure = true;
        dontBuild = true;
        # Bundled native addons are prebuilt and signed upstream.
        dontStrip = true;

        installPhase = ''
          runHook preInstall

          pkg=$out/lib/node_modules/rea-agents
          mkdir -p $pkg $out/bin
          cp -r . $pkg

          # Drop prebuilt addons for other platforms (and musl on Linux) so
          # autoPatchelf only sees binaries that can load here.
          find $pkg/node_modules -type d \
            \( -name '*-win32-*' -o -name '*-linux-*-musl' \
            ${
              if final.stdenv.hostPlatform.isDarwin then
                "-o -name '*-linux-*'"
              else
                "-o -name '*-darwin-*'"
            } \) -prune -exec rm -rf {} +
          rm -rf $pkg/native/windows

          for bin in rea rea-agents; do
            makeWrapper ${lib.getExe final.nodejs_24} $out/bin/$bin \
              --add-flags $pkg/scripts/rea.mjs
          done

          runHook postInstall
        '';

        meta = {
          description = "Reverse engineer anything: CLI and MCP server for agent-driven reverse engineering";
          homepage = "https://rea.tools";
          changelog = "https://github.com/morluto/rea/releases/tag/rea-agents-${finalAttrs.version}";
          license = lib.licenses.mit;
          mainProgram = "rea";
          platforms = lib.platforms.darwin ++ lib.platforms.linux;
          sourceProvenance = [
            lib.sourceTypes.fromSource
            lib.sourceTypes.binaryNativeCode
          ];
        };
      });
    })
  ];
}
