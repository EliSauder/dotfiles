{
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      # nixpkgs wraps claude with CLAUDE_CODE_CERT_STORE=system, which fails
      # TLS verification for every Anthropic host on macOS here
      # ("unable to get local issuer certificate"). The bundled store works.
      # Re-wrap so GUI-launched callers (e.g. Obsidian/Claudian) get it too;
      # --set-default still lets the environment override it.
      claude-code = final.symlinkJoin {
        inherit (prev.claude-code) pname version meta;
        paths = [ prev.claude-code ];
        nativeBuildInputs = [ final.makeWrapper ];
        postBuild = ''
          rm $out/bin/claude
          makeWrapper ${prev.claude-code}/bin/claude $out/bin/claude \
            --set-default CLAUDE_CODE_CERT_STORE bundled
        '';
      };
    })
  ];
}
