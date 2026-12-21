{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:
let
  cfg = config.prog.rea;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  # Not cached on darwin and one tar test fails there (nixos-26.05).
  unblob = pkgs.unblob.overridePythonAttrs (old: {
    disabledTests = (old.disabledTests or [ ]) ++ [
      "test_extractall_ignores_gnu_timestamp_prefix"
    ];
  });

  # REA never installs its analysis tools; it looks for them on PATH or
  # through REA_* settings, and several providers only accept an absolute
  # path. The tools are wired into the wrapper (not home.packages) so GUI-
  # launched MCP clients see them and they don't shadow e.g. Apple's cctools.
  providers = {
    binutils = {
      packages = [ pkgs.binutils-unwrapped ];
      env.REA_OBJDUMP_COMMAND = "${pkgs.binutils-unwrapped}/bin/objdump";
    };
    rizin = {
      packages = [ pkgs.rizin ];
      env.REA_RIZIN_COMMAND = lib.getExe' pkgs.rizin "rizin";
    };
    # REA's GDB sessions are Linux-only.
    gdb = lib.optionalAttrs isLinux {
      packages = [ pkgs.gdb ];
      env.REA_GDB_COMMAND = lib.getExe' pkgs.gdb "gdb";
    };
    # REA requires Ghidra >= 12.2 (nixos-26.05 ships 12.0.x), which in turn
    # needs a full JDK 25+.
    ghidra = {
      packages = [ pkgs-unstable.ghidra ];
      env = {
        GHIDRA_INSTALL_DIR = "${pkgs-unstable.ghidra}/lib/ghidra";
        JAVA_HOME = pkgs-unstable.jdk25.home;
      };
    };
    firmware = {
      packages = [
        pkgs.binwalk
        unblob
        pkgs.dtc
      ];
      env = {
        REA_BINWALK_COMMAND = lib.getExe' pkgs.binwalk "binwalk";
        REA_UNBLOB_COMMAND = lib.getExe' unblob "unblob";
        REA_DTC_PATH = lib.getExe' pkgs.dtc "dtc";
      };
    };
    yara = {
      packages = [ pkgs.yara ];
      env.REA_YARA_COMMAND = lib.getExe' pkgs.yara "yara";
    };
    android = {
      packages = [
        pkgs.apktool
        pkgs.android-tools
      ];
      env = {
        REA_APKTOOL_COMMAND = lib.getExe' pkgs.apktool "apktool";
        REA_ADB_PATH = lib.getExe' pkgs.android-tools "adb";
      };
    };
    dotnet = {
      packages = [ pkgs.ilspycmd ];
      env.REA_ILSPY_CMD_PATH = lib.getExe' pkgs.ilspycmd "ilspycmd";
    };
    # Packet capture, logic-signal and mitmproxy decoding are Linux-only in REA.
    network = lib.optionalAttrs isLinux {
      packages = [
        pkgs.wireshark-cli
        pkgs.sigrok-cli
        pkgs.mitmproxy
      ];
      env = {
        REA_TSHARK_COMMAND = lib.getExe' pkgs.wireshark-cli "tshark";
        REA_CAPINFOS_COMMAND = lib.getExe' pkgs.wireshark-cli "capinfos";
        REA_SIGROK_COMMAND = lib.getExe' pkgs.sigrok-cli "sigrok-cli";
        REA_MITMDUMP_COMMAND = lib.getExe' pkgs.mitmproxy "mitmdump";
      };
    };
    pwntools =
      let
        python = pkgs.python3.withPackages (ps: [
          ps.pwntools
          ps.pyelftools
          ps.unicorn
        ]);
      in
      {
        packages = [ python ];
        env.REA_PWNTOOLS_PYTHON = lib.getExe python;
      };
    # Playwright browser capture; nixpkgs' chromium is Linux-only. On macOS
    # point REA_BROWSER_EXECUTABLE at an installed Chrome via extraEnv.
    browser = lib.optionalAttrs isLinux {
      packages = [ pkgs.chromium ];
      env.REA_BROWSER_EXECUTABLE = lib.getExe pkgs.chromium;
    };
  };

  enabledProviders = lib.filterAttrs (name: _: cfg.providers.${name}) providers;
  toolPackages = lib.concatMap (p: p.packages or [ ]) (lib.attrValues enabledProviders);

  # nixpkgs' prlimit lives in util-linux; REA defaults to /usr/bin/prlimit.
  prlimitEnv = lib.optionalAttrs isLinux (
    lib.genAttrs [
      "REA_TSHARK_PRLIMIT_COMMAND"
      "REA_SIGROK_PRLIMIT_COMMAND"
      "REA_EVM_PRLIMIT_COMMAND"
      "REA_FIRMWARE_PRLIMIT_COMMAND"
      "REA_JAVASCRIPT_PRLIMIT_COMMAND"
    ] (_: lib.getExe' pkgs.util-linux "prlimit")
  );

  env =
    lib.foldl' (acc: p: acc // (p.env or { })) { } (lib.attrValues enabledProviders)
    // prlimitEnv
    // cfg.extraEnv;

  package = pkgs.symlinkJoin {
    inherit (cfg.package) pname version meta;
    paths = [ cfg.package ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # --set-default so a client's own MCP env can still override any setting.
    postBuild = ''
      for bin in rea rea-agents; do
        rm $out/bin/$bin
        makeWrapper ${cfg.package}/bin/$bin $out/bin/$bin \
          --prefix PATH : ${lib.makeBinPath toolPackages} \
          ${lib.concatStringsSep " " (
            lib.mapAttrsToList (k: v: "--set-default ${k} ${lib.escapeShellArg v}") env
          )}
      done
    '';
  };
in
{
  options.prog.rea = {
    enable = lib.mkEnableOption "REA (Reverse Engineer Anything) CLI and MCP server";

    package = lib.mkPackageOption pkgs "rea" { };

    providers = lib.mapAttrs (
      name: _:
      lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Install and wire up the ${name} analysis tools for REA.";
      }
    ) providers;

    extraEnv = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        HOPPER_LAUNCHER_PATH = "/Applications/Hopper Disassembler.app/Contents/MacOS/hopper";
      };
      description = "Extra REA_* / provider settings baked into the rea wrapper.";
    };

    installSkill = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install REA's bundled agent skill into ~/.claude/skills.";
    };

    finalPackage = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = package;
      description = "The rea package wrapped with the enabled analysis tools.";
    };
  };

  config = lib.mkMerge [
    # Declared whether or not the CLI is installed, so `mcp.servers.rea.enable`
    # stands on its own; enabling it installs the wrapped package.
    {
      mcp.servers.rea = {
        package = cfg.finalPackage;
        args = [ "mcp" ];
      };
    }

    (lib.mkIf cfg.enable {
      home.packages = [ cfg.finalPackage ];

      home.file.".claude/skills/reverse-engineer-anything" = lib.mkIf cfg.installSkill {
        source = "${cfg.package}/lib/node_modules/rea-agents/skills/reverse-engineer-anything";
      };
    })
  ];
}
