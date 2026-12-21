{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  cfg = config.modules;
in
{
  imports = [
    ./mcp
    ./uses
    ./platforms
    ./sops.nix
  ];

  options.modules = {
    enable = lib.mkEnableOption "Enable development module";
    uses = lib.mkOption {
      default = [ ];
    };
    username = lib.mkOption {
      default = "emarusawa";
    };
    commandPrefix = lib.mkOption {
      default = "";
    };
  };

  config =
    let
      # This value determines the Home Manager release that your configuration is
      # compatible with. This helps avoid breakage when a new Home Manager release
      # introduces backwards incompatible changes.
      #
      # You should not change this value, even if you update Home Manager. If you do
      # want to update the value, then make sure to first check the Home Manager
      # release notes.
      stateVersion = "24.05"; # Please read the comment before changing.
    in
    {
      home.stateVersion = stateVersion; # Please read the comment before changing.
    }
    // (lib.mkIf cfg.enable {
      # catppuccin.cache.enable adds nix.settings, so HM now generates nix.conf and needs nix.package
      nix.package = pkgs.nix;
      nix.settings =
        let
          caches = [
            "https://ghostty.cachix.org"
            "https://hyprland.cachix.org"
            "https://nix-community.cachix.org"
            "https://nix-gaming.cachix.org"
            "https://cache.nixos.org"
          ];
        in
        {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          trusted-users = [
            "esauder"
            "emarusawa"
          ];
          substituters = caches;
          trusted-substituters = caches;
          trusted-public-keys = [
            "ghostty.cachix.org-1:QB389yTa6gTyneehvqG58y0WnHjQOqgnA+wBnpWWxns="
            "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          ];
        };

      programs.fish.functions.homeupdate = "cd ${config.home.homeDirectory}/.dotfiles && nix flake update && git add flake.lock && git commit -m 'chore: update flake.lock' && git push";

      programs.home-manager.enable = true;

      home.stateVersion = stateVersion;

      nix.gc = {
        automatic = true;
        dates = "weekly";
      };

      module.general = {
        enable = true;
        username = cfg.username;
        commandPrefix = cfg.commandPrefix;
        uses = cfg.uses;
      };

      module.work = lib.mkIf (builtins.elem "work" cfg.uses) {
        enable = true;
      };

      module.personal = lib.mkIf (builtins.elem "personal" cfg.uses) {
        enable = true;
        commandPrefix = cfg.commandPrefix;
      };

      module.development = lib.mkIf (builtins.elem "development" cfg.uses) {
        enable = true;
        enableDotnet7 = if (builtins.elem "work" cfg.uses) then true else false;
      };
    });
}
