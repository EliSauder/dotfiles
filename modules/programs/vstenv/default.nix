{
  config,
  inputs,
  lib,
  ...
}:
let
  cfg = config.prog.vstenv;
in
{
  options.prog = {
    vstenv.enable = lib.mkEnableOption "Enable vstenv, Windows music software (x86_64 NixOS only)";
  };

  config = lib.mkIf cfg.enable {
    # The system side (ntsync, udev rules, PipeWire) is in the system repository.
    # vstenv-fhs has to stay on PATH: the sign-in handlers call it by name.
    home.packages = [
      inputs.vstenv.packages.x86_64-linux.default
    ];
  };
}
