{
  coreutils,
  gpu-screen-recorder,
  jq,
  lib,
  pipewire,
  python3,
  quickshell,
  stdenvNoCC,
  writeShellApplication,
}: let
  assets = stdenvNoCC.mkDerivation {
    pname = "gsr-clip-assets";
    version = "1.0.0";

    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../qml
        ../sfx
      ];
    };

    nativeBuildInputs = [python3];
    dontConfigure = true;

    buildPhase = ''
      runHook preBuild
      python3 sfx/generate.py sfx-out
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/share/gsr-clip/qml" "$out/share/gsr-clip/sfx"
      cp qml/*.qml "$out/share/gsr-clip/qml/"
      cp sfx-out/*.wav "$out/share/gsr-clip/sfx/"
      runHook postInstall
    '';
  };
in
  writeShellApplication {
    name = "gsr-clip";
    runtimeInputs = [
      coreutils
      gpu-screen-recorder
      jq
      pipewire
      quickshell
    ];
    text = ''
      sock="''${GSR_CLIP_SOCKET:-''${XDG_RUNTIME_DIR:-/tmp}/gsr-clip.sock}"
      out_dir="''${GSR_CLIP_DIR:-$HOME/Videos/Clips}"
      config_home="''${XDG_CONFIG_HOME:-$HOME/.config}"
      config_file="$config_home/gsr-clip/config.json"
      qml_path="${assets}/share/gsr-clip/qml"
      sfx_dir="${assets}/share/gsr-clip/sfx"
      err_file=""

      cleanup() {
        if [[ -n "$err_file" ]]; then
          rm -f "$err_file"
        fi
      }
      trap cleanup EXIT

      usage() {
        cat <<'EOF'
      Usage: gsr-clip [save [seconds] | preview [draw|ring|spring|ripple|slide|1-5|all] | preview-sfx [chime|pop|shutter|marimba|bell|plop|chord|tick|sparkle|thock|1-10|all] | daemon [extra-gsr-args...] | status | stop]
      EOF
      }

      resolve_sfx() {
        case "$1" in
          1|chime) printf 'chime' ;;
          2|pop) printf 'pop' ;;
          3|shutter) printf 'shutter' ;;
          4|marimba) printf 'marimba' ;;
          5|bell) printf 'bell' ;;
          6|plop) printf 'plop' ;;
          7|chord) printf 'chord' ;;
          8|tick) printf 'tick' ;;
          9|sparkle) printf 'sparkle' ;;
          10|thock) printf 'thock' ;;
          *) return 1 ;;
        esac
      }

      play_sfx() {
        local override_name="''${1:-}"
        local enabled="true"
        local sound_name="chime"
        local sound=""
        local volume="0.25"
        local cfg_sound=""
        local cfg_file=""

        if [[ -r "$config_file" ]]; then
          enabled="$(jq -r 'if has("soundEnabled") then (.soundEnabled | tostring) else "true" end' "$config_file" 2>/dev/null || printf 'true')"
          cfg_sound="$(jq -r '.sound // ""' "$config_file" 2>/dev/null || true)"
          cfg_file="$(jq -r '.soundFile // ""' "$config_file" 2>/dev/null || true)"
          volume="$(jq -r 'if has("soundVolume") then (.soundVolume | tostring) else "0.25" end' "$config_file" 2>/dev/null || printf '0.25')"
        fi

        if [[ -n "$override_name" ]]; then
          enabled="true"
          sound="$sfx_dir/$override_name.wav"
        elif [[ -n "$cfg_file" ]]; then
          sound="$cfg_file"
        else
          if [[ -n "$cfg_sound" ]]; then
            sound_name="$cfg_sound"
          fi
          sound="$sfx_dir/$sound_name.wav"
        fi

        if [[ "$enabled" == "true" && -r "$sound" ]]; then
          pw-play --volume "$volume" "$sound" >/dev/null 2>&1 &
        fi
      }

      show_overlay() {
        local anim="''${1:-}"
        local label="''${2:-}"
        local sync="''${3:-0}"
        local sfx_override="''${4:-}"

        if [[ "$sync" == "1" ]]; then
          play_sfx "$sfx_override"
          QSG_USE_SIMPLE_ANIMATION_DRIVER="''${QSG_USE_SIMPLE_ANIMATION_DRIVER:-1}" \
          GSR_CLIP_ANIMATION="$anim" \
          GSR_CLIP_LABEL="$label" \
            quickshell --path "$qml_path" >/dev/null 2>&1 || true
        else
          play_sfx "$sfx_override"
          (
            QSG_USE_SIMPLE_ANIMATION_DRIVER="''${QSG_USE_SIMPLE_ANIMATION_DRIVER:-1}" \
            GSR_CLIP_ANIMATION="$anim" \
            GSR_CLIP_LABEL="$label" \
              quickshell --path "$qml_path" >/dev/null 2>&1 || true
          ) &
        fi
      }

      resolve_variant() {
        case "$1" in
          1|draw) printf 'draw' ;;
          2|ring) printf 'ring' ;;
          3|spring) printf 'spring' ;;
          4|ripple) printf 'ripple' ;;
          5|slide) printf 'slide' ;;
          *) return 1 ;;
        esac
      }

      run_preview() {
        local target="''${1:-all}"
        local -a variants=(draw ring spring ripple slide)
        local v idx=0

        if [[ "$target" == "all" ]]; then
          for v in "''${variants[@]}"; do
            idx=$((idx + 1))
            printf 'Preview %d/5: %s\n' "$idx" "$v"
            show_overlay "$v" "$idx · $v" "1" ""
            sleep 0.25
          done
        else
          if ! v="$(resolve_variant "$target")"; then
            printf 'Unknown animation: %s (expected draw, ring, spring, ripple, slide, 1-5, or all)\n' "$target" >&2
            exit 1
          fi
          show_overlay "$v" "$v" "1" ""
        fi
      }

      run_preview_sfx() {
        local target="''${1:-all}"
        local -a sounds=(chime pop shutter marimba bell plop chord tick sparkle thock)
        local s idx=0

        if [[ "$target" == "all" ]]; then
          for s in "''${sounds[@]}"; do
            idx=$((idx + 1))
            printf 'SFX %d/10: %s\n' "$idx" "$s"
            show_overlay "draw" "$idx · $s" "1" "$s"
            sleep 0.2
          done
        else
          if ! s="$(resolve_sfx "$target")"; then
            printf 'Unknown sound: %s\n' "$target" >&2
            exit 1
          fi
          show_overlay "draw" "$s" "1" "$s"
        fi
      }

      save_clip() {
        local seconds="''${1:-}"
        local -a args=(save-replay)
        local saved err

        if [[ -n "$seconds" ]]; then
          if ! [[ "$seconds" =~ ^[1-9][0-9]*$ ]]; then
            printf 'Invalid seconds: %s\n' "$seconds" >&2
            exit 1
          fi
          args+=("$seconds")
        fi

        if ! gsr-cli -ipc "$sock" status >/dev/null 2>&1; then
          printf 'Replay buffer is not running\n' >&2
          exit 1
        fi

        err_file="$(mktemp)"

        if saved="$(gsr-cli -ipc "$sock" "''${args[@]}" 2>"$err_file")"; then
          show_overlay "" "" "0" ""
          printf '%s\n' "$saved"
        else
          err="$(cat "$err_file")"
          printf '%s\n' "''${err:-Unable to save replay}" >&2
          exit 1
        fi
      }

      run_daemon() {
        local audio="''${GSR_CLIP_AUDIO:-default_output}"
        local mic="''${GSR_CLIP_MIC:-false}"
        local mic_source="''${GSR_CLIP_MIC_SOURCE:-default_input}"
        local separate_mic="''${GSR_CLIP_SEPARATE_MIC_TRACK:-false}"
        local restart_on_save="''${GSR_CLIP_RESTART_ON_SAVE:-no}"
        local -a audio_args=()

        if [[ "$mic" == "true" || "$mic" == "1" ]]; then
          if [[ "$separate_mic" == "true" || "$separate_mic" == "1" ]]; then
            audio_args=(-a "$audio" -a "$mic_source")
          else
            audio_args=(-a "$audio|$mic_source")
          fi
        else
          audio_args=(-a "$audio")
        fi

        mkdir -p "$out_dir"
        if ! gsr-cli -ipc "$sock" status >/dev/null 2>&1; then
          rm -f "$sock"
        fi

        exec gpu-screen-recorder \
          -w "''${GSR_CLIP_MONITOR:-screen}" \
          -f "''${GSR_CLIP_FPS:-60}" \
          -c "''${GSR_CLIP_CONTAINER:-mp4}" \
          -k "''${GSR_CLIP_CODEC:-hevc}" \
          "''${audio_args[@]}" \
          -bm "''${GSR_CLIP_BITRATE_MODE:-cbr}" \
          -q "''${GSR_CLIP_QUALITY:-30000}" \
          -r "''${GSR_CLIP_SECONDS:-60}" \
          -replay-storage ram \
          -restart-replay-on-save "$restart_on_save" \
          -exclude-metadata yes \
          -o "$out_dir" \
          -ipc "$sock" \
          "$@"
      }

      cmd="''${1:-save}"
      case "$cmd" in
        save)
          shift || true
          save_clip "''${1:-}"
          ;;
        [1-9]*)
          save_clip "$cmd"
          ;;
        preview)
          shift || true
          run_preview "''${1:-all}"
          ;;
        preview-sfx)
          shift || true
          run_preview_sfx "''${1:-all}"
          ;;
        daemon)
          shift
          run_daemon "$@"
          ;;
        status)
          exec gsr-cli -ipc "$sock" status
          ;;
        stop)
          exec gsr-cli -ipc "$sock" stop
          ;;
        -h|--help|help)
          usage
          ;;
        *)
          usage >&2
          exit 1
          ;;
      esac
    '';

    meta = {
      description = "Instant replay clip saver with QuickShell checkmark overlay and SFX";
      platforms = lib.platforms.linux;
      mainProgram = "gsr-clip";
    };
  }
