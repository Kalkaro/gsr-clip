<div align="center">

# gsr-clip

Instant replay clip saver for `gpu-screen-recorder` with a QuickShell checkmark overlay and SFX.

</div>

## Run

```sh
nix run github:Kalkaro/gsr-clip -- daemon
nix run github:Kalkaro/gsr-clip
```

## Use

```sh
gsr-clip                      # save replay buffer to ~/Videos/Clips
gsr-clip 30                   # save last 30 seconds
gsr-clip daemon               # run 60s RAM replay buffer
gsr-clip preview [1-5|all]    # preview animations (draw, ring, spring, ripple, slide)
gsr-clip preview-sfx [1-10|all]
gsr-clip status | stop
```

## NixOS + Home Manager

```nix
inputs.gsr-clip = {
  url = "github:Kalkaro/gsr-clip";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

```nix
# NixOS (enables gpu-screen-recorder + gsr-kms-server wrapper)
imports = [ inputs.gsr-clip.nixosModules.default ];
programs.gsr-clip.enable = true;
```

```nix
# Home Manager (daemon, colors, animation, SFX)
imports = [ inputs.gsr-clip.homeModules.default ];
programs.gsr-clip = {
  enable = true;
  stylix.enable = true;
  monitor = "HDMI-A-1";
  mic = true;
  animation = "draw";
  sound = "tick";
};
```
