self: {
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf types literalExpression;
  cfg = config.programs.gsr-clip;
  baseNames = map (n: "base0${lib.toHexString n}") (lib.range 0 15);
  stylixPalette = lib.attrByPath ["lib" "stylix" "colors" "withHashtag"] null config;
  colors =
    lib.optionalAttrs (cfg.stylix.enable && stylixPalette != null)
    (lib.genAttrs baseNames (name: stylixPalette.${name}))
    // lib.filterAttrs (_: color: color != null) cfg.colors;

  option = type: default: description: mkOption {inherit type default description;};
  flag = option types.bool;
  integer = min: max: option (types.ints.between min max);
  number = min: max: option (types.numbers.between min max);
  hexColor = types.strMatching "#?[0-9a-fA-F]{6}";
  nonEmpty = types.strMatching ".+";

  overlayOptions = {
    namespace = option nonEmpty "gsr-clip" "Wayland layer namespace.";
    backgroundColor = option (types.nullOr hexColor) null "Override the badge background color with a six-digit hex color.";
    borderColor = option (types.nullOr hexColor) null "Override the badge border color with a six-digit hex color.";
    checkmarkColor = option (types.nullOr hexColor) null "Override the animated checkmark color with a six-digit hex color.";
    opacity = number 0 1 0.88 "Opacity of the badge background.";
    borderOpacity = number 0 1 0.35 "Opacity of the badge border.";
    borderWidth = number 0 6 1.5 "Border width in pixels.";
    cornerRadius = integer 0 40 18 "Corner radius in pixels.";
    size = integer 36 128 56 "Badge width and height in pixels.";
    marginRight = integer 0 200 24 "Gap from the right screen edge in pixels.";
    marginBottom = integer 0 200 24 "Gap from the bottom screen edge in pixels.";
    monitor = option (types.nullOr types.str) null "Target monitor output name. Null records screen and overlays the focused monitor.";
    animation = option (types.enum ["draw" "ring" "spring" "ripple" "slide"]) "draw" "Checkmark animation variation.";
    soundEnabled = flag true "Play a confirmation sound effect when a clip is saved.";
    sound = option (types.enum ["chime" "pop" "shutter" "marimba" "bell" "plop" "chord" "tick" "sparkle" "thock"]) "chime" "Built-in sound effect preset.";
    soundFile = option (types.nullOr (types.either types.path types.str)) null "Custom audio file to play. Overrides sound when set.";
    soundVolume = number 0 1 0.25 "Playback volume passed to pw-play.";
  };

  daemonOptions = {
    autostart = flag true "Start the replay buffer daemon automatically with graphical-session.target.";
    fps = integer 1 240 60 "Replay capture frame rate.";
    seconds = integer 2 86400 60 "Replay buffer duration in seconds.";
    codec = option nonEmpty "hevc" "Video codec passed to gpu-screen-recorder.";
    audio = option nonEmpty "default_output" "Desktop audio source passed to gpu-screen-recorder.";
    mic = flag false "Include microphone audio in saved clips.";
    micSource = option nonEmpty "default_input" "Microphone source passed to gpu-screen-recorder when mic is enabled.";
    separateMicTrack = flag false "Record microphone on a separate audio track instead of mixing with desktop audio.";
    restartReplayOnSave = flag false "Clear the replay buffer after saving a clip.";
    bitrateMode = option (types.enum ["auto" "qp" "vbr" "cbr"]) "cbr" "Bitrate mode passed to gpu-screen-recorder.";
    quality = option nonEmpty "30000" "Quality preset or bitrate in kbps passed to gpu-screen-recorder.";
    outputDir = option nonEmpty "%h/Videos/Clips" "Directory where saved clips are written.";
  };

  settings =
    lib.filterAttrs (_: v: v != null) (
      lib.getAttrs (builtins.attrNames overlayOptions) cfg
      // lib.optionalAttrs (cfg.soundFile != null) {soundFile = toString cfg.soundFile;}
    )
    // {inherit colors;};
in {
  options.programs.gsr-clip =
    overlayOptions
    // daemonOptions
    // {
      enable = mkEnableOption "gsr-clip replay buffer daemon and QuickShell checkmark overlay";

      package = mkOption {
        type = types.package;
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        defaultText = literalExpression "gsr-clip.packages.\${pkgs.stdenv.hostPlatform.system}.default";
        description = "The gsr-clip package to install.";
      };

      colors = mkOption {
        type = types.submodule {
          options =
            lib.genAttrs baseNames (name:
              option (types.nullOr hexColor) null "Override Base16 ${name} with a six-digit hex color.");
        };
        default = {};
        description = "Base16 overrides for background (base00) and border/checkmark (base05).";
      };

      stylix.enable = flag false "Fill unset colors from Home Manager's Stylix palette at evaluation time.";
    };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.stylix.enable || stylixPalette != null;
        message = "programs.gsr-clip.stylix.enable requires the Stylix Home Manager module and stylix.enable = true.";
      }
    ];
    home.packages = [cfg.package];
    xdg.configFile."gsr-clip/config.json".text = builtins.toJSON settings;

    systemd.user.services.gsr-clip = mkIf cfg.autostart {
      Unit = {
        Description = "GPU Screen Recorder replay buffer";
        PartOf = ["graphical-session.target"];
        After = [
          "graphical-session.target"
          "pipewire.service"
        ];
      };

      Service = {
        Type = "simple";
        ExecStart = "${cfg.package}/bin/gsr-clip daemon";
        Restart = "on-failure";
        RestartSec = 2;
        Environment = [
          "GSR_CLIP_MONITOR=${if cfg.monitor != null then cfg.monitor else "screen"}"
          "GSR_CLIP_FPS=${toString cfg.fps}"
          "GSR_CLIP_SECONDS=${toString cfg.seconds}"
          "GSR_CLIP_CODEC=${cfg.codec}"
          "GSR_CLIP_AUDIO=${cfg.audio}"
          "GSR_CLIP_MIC=${lib.boolToString cfg.mic}"
          "GSR_CLIP_MIC_SOURCE=${cfg.micSource}"
          "GSR_CLIP_SEPARATE_MIC_TRACK=${lib.boolToString cfg.separateMicTrack}"
          "GSR_CLIP_RESTART_ON_SAVE=${if cfg.restartReplayOnSave then "yes" else "no"}"
          "GSR_CLIP_BITRATE_MODE=${cfg.bitrateMode}"
          "GSR_CLIP_QUALITY=${cfg.quality}"
          "GSR_CLIP_DIR=${cfg.outputDir}"
        ];
      };

      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
