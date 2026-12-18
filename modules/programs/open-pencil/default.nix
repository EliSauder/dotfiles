{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.prog.open-pencil;
in
{
  options.prog.open-pencil.enable = lib.mkEnableOption "OpenPencil";

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.open-pencil
      pkgs.open-pencil-mcp
    ];

    home.file.".local/bin/openpencil-mcp-http".source =
      "${pkgs.open-pencil-mcp}/bin/openpencil-mcp-http";

    home.activation.openPencilMcp = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${pkgs.open-pencil-mcp}/bin/open-pencil-configure-mcp \
        ${lib.escapeShellArg "${pkgs.open-pencil-mcp}/bin/openpencil-mcp"} \
        "''${COPILOT_HOME:-$HOME/.copilot}" "$HOME"
    '';
  };
}
