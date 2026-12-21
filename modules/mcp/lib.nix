# Nix side of MCP client configuration; the merging itself is the shared
# modules/lib/json-config.nix.
{ lib, pkgs }:
{
  # The server shape every client agrees on. `args` is always written because
  # the clients do too; `env` only when there is something to put in it.
  serverAttrs =
    server:
    {
      inherit (server) command args;
    }
    // lib.optionalAttrs (server.env != { }) { inherit (server) env; }
    // server.settings;
}
