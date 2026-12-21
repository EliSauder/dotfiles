# Declare a packaged MCP server, the way nixvim's mkNeovimPlugin declares a
# plugin: everything these have in common - the package, the command taken from
# it, the enable flag and the client fan-out - comes from the `mcp.servers`
# submodule, so a server is its package plus whatever is unusual about it.
#
#   # modules/mcp/servers/dnd-oracle.nix
#   import ../mk-server.nix {
#     name = "dnd-oracle";
#     package = "dnd-oracle";
#   }
#
# The server is only declared here, never enabled; `mcp.servers.<name>.enable`
# is left to the profile that wants it. A server that also needs files,
# activation or a wrapper declares `mcp.servers.<name>` from its own module
# instead (see rea).
{
  # Name the server is registered under with every client.
  name,
  # Package attribute in pkgs holding the server.
  package,
  # Binary within the package, when it isn't the package's mainProgram.
  exe ? null,
  args ? [ ],
  env ? { },
  settings ? { },
  # Clients to register with; null means every enabled client.
  clients ? null,
  # Anything else the server needs, merged in when it is enabled.
  extraConfig ? { },
}:
{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkMerge [
    {
      # Defaults, so a profile can retarget or re-arm any of them.
      mcp.servers.${name} = lib.mapAttrs (_: lib.mkDefault) {
        package = pkgs.${package};
        inherit
          exe
          args
          env
          settings
          clients
          ;
      };
    }
    (lib.mkIf config.mcp.servers.${name}.enable extraConfig)
  ];
}
