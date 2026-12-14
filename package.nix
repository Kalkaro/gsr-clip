{
  coreutils,
  gpu-screen-recorder,
  libnotify,
  writeShellApplication,
}:
writeShellApplication {
  name = "gsr-clip";
  runtimeInputs = [
    coreutils
    gpu-screen-recorder
    libnotify
  ];
  text = ''
    sock="''${GSR_CLIP_SOCKET:-''${XDG_RUNTIME_DIR:-/tmp}/gsr-clip.sock}"
    out_dir="''${GSR_CLIP_DIR:-$HOME/Videos/Clips}"
    err_file=""

    cleanup() {
      if [[ -n "$err_file" ]]; then
        rm -f "$err_file"
      fi
    }
    trap cleanup EXIT

    usage() {
      cat <<'EOF'
    Usage: gsr-clip [save [seconds] | daemon [extra-gsr-args...] | status | stop]
    EOF
    }

    save_clip() {
      local seconds="''${1:-}"
      local -a args=(save-replay)
      local saved filename err

      if [[ -n "$seconds" ]]; then
        if ! [[ "$seconds" =~ ^[1-9][0-9]*$ ]]; then
          printf 'Invalid seconds: %s\n' "$seconds" >&2
          exit 1
        fi
        args+=("$seconds")
      fi

      if ! gsr-cli -ipc "$sock" status >/dev/null 2>&1; then
        notify-send --urgency=critical --icon=dialog-error \
          "Clip failed" "Replay buffer is not running"
        exit 1
      fi

      err_file="$(mktemp)"

      if saved="$(gsr-cli -ipc "$sock" "''${args[@]}" 2>"$err_file")"; then
        filename="$(basename "$saved")"
        notify-send --icon=video-x-generic "Clip saved" "$filename"
        printf '%s\n' "$saved"
      else
        err="$(cat "$err_file")"
        notify-send --urgency=critical --icon=dialog-error \
          "Clip failed" "''${err:-Unable to save replay}"
        printf '%s\n' "$err" >&2
        exit 1
      fi
    }

    run_daemon() {
      mkdir -p "$out_dir"
      if ! gsr-cli -ipc "$sock" status >/dev/null 2>&1; then
        rm -f "$sock"
      fi

      exec gpu-screen-recorder \
        -w "''${GSR_CLIP_MONITOR:-screen}" \
        -f "''${GSR_CLIP_FPS:-60}" \
        -c "''${GSR_CLIP_CONTAINER:-mp4}" \
        -k "''${GSR_CLIP_CODEC:-hevc}" \
        -a "''${GSR_CLIP_AUDIO:-default_output}" \
        -bm "''${GSR_CLIP_BITRATE_MODE:-cbr}" \
        -q "''${GSR_CLIP_QUALITY:-30000}" \
        -r "''${GSR_CLIP_SECONDS:-60}" \
        -replay-storage ram \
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
}
