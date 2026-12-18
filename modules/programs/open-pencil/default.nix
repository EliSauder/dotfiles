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
  };
}
