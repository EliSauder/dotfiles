# Scrapes D&D Beyond through Playwright, which needs a browser installed once
# with `ddb-mcp-install-browser`.
import ../mk-server.nix {
  name = "dndbeyond";
  package = "ddb-mcp";
}
