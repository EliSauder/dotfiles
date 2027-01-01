{
  description = "Windows music software on Linux through VST Environment";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    vstenv-src = { url = "github:dguedry/vstenv/v0.1.349"; flake = false; };
  };
  outputs = { self, nixpkgs, vstenv-src }:
    let
      # The only one that works: vstenv downloads prebuilt x86_64 Wine and
      # yabridge, and the plugins are x86_64 too.
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      version = "0.1.349";
      app = pkgs.python3Packages.buildPythonApplication {
        pname = "vstenv-unwrapped";
        inherit version;
        pyproject = true;
        src = vstenv-src;
        build-system = [ pkgs.python3Packages.setuptools ];
        dependencies = with pkgs.python3Packages; [ olefile pygobject3 ];
        nativeBuildInputs = [ pkgs.wrapGAppsHook4 pkgs.gobject-introspection ];
        buildInputs = [ pkgs.gtk4 pkgs.libadwaita ];
        postPatch = ''
          substituteInPlace vstenv/urlschemes.py \
            --replace-fail 'exec {cmd} "$1"' 'exec vstenv-fhs {cmd} "$1"'
        '';
        dontWrapGApps = true;
        preFixup = ''
          makeWrapperArgs+=("''${gappsWrapperArgs[@]}")
        '';
        postInstall = ''
          install -Dm644 data/io.github.dguedry.vstenv.desktop -t $out/share/applications
          install -Dm644 data/io.github.dguedry.vstenv.svg -t $out/share/icons/hicolor/scalable/apps
          install -Dm644 data/io.github.dguedry.vstenv.metainfo.xml -t $out/share/metainfo
        '';
        doCheck = false;
      };
      fhs = pkgs.buildFHSEnv {
        name = "vstenv-fhs";
        targetPkgs = p: [ app ] ++ (with p; [
          _7zz cabextract curl desktop-file-utils fontconfig glib libnotify
          procps python3 rsync vulkan-tools which xdg-utils
          libx11 libxcomposite libxcursor libxext libxfixes libxi libxinerama
          libxkbcommon libxrandr libxrender libxxf86vm libxcb
          libGL libglvnd vulkan-loader wayland libdrm libgbm
          freetype
          alsa-lib alsa-plugins libpulseaudio pipewire pipewire.jack
          cups dbus gnutls krb5 libpcap libusb1 libunwind ocl-icd
          pcsclite SDL2 stdenv.cc.cc.lib udev zlib
          gst_all_1.gstreamer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good
        ]);
        runScript = pkgs.writeShellScript "vstenv-fhs-run" ''exec "$@"'';
        dieWithParent = false;
      };
      wrap = name: pkgs.writeShellScriptBin name
        ''exec ${fhs}/bin/vstenv-fhs ${app}/bin/${name} "$@"'';
      vstenv = pkgs.symlinkJoin {
        name = "vstenv-${version}";
        paths = [ (wrap "vstenv") (wrap "vstenv-gui") fhs ];
        postBuild = ''
          mkdir -p $out/share
          ln -s ${app}/share/applications ${app}/share/icons ${app}/share/metainfo $out/share/
        '';
        meta.mainProgram = "vstenv-gui";
      };
    in
    { packages.${system}.default = vstenv; };
}
