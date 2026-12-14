# gsr-clip

Minimal Nix flake wrapper around `gpu-screen-recorder` and `gsr-cli` for instant replay clipping on Wayland/X11 with a click-through QuickShell checkmark overlay and SFX.

## Usage

- `gsr-clip daemon` — run the 60s RAM replay buffer (saves to `~/Videos/Clips`)
- `gsr-clip` (or `gsr-clip 30`) — save the replay buffer and show the animated checkmark overlay + SFX
- `gsr-clip preview [draw|ring|spring|ripple|slide|1-5|all]` — preview animations in the bottom-right corner
- `gsr-clip preview-sfx [chime|pop|shutter|marimba|bell|plop|chord|tick|sparkle|thock|1-10|all]` — preview built-in sound effects
- `gsr-clip status` / `gsr-clip stop` — check or stop the running replay daemon

## NixOS + Home Manager

```nix
{
  inputs.gsr-clip = {
    url = "github:Kalkaro/gsr-clip";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

NixOS module (enables `programs.gpu-screen-recorder` and the `gsr-kms-server` setcap wrapper):
```nix
{ inputs, ... }: {
  imports = [ inputs.gsr-clip.nixosModules.default ];

  programs.gsr-clip.enable = true;
}
```

Home Manager module (package, `gsr-clip` user daemon, overlay colors, animation, SFX):
```nix
{ inputs, ... }: {
  imports = [ inputs.gsr-clip.homeModules.default ];

  programs.gsr-clip = {
    enable = true;
    stylix.enable = true;
    monitor = "HDMI-A-1";
    mic = true;
    animation = "draw";
    backgroundColor = null;
    borderColor = null;
    checkmarkColor = null;
    sound = "tick";
    soundVolume = 0.25;
  };
}
```
