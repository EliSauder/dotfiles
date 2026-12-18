{ ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      bb-clientd = final.buildGoModule {
        pname = "bb-clientd";
        version = "0-unstable-2026-10-05";

        src = final.fetchFromGitHub {
          owner = "buildbarn";
          repo = "bb-clientd";
          # The last dependency update before upstream moved to Go 1.27.
          rev = "223ad8903c20bcf7165e9ee1b5b83d9464c3beb7";
          hash = "sha256-cEjrCWsodwc/wSkdIYAFluL4wCQfjV4sB09sNSJPuk4=";
        };
        vendorHash = "sha256-dsF6ib515+mubs5CcNWMprJ39WUt7TYR3A3utSs2M6Y=";
        subPackages = [ "cmd/bb_clientd" ];

        # Match the runtime dependency patches applied by upstream's MODULE.bazel.
        postConfigure =
          let
            patch =
              path: hash:
              final.fetchurl {
                url = "https://raw.githubusercontent.com/buildbarn/bb-storage/3991d6ebefb4/patches/${path}";
                inherit hash;
              };
          in
          ''
            chmod -R u+w vendor
            patch -p0 -d vendor/google.golang.org/genproto/googleapis/bytestream < ${patch "org_golang_google_genproto_googleapis_bytestream/service-registrar.diff" "sha256-ut2fUzx/nc+aJ3D2iMvvHuMu3F4NNkuMeFlTASfj+ws="}
            patch -p0 -d vendor/golang.org/x/sys < ${patch "org_golang_x_sys/o-search.diff" "sha256-jelQpdIo6ra9fCk6DkYDa6uNyNCw1PXM9DKzr8om/LY="}
            patch -p0 -d vendor/github.com/grpc-ecosystem/go-grpc-prometheus < ${patch "com_github_grpc_ecosystem_go_grpc_prometheus/client-metrics-prevent-handled-twice.diff" "sha256-VWIxDdTRHmXoCWcXuVEh9TGGUg84o0PebBYSY8ezEOI="}
          '';

        nativeBuildInputs = [ final.makeWrapper ];
        postInstall = ''
          install -Dm644 configs/bb_clientd.jsonnet \
            "$out/share/bb-clientd/bb_clientd_defaults.jsonnet"
        ''
        + final.lib.optionalString final.stdenv.isLinux ''
          # Prefer the host's privileged fusermount helper over the store copy.
          wrapProgram "$out/bin/bb_clientd" \
            --prefix PATH : "/run/wrappers/bin:/usr/bin:${final.lib.makeBinPath [ final.fuse3 ]}"
        '';

        meta = {
          description = "Buildbarn client daemon and local Bazel cache";
          homepage = "https://github.com/buildbarn/bb-clientd";
          license = final.lib.licenses.asl20;
          mainProgram = "bb_clientd";
          platforms = final.lib.platforms.linux ++ final.lib.platforms.darwin;
        };
      };
    })
  ];
}
