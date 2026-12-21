{ lib, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      open-pencil-mcp = final.buildNpmPackage {
        pname = "open-pencil-mcp";
        version = "0.18.0";
        src = ./.;
        npmDepsHash = "sha256-38r2bc0Fvu3tKOZyOq+bPJXZVQrH23oepCNLiv65Oms=";
        nodejs = final.nodejs_24;
        dontNpmBuild = true;
        nativeBuildInputs = [ final.makeWrapper ];

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/lib/open-pencil-mcp" "$out/bin"
          cp -R node_modules "$out/lib/open-pencil-mcp/"
          makeWrapper ${lib.getExe final.nodejs_24} "$out/bin/openpencil-mcp" \
            --add-flags "$out/lib/open-pencil-mcp/node_modules/@open-pencil/mcp/dist/stdio.mjs"
          makeWrapper ${lib.getExe final.nodejs_24} "$out/bin/openpencil-mcp-http" \
            --add-flags "$out/lib/open-pencil-mcp/node_modules/@open-pencil/mcp/dist/index.mjs"
          runHook postInstall
        '';

        meta = {
          description = "OpenPencil MCP server";
          homepage = "https://openpencil.dev/developers/mcp-server";
          license = lib.licenses.mit;
          mainProgram = "openpencil-mcp";
          platforms = lib.platforms.linux ++ lib.platforms.darwin;
        };
      };
    })
  ];
}
