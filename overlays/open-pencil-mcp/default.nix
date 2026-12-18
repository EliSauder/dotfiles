{ lib, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      open-pencil-mcp = final.buildNpmPackage {
        pname = "open-pencil-mcp";
        version = "0.18.0";
        src = ./.;
        npmDepsHash = "sha256-iGvHeCNt1YwN3YSFGkAaA6l8Qz8Ns1/NzoQwtcSN1WA=";
        nodejs = final.nodejs_24;
        dontNpmBuild = true;
        nativeBuildInputs = [ final.makeWrapper ];

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/lib/open-pencil-mcp" "$out/bin"
          cp -R node_modules configure.mjs "$out/lib/open-pencil-mcp/"
          makeWrapper ${lib.getExe final.nodejs_24} "$out/bin/openpencil-mcp" \
            --add-flags "$out/lib/open-pencil-mcp/node_modules/@open-pencil/mcp/dist/stdio.mjs"
          makeWrapper ${lib.getExe final.nodejs_24} "$out/bin/openpencil-mcp-http" \
            --add-flags "$out/lib/open-pencil-mcp/node_modules/@open-pencil/mcp/dist/index.mjs"
          makeWrapper ${lib.getExe final.nodejs_24} "$out/bin/open-pencil-configure-mcp" \
            --add-flags "$out/lib/open-pencil-mcp/configure.mjs"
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
