{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.prog.bb-clientd;
  cacheHome = config.xdg.cacheHome;
  cacheDirectory = "${cacheHome}/bb_clientd";
  mountDirectory = "${config.home.homeDirectory}/bb_clientd";
  socket = "unix://${cacheDirectory}/grpc";
  configuration = pkgs.writeText "bb_clientd.jsonnet" ''
    local defaults = import '${pkgs.bb-clientd}/share/bb-clientd/bb_clientd_defaults.jsonnet';
    defaults {
      clusters:: {},
      casBlocksSizeBytes:: 60 * 1024 * 1024 * 1024,
      filePoolSizeBytes:: 60 * 1024 * 1024 * 1024,
      mount+: {
        ${lib.optionalString pkgs.stdenv.isLinux "fuse+: { allowOther: false },"}
      },
      outputPathPersistency+: {
        localFileUploadConcurrency: 4,
      },
      // Check completeness before demultiplexing strips the instance prefix;
      // CAS lookups must use the original instance name (e.g. local/projects).
      blobstore+: {
        local underlyingActionCache = super.actionCache,
        actionCache: { completenessChecking: {
          backend: underlyingActionCache,
          maximumTotalTreeSizeBytes: 64 * 1024 * 1024,
        } },
      },
    }
  '';
  cleanup = pkgs.writeShellScript "cleanup-bb-clientd" ''
    set -eu
    export PATH=/run/wrappers/bin:/usr/bin:${lib.makeBinPath [ pkgs.fuse3 ]}:$PATH
    while ${pkgs.util-linux}/bin/findmnt -rn --mountpoint ${lib.escapeShellArg mountDirectory} > /dev/null; do
      fusermount3 -uz ${lib.escapeShellArg mountDirectory}
    done
    ${pkgs.coreutils}/bin/rm -f ${lib.escapeShellArg "${cacheDirectory}/grpc"}
  '';
  start = pkgs.writeShellScript "start-bb-clientd" ''
    set -eu
    umask 077
    export HOME=${lib.escapeShellArg config.home.homeDirectory}
    export XDG_CACHE_HOME=${lib.escapeShellArg cacheHome}
    export OS=${if pkgs.stdenv.isDarwin then "Darwin" else "Linux"}
    ${lib.optionalString pkgs.stdenv.isLinux "${cleanup}"}
    ${pkgs.coreutils}/bin/mkdir -p \
      ${lib.escapeShellArg "${cacheDirectory}/ac/persistent_state"} \
      ${lib.escapeShellArg "${cacheDirectory}/cas/persistent_state"} \
      ${lib.escapeShellArg "${cacheDirectory}/outputs"} \
      ${lib.escapeShellArg mountDirectory}
    exec ${pkgs.bb-clientd}/bin/bb_clientd ${configuration}
  '';
in
{
  options.prog.bb-clientd.enable = lib.mkEnableOption "Buildbarn local Bazel cache and output service";

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.bb-clientd ];

    home.file.".bazelrc".text = ''
      build --disk_cache=
      build --remote_cache=${socket}
      build --remote_instance_name=local/projects
      build --remote_upload_local_results=true
      build --experimental_remote_output_service=${socket}
      build --experimental_remote_output_service_output_path_prefix=${mountDirectory}/outputs
      common --repo_contents_cache=${cacheHome}/bazel/repo-cache
    '';

    systemd.user.services.bb-clientd = lib.mkIf pkgs.stdenv.isLinux {
      Unit = {
        Description = "Buildbarn local Bazel cache and output service";
        Documentation = [ "https://github.com/buildbarn/bb-clientd" ];
      };
      Service = {
        ExecStart = "${start}";
        ExecStopPost = "${cleanup}";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "default.target" ];
    };

    launchd.agents.bb-clientd = lib.mkIf pkgs.stdenv.isDarwin {
      enable = true;
      config = {
        ProgramArguments = [ "${start}" ];
        RunAtLoad = true;
        KeepAlive = true;
        ThrottleInterval = 5;
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/bb-clientd.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/bb-clientd.log";
      };
    };
  };
}
