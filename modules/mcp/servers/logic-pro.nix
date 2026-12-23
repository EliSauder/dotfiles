# Drives Logic Pro, so macOS only. Needs Accessibility and Automation granted
# once by hand; `LogicProMCP --request-permissions` brings up the prompts, and
# `LogicProMCP doctor` reports what is missing. The grants follow the store path,
# so expect to repeat this after an update.
#
# Hand-written rather than an mk-server.nix call: the server finds its helper
# scripts through an environment variable pointing into its own package.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  config.mcp.servers.logic-pro = {
    package = lib.mkDefault pkgs.logic-pro-mcp;
    env.LOGIC_PRO_MCP_SHARE_DIR = lib.mkDefault "${config.mcp.servers.logic-pro.package}/share/logic-pro-mcp";
  };
}
