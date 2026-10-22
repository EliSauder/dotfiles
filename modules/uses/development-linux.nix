{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.module.development-linux;
in
{
  options.module = {
    development-linux.enable = lib.mkEnableOption "Enable development module";
  };

  config = lib.mkIf cfg.enable {
    home.file = {
      ".bazelrc" = {
        enable = true;
        text = ''
          build --disk_cache=~/.cache/bazel/disk-cache
          common --repo_contents_cache=~/.cache/bazel/repo-cache
        '';
      };
    };
    home.packages = [
      #pkgs.mqtt-explorer
      pkgs.inotify-info
    ];
  };
}
