{
  config,
  lib,
  ...
}: let
  cfg = config.programs.gsr-clip;
in {
  options.programs.gsr-clip = {
    enable = lib.mkEnableOption "gsr-clip system support for promptless gpu-screen-recorder capture";
  };

  config = lib.mkIf cfg.enable {
    programs.gpu-screen-recorder.enable = true;
  };
}
