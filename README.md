# gsr-clip

Minimal Nix flake wrapper around `gpu-screen-recorder` and `gsr-cli` for instant replay clipping on Wayland/X11 with `notify-send` notifications.

## Usage

- `gsr-clip daemon` — run the 60s RAM replay buffer (saves to `~/Videos/Clips`)
- `gsr-clip` (or `gsr-clip 30`) — save the replay buffer and send a `Clip saved` desktop notification with the filename
- `gsr-clip status` / `gsr-clip stop` — check or stop the running replay daemon

## NixOS Module

```nix
{
  inputs.gsr-clip = {
    url = "github:Kalkaro/gsr-clip";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

```nix
{ inputs, ... }: {
  imports = [ inputs.gsr-clip.nixosModules.default ];

  programs.gsr-clip = {
    enable = true;
    monitor = "HDMI-A-1";
  };
}
```
