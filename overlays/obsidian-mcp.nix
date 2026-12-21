{
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # Local MCP server for Obsidian vaults, working straight off the markdown
      # files (Obsidian itself doesn't have to be running). Upstream runs via
      #   npx -y obsidian-mcp@2 serve --vault <id>=<absolute path>
      # Every vault is allowlisted on the command line, needs an absolute path,
      # and must already contain an .obsidian directory.
      obsidian-mcp = final.buildNpmPackage rec {
        pname = "obsidian-mcp";
        version = "2.0.1";

        src = final.fetchFromGitHub {
          owner = "StevenStavrakis";
          repo = "obsidian-mcp";
          rev = "v${version}";
          hash = "sha256-n8EcM/pIZaoTs/0Qk45ghJ/Bp4NUzCuYIe/fizq4bbE=";
        };

        npmDepsHash = "sha256-6Ejwn3g97zoWI4WeH+pGlfYaZLyBdjvYfT97MwW1b88=";

        # Needs node >= 22; nixpkgs' default is older than that here.
        nodejs = final.nodejs_24;

        meta = {
          description = "MCP server for reading and editing Obsidian vaults";
          homepage = "https://github.com/StevenStavrakis/obsidian-mcp";
          license = lib.licenses.mit;
          mainProgram = "obsidian-mcp";
          platforms = lib.platforms.unix;
        };
      };
    })
  ];
}
