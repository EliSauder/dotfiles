{
  inputs,
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # MCP server for MuseScore, plus the MuseScore plugin it talks to. Upstream
      # runs from a checkout:
      #   uv run --directory <checkout> server.py
      # The Python environment is built from upstream's uv.lock, because the
      # FastMCP 4 it needs isn't in nixpkgs.
      mcp-musescore =
        let
          # Past v0.4.0, whose MuseScore panel is only labelled in Chinese.
          rev = "09253df5114a1b154b76d8ab00a1fe9e974a67f5";

          # Fetched during evaluation rather than by a derivation: uv.lock has to
          # be readable before anything is built.
          src = builtins.fetchTarball {
            url = "https://github.com/ghchen99/mcp-musescore/archive/${rev}.tar.gz";
            sha256 = "sha256-yYFqeivNaVFBHP60i/dUK2xZ0m5UpAEOs5KODSctD9w=";
          };

          workspace = inputs.uv2nix.lib.workspace.loadWorkspace { workspaceRoot = src; };

          pythonSet =
            (final.callPackage inputs.pyproject-nix.build.packages {
              python = final.python313;
            }).overrideScope
              (workspace.mkPyprojectOverlay { sourcePreference = "wheel"; });

          # The project itself is a folder of scripts, not an installable
          # package, so only its dependencies go into the environment.
          env = pythonSet.mkVirtualEnv "mcp-musescore-env" (
            lib.genAttrs [
              "fastmcp"
              "pillow"
              "pydantic"
              "pypdfium2"
              "websockets"
            ] (_: [ ])
          );
        in
        final.stdenvNoCC.mkDerivation {
          pname = "mcp-musescore";
          version = "0.4.0-unstable-2026-12-20";
          inherit src;

          nativeBuildInputs = [ final.makeWrapper ];

          # Logs and generated scores go next to the code by default, which is
          # read-only here. ~/.mcp-musescore already holds upstream's backups.
          postPatch = ''
            substituteInPlace src/client/multi_client.py \
              --replace-fail 'ROOT / ".runtime"' 'Path.home() / ".mcp-musescore" / "runtime"' \
              --replace-fail 'runtime.mkdir(exist_ok=True)' 'runtime.mkdir(parents=True, exist_ok=True)'
            substituteInPlace src/files/creation.py \
              --replace-fail 'ROOT / ".runtime"' 'Path.home() / ".mcp-musescore" / "runtime"'
          '';

          dontConfigure = true;
          dontBuild = true;

          # The plugin's file name is part of the action the autostart extension
          # calls, so it has to be installed as musescore-mcp-multi.qml.
          installPhase = ''
            runHook preInstall

            app=$out/lib/mcp-musescore
            mkdir -p $app
            cp -r server.py src $app

            share=$out/share/mcp-musescore
            install -Dm644 musescore-mcp-websocket.qml $share/plugin/musescore-mcp-multi.qml
            install -Dm644 mcp-dock-panel.qml MuseScoreBridgeState.js -t $share/plugin
            install -Dm644 autostart/manifest.json autostart/main.js -t $share/extension

            makeWrapper ${env}/bin/python $out/bin/mcp-musescore \
              --add-flags $app/server.py

            runHook postInstall
          '';

          passthru = { inherit env; };

          meta = {
            description = "MCP server for reading and editing scores open in MuseScore";
            homepage = "https://github.com/ghchen99/mcp-musescore";
            license = lib.licenses.mit;
            mainProgram = "mcp-musescore";
            platforms = lib.platforms.unix;
          };
        };
    })
  ];
}
