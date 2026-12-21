# Hand-written rather than an mk-server.nix call: the server allowlists every
# vault on its command line, so the args come from `prog.obsidian.vaults`.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  vaults = lib.mapAttrs (_: vault: vault.path) config.prog.obsidian.vaults;
in
{
  config = {
    mcp.servers.obsidian = {
      package = lib.mkDefault pkgs.obsidian-mcp;
      args = lib.mkDefault (
        [ "serve" ]
        ++ lib.concatLists (
          lib.mapAttrsToList (id: path: [
            "--vault"
            "${id}=${path}"
          ]) vaults
        )
      );
    };

    assertions = [
      {
        assertion = config.mcp.servers.obsidian.enable -> vaults != { };
        message = "mcp.servers.obsidian: set prog.obsidian.vaults; the server allowlists vaults at startup and refuses to run without one.";
      }
    ];
  };
}
