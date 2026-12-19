{
  description = "Instant replay clip saver using gpu-screen-recorder with a QuickShell checkmark overlay and SFX";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    systems = ["x86_64-linux" "aarch64-linux"];
    forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
  in {
    packages = forAllSystems (pkgs: let
      gpu-screen-recorder = import ./nix/gpu-screen-recorder.nix pkgs;
      gsr-clip = pkgs.callPackage ./nix/package.nix {inherit gpu-screen-recorder;};
    in {
      inherit gsr-clip gpu-screen-recorder;
      default = gsr-clip;
    });

    apps = forAllSystems (pkgs: let
      system = pkgs.stdenv.hostPlatform.system;
    in {
      gsr-clip = {
        type = "app";
        program = "${self.packages.${system}.gsr-clip}/bin/gsr-clip";
        meta.description = "Save a replay clip with QuickShell checkmark animation and SFX";
      };
      default = self.apps.${system}.gsr-clip;
    });

    nixosModules = {
      default = import ./nix/nixos-module.nix;
      gsr-clip = self.nixosModules.default;
    };

    homeModules = self.homeManagerModules;
    homeManagerModules = {
      default = import ./nix/hm-module.nix self;
      gsr-clip = self.homeManagerModules.default;
    };

    formatter = forAllSystems (pkgs: pkgs.nixfmt);
  };
}
