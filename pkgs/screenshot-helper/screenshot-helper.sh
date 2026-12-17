# shellcheck shell=bash
# screenshot-helper full
# screenshot-helper area

dir="$HOME/Pictures/Screenshots"
state="${XDG_STATE_HOME:-$HOME/.local/state}/screenshot-helper"
log_file=$state/log
args=()
freeze_pid=
scratch=
partial=

log() {
	mkdir -p "$state" 2>/dev/null || return 0
	printf '%s %s\n' "$(date +%H:%M:%S)" "$*" >>"$log_file" 2>/dev/null || :
}

fail() {
	unfreeze
	printf '%s\n' "$1" >&2
	notify-send -a screenshot-helper "Screenshot failed" "$1" 2>/dev/null || :
	exit "${2:-1}"
}

unfreeze() {
	[[ -n $freeze_pid ]] || return 0
	kill "$freeze_pid" 2>/dev/null || :
	wait "$freeze_pid" 2>/dev/null || :
	freeze_pid=
}
cleanup() {
	unfreeze
	if [[ -n $partial ]]; then rm -f -- "$partial"; fi
	if [[ -n $scratch ]]; then rm -rf -- "$scratch"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

log "start $*"

case "${1:-area}" in
full) ;;
area)
	# Stage separately: a broken IPC connection or JSON parse is not Esc.
	boxes=$(swaymsg -r -t get_tree | jq -ser '
		if length != 1 or .[0].type != "root" then error("expected one Sway tree") else
		[.[0] | .. | objects | select(.pid and .visible) | "\(.rect.x+.window_rect.x),\(.rect.y+.window_rect.y) \(.window_rect.width)x\(.window_rect.height)"] | join("\n")
		end')
	log "boxes: $(printf '%s' "$boxes" | wc -l) lines"
	scratch=$(mktemp -d) || fail 'Could not create a temporary directory'
	diagnostic=$scratch/slurp.err
	mkfifo "$scratch/ready" || fail 'Could not create the freeze pipe'
	exec {ready_fd}<>"$scratch/ready" || fail 'Could not open the freeze pipe'
	# Wait for the captured frames; leave keyboard focus to slurp.
	# shellcheck disable=SC2016 # Wayfreeze's callback expands the variable.
	# Without --enable-keyboard, wayfreeze grabs the keyboard exclusively, so Esc
	# would unfreeze instead of cancelling slurp. Keep the freeze, leave keys to slurp.
	SCREENSHOT_READY="$scratch/ready" wayfreeze --hide-cursor --enable-keyboard \
		--after-freeze-cmd 'printf "\n" > "$SCREENSHOT_READY"' &
	freeze_pid=$!
	if ! read -r -t 5 -u "$ready_fd"; then
		log "freeze: no signal; wayfreeze alive: $(kill -0 "$freeze_pid" 2>/dev/null && echo yes || echo no)"
		fail 'Could not freeze the screen'
	fi
	log "freeze: ready"
	exec {ready_fd}>&-
	if geom=$(LC_ALL=C slurp < <(printf '%s' "${boxes:+$boxes$'\n'}") 2>"$diagnostic"); then
		[[ $geom =~ ^-?[0-9]+,-?[0-9]+\ [1-9][0-9]*x[1-9][0-9]*$ ]] || fail 'slurp returned invalid geometry'
	else
		rc=$?
		log "slurp: rc=$rc stderr=[$(<"$diagnostic")]"

		# slurp 1.5 uses status 1 for both cancellation and real failures.
		[[ $rc == 1 && $(<"$diagnostic") == 'selection cancelled' ]] && exit 0
		fail "$(<"$diagnostic"); slurp exited $rc; no screenshot was taken" "$rc"
	fi
	log "slurp: geometry=$geom"
	args=(-g "$geom")
	;;
*)
	fail 'usage: screenshot-helper [area|full]' 2
	;;
esac

mkdir -p "$dir" || fail "Could not create $dir"
partial=$(mktemp --suffix=.png "$dir/$(date +%Y-%m-%d-%H-%M-%S)-XXXXXX") || fail "Could not create a file in $dir"
grim "${args[@]}" "$partial" || fail 'grim could not capture the screenshot'
log "grim: ok"
if [[ -n $freeze_pid ]] && ! kill -0 "$freeze_pid" 2>/dev/null; then
	fail 'Screen unfroze before capture completed'
fi
unfreeze
file=$partial
partial=

wl-copy --type image/png <"$file" || fail 'The screenshot was saved, but could not be copied to the clipboard'

log "done: $(basename "$file")"
notify-send -a screenshot-helper -i "$file" \
	"Screenshot" "$(basename "$file")" || true
