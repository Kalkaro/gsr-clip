pkgs: let
  inherit (pkgs) fetchgit gpu-screen-recorder lib;
  version = "6.2.3";
in
  if lib.versionAtLeast gpu-screen-recorder.version version
  then gpu-screen-recorder
  else
    gpu-screen-recorder.overrideAttrs (prevAttrs: {
      inherit version;

      src = fetchgit {
        url = "https://repo.dec05eba.com/gpu-screen-recorder";
        tag = version;
        hash = "sha256-zp/WGP9PbngPg+qRMnfBMbbCoiRvM/SIM6NPUgC/5Kk=";
      };

      # Reuse nixpkgs' already-cached patched ffmpeg so overriding src doesn't
      # trigger a full ffmpeg rebuild from source.
      passthru =
        (prevAttrs.passthru or {})
        // lib.optionalAttrs (gpu-screen-recorder ? passthru && gpu-screen-recorder.passthru ? ffmpeg) {
          inherit (gpu-screen-recorder.passthru) ffmpeg;
        };
    })
