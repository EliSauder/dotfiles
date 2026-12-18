{
  config,
  pkgs,
  pkgs-unstable,
  lib,
  ...
}:
let
  cfg = config.prog.kicad;
  isDarwin = pkgs.stdenv.isDarwin;
in
{
  options.prog = {
    kicad.enable = lib.mkEnableOption "Enable kicad";
  };

  config = lib.mkIf (cfg.enable && !isDarwin) {
    home.packages = [
      pkgs.kicad
      #pkgs.kicadAddons.kikit
      #pkgs.kicadAddons.kikit-library
    ];
  };
}
