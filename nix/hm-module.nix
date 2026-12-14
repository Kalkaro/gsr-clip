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
    monitor = option (types.nullOr types.str) null "Target monitor output name. Null follows the focused monitor.";
    animation = option (types.enum ["draw" "ring" "spring" "ripple" "slide"]) "draw" "Checkmark animation variation.";
    soundEnabled = flag true "Play a confirmation sound effect when a clip is saved.";
    sound = option (types.enum ["chime" "pop" "shutter" "marimba" "bell" "plop" "chord" "tick" "sparkle" "thock"]) "chime" "Built-in sound effect preset.";
    soundFile = option (types.nullOr (types.either types.path types.str)) null "Custom audio file to play. Overrides sound when set.";
    soundVolume = number 0 1 0.25 "Playback volume passed to pw-play.";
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
    // {
      enable = mkEnableOption "gsr-clip QuickShell checkmark overlay configuration";

      package = mkOption {
        type = types.nullOr types.package;
        default = null;
        defaultText = literalExpression "null";
        description = "Optional gsr-clip package to install in Home Manager. Null lets the NixOS module provide it.";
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
    home.packages = lib.optional (cfg.package != null) cfg.package;
    xdg.configFile."gsr-clip/config.json".text = builtins.toJSON settings;
  };
}
