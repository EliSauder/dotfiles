{ lib, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      open-pencil =
        let
          version = "0.18.0";
          releases = {
            x86_64-linux = {
              name = "OpenPencil_${version}_amd64.deb";
              hash = "sha256-wrJPDGkPm3/bfYYZ4cNItNmMNDkqX7F28Brkgenwd9o=";
            };
            x86_64-darwin = {
              name = "OpenPencil_x64.app.tar.gz";
              hash = "sha256-UixfFP0RQwFYb4KIH0gAqztDUw4HAaBKBbrP5xBYFrQ=";
            };
            aarch64-darwin = {
              name = "OpenPencil_aarch64.app.tar.gz";
              hash = "sha256-Qx6NUow/PfQkfI2h5EDRuHbJDIpaobMANVbQDIj21xA=";
            };
          };
          release = releases.${final.stdenv.hostPlatform.system};
        in
        final.stdenv.mkDerivation {
          pname = "open-pencil";
          inherit version;

          src = final.fetchurl {
            url = "https://github.com/open-pencil/open-pencil/releases/download/v${version}/${release.name}";
            inherit (release) hash;
          };

          nativeBuildInputs = lib.optionals final.stdenv.isLinux [
            final.autoPatchelfHook
            final.dpkg
            final.wrapGAppsHook3
          ];
          buildInputs = lib.optionals final.stdenv.isLinux [
            final.cairo
            final.dbus
            final.fontconfig
            final.gdk-pixbuf
            final.glib
            final.gtk3
            final.libsoup_3
            final.stdenv.cc.cc.lib
            final.webkitgtk_4_1
          ];

          dontUnpack = final.stdenv.isLinux;
          dontBuild = true;
          dontStrip = true;

          installPhase =
            if final.stdenv.isDarwin then
              ''
                runHook preInstall
                mkdir -p "$out/Applications/OpenPencil.app"
                cp -R . "$out/Applications/OpenPencil.app"
                runHook postInstall
              ''
            else
              ''
                runHook preInstall
                dpkg-deb -x "$src" extracted
                mkdir -p "$out"
                cp -R extracted/usr/. "$out/"
                runHook postInstall
              '';

          meta = {
            description = "Open-source design editor";
            homepage = "https://openpencil.dev";
            license = lib.licenses.mit;
            platforms = [
              "x86_64-linux"
              "x86_64-darwin"
              "aarch64-darwin"
            ];
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          }
          // lib.optionalAttrs final.stdenv.isLinux {
            mainProgram = "OpenPencil";
          };
        };
    })
  ];
}
