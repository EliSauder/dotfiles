{ config, ... }:
{
  imports = [
    ./bb-clientd.nix
    ./impl.nix
    ./qutebrowser-dev.nix
    ./catppuccin-startpage
    ./gst-plugin-spotify.nix
    ./dbeaver-with-drivers.nix
    ./waybar_now_playing.nix
    ./fonts
    ./nur.nix
    ./tmux-harpoon.nix
    ./rust-overlay.nix
    ./omnisharp
    ./easy-dotnet-server.nix
    ./nixgl.nix
    ./ddb-mcp.nix
    ./dnd-oracle.nix
    ./logic-pro-mcp.nix
    ./mcp-musescore.nix
    ./obsidian-mcp.nix
    ./claude-code.nix
    ./rea.nix
    ./open-pencil.nix
    ./open-pencil-mcp
  ];
}
