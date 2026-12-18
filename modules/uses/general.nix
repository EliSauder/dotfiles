{
  config,
  pkgs,
  lib,
  ...
}:
let
  isLinux = pkgs.stdenv.isLinux;
  cfg = config.module.general;
in
{
  imports = [
    ../programs
    ../ui
    ./general-darwin.nix
    ./general-linux.nix
  ];

  options.module = {
    general.enable = lib.mkEnableOption "Enable development module";
    general.username = lib.mkOption {
      default = "emarusawa";
    };
    general.commandPrefix = lib.mkOption {
      default = "";
    };
    general.uses = lib.mkOption {
      default = [ ];
    };
  };

  config = lib.mkIf cfg.enable {
    module.general-linux.enable = pkgs.stdenv.isLinux;
    module.general-darwin.enable = pkgs.stdenv.isDarwin;

    prog.kicad.enable = true;

    prog.inkscape.enable = true;
    prog.open-pencil.enable = true;
    prog.libreoffice = {
      enable = true;
      commandPrefix = cfg.commandPrefix;
    };

    prog.firefox = {
      enable = true;
      setdefault = false;
    };

    prog.onepassword = {
      enable = true;
      gitIntegration =
        if !isLinux && (builtins.elem "personal" cfg.uses) && (builtins.elem "development" cfg.uses) then
          true
        else
          false;
      sshIntegration =
        if !isLinux && (builtins.elem "personal" cfg.uses) && (builtins.elem "development" cfg.uses) then
          true
        else
          false;
      username = cfg.username;
    };
    home.packages = [
      pkgs.nix-tree
      pkgs.tree
    ];
  };
}
