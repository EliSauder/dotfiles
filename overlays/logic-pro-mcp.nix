{
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # Local MCP server that drives Logic Pro. Upstream installs via
      #   brew install logic-pro-mcp
      # This is the same prebuilt release the formula uses, rather than a source
      # build: macOS ties the Accessibility/Automation grants to the binary's
      # signature, and a local build is only ever ad-hoc signed.
      logic-pro-mcp = final.stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "logic-pro-mcp";
        version = "3.22.1";

        src = final.fetchurl {
          url = "https://github.com/MongLong0214/logic-pro-mcp/releases/download/v${finalAttrs.version}/LogicProMCP-macOS-universal.tar.gz";
          hash = "sha256-ZqlaFdsxskbhlQaObaYYnUTc2h2N0NoQX9NyZhDmleI=";
        };

        sourceRoot = ".";

        dontConfigure = true;
        dontBuild = true;
        # Stripping or patching the binary would invalidate its signature.
        dontFixup = true;

        # The helpers are flattened into one directory, as in the formula; they
        # look for each other as siblings.
        installPhase = ''
          runHook preInstall

          install -Dm755 LogicProMCP -t $out/bin
          mkdir -p $out/share/logic-pro-mcp
          cp docs/SETUP.md Scripts/* $out/share/logic-pro-mcp

          runHook postInstall
        '';

        meta = {
          description = "MCP server for controlling Logic Pro";
          homepage = "https://github.com/MongLong0214/logic-pro-mcp";
          changelog = "https://github.com/MongLong0214/logic-pro-mcp/releases/tag/v${finalAttrs.version}";
          license = lib.licenses.mit;
          mainProgram = "LogicProMCP";
          platforms = lib.platforms.darwin;
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
        };
      });
    })
  ];
}
