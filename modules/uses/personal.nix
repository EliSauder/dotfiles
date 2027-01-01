{
  config,
  pkgs,
  pkgs-unstable,
  lib,
  ...
}:
let
  cfg = config.module.personal;
in
{
  imports = [
    ../programs
    ../ui
    ./personal-obsidian.nix
  ];

  options.module = {
    personal.enable = lib.mkEnableOption "Enable personal module";
    personal.commandPrefix = lib.mkOption {
      default = "";
    };
  };

  config = lib.mkIf cfg.enable {
    prog.reaper.enable = true;
    prog.vstenv.enable = pkgs.stdenv.hostPlatform.isLinux;
    prog.discord.enable = true;
    prog.rea.enable = true;
    prog.syncthing.enable = true;
    home.packages = [
      pkgs.prismlauncher
      pkgs.qbittorrent
    ];

    prog.claude-code.enable = true;

    mcp = {
      clients = {
        claude-code.enable = true;
        # The Claude desktop app; only ever installed on the macs.
        claude-desktop.enable = pkgs.stdenv.hostPlatform.isDarwin;
      };

      servers = {
        rea.enable = true;
        open-pencil.enable = true;
        dndbeyond.enable = true;
        dnd-oracle.enable = true;
        obsidian.enable = true;
        # Logic Pro only exists on the macs.
        logic-pro.enable = pkgs.stdenv.hostPlatform.isDarwin;
        # MuseScore is only installed on the macs, outside of nix.
        musescore.enable = pkgs.stdenv.hostPlatform.isDarwin;
      };
    };

    prog.mopidy = {
      enableDiscordRpc = true;
    };

    # The vault itself, its settings and its plugin lists: personal-obsidian.nix.
    prog.obsidian.enable = true;

    prog.rmpc.enable = true;
    prog.ncmpcpp.enable = true;
    prog.vimpc.enable = true;
    prog.mpc.enable = true;
    prog.mopidy = {
      enable = true;
      commandPrefix = cfg.commandPrefix;
    };
  };
}
