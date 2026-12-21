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
    home.packages = [ pkgs.open-pencil ];

    # The MCP server itself is `mcp.servers.open-pencil`; this is the HTTP
    # transport the app talks to.
    home.file.".local/bin/openpencil-mcp-http".source =
      "${pkgs.open-pencil-mcp}/bin/openpencil-mcp-http";
  };
}
