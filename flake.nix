{
  description = "Instant replay clip saver using gpu-screen-recorder and notify-send";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      gsr-clip = pkgs.callPackage ./package.nix { };
    in
    {
      packages.${system} = {
        inherit gsr-clip;
        default = gsr-clip;
      };

      apps.${system} = {
        gsr-clip = {
          type = "app";
          program = "${self.packages.${system}.gsr-clip}/bin/gsr-clip";
          meta.description = "Save a replay clip and send a desktop notification";
        };
        default = self.apps.${system}.gsr-clip;
      };

      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.gsr-clip;
          gsrPkg = config.programs.gpu-screen-recorder.package.override {
            inherit (config.security) wrapperDir;
          };
          pkg = pkgs.callPackage ./package.nix {
            gpu-screen-recorder = gsrPkg;
          };
        in
        {
          options.programs.gsr-clip = {
            enable = lib.mkEnableOption "gsr-clip replay buffer daemon and clip saver";
            monitor = lib.mkOption {
              type = lib.types.str;
              default = "screen";
            };
            fps = lib.mkOption {
              type = lib.types.int;
              default = 60;
            };
            seconds = lib.mkOption {
              type = lib.types.int;
              default = 60;
            };
            codec = lib.mkOption {
              type = lib.types.str;
              default = "hevc";
            };
            audio = lib.mkOption {
              type = lib.types.str;
              default = "default_output";
            };
            bitrateMode = lib.mkOption {
              type = lib.types.str;
              default = "cbr";
            };
            quality = lib.mkOption {
              type = lib.types.str;
              default = "30000";
            };
            outputDir = lib.mkOption {
              type = lib.types.str;
              default = "%h/Videos/Clips";
            };
          };

          config = lib.mkIf cfg.enable {
            programs.gpu-screen-recorder.enable = true;
            environment.systemPackages = [ pkg ];
            systemd.user.services.gsr-clip = {
              description = "GPU Screen Recorder replay buffer";
              wantedBy = [ "graphical-session.target" ];
              partOf = [ "graphical-session.target" ];
              after = [
                "graphical-session.target"
                "pipewire.service"
              ];
              serviceConfig = {
                ExecStart = "${pkg}/bin/gsr-clip daemon";
                Restart = "on-failure";
                RestartSec = 2;
                Environment = [
                  "GSR_CLIP_MONITOR=${cfg.monitor}"
                  "GSR_CLIP_FPS=${toString cfg.fps}"
                  "GSR_CLIP_SECONDS=${toString cfg.seconds}"
                  "GSR_CLIP_CODEC=${cfg.codec}"
                  "GSR_CLIP_AUDIO=${cfg.audio}"
                  "GSR_CLIP_BITRATE_MODE=${cfg.bitrateMode}"
                  "GSR_CLIP_QUALITY=${cfg.quality}"
                  "GSR_CLIP_DIR=${cfg.outputDir}"
                ];
              };
            };
          };
        };

      formatter.${system} = pkgs.nixfmt;
    };
}
