# shellcheck shell=bash
# No reader yet (or already a full queue) is normal: never block a hotkey.
[[ -n ${XDG_RUNTIME_DIR:-} ]] || exit 0
fifo=$XDG_RUNTIME_DIR/swaybar-status.fifo
[[ -p $fifo && ! -L $fifo ]] || exit 0
printf '\n' | dd of="$fifo" oflag=nonblock conv=nocreat,notrunc status=none 2>/dev/null || :
