{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.prog.claude-code;
in
{
  options.prog.claude-code = {
    enable = lib.mkEnableOption "Claude Code";

    package = lib.mkPackageOption pkgs "claude-code" { };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
  };
}
