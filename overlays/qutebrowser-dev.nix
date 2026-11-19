{
  config,
  pkgs,
  lib,
  ...
}:
{
  nixpkgs.overlays = [
    (final: prev: {
      qutebrowser-dev = prev.qutebrowser.overrideAttrs (oldAttrs: {
        src = pkgs.fetchgit {
          url = "https://github.com/coderkun/qutebrowser.git";
          rev = "ab64eb17678305e5234a7cc0e18e1dff8508cfa3";
          branchName = "issue-8533-fido2-user-verification";
          sha256 = "sha256-51bzrrpUwoMeVCumJkCUIgBuoIkQxIj6cifcUP8KJqU=";
          #sha256 = lib.fakeHash;
        };
      });
    })
  ];
}
