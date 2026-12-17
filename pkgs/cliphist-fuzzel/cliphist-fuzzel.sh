# shellcheck shell=bash
fail() {
	printf 'cliphist-fuzzel: %s\n' "$1" >&2
	notify-send -a cliphist-fuzzel 'Clipboard history' "$1" || :
	exit 1
}

# With pipefail, reserve status 2 for fuzzel; a failed list is never a cancel.
list_history() { cliphist list || return 1; }
# Display previews, but return only the numeric ID, never the preview as argv.
id=$(list_history | fuzzel --dmenu --only-match --no-run-if-empty \
	--with-nth=2 --accept-nth=1 --prompt='Clipboard: ') || {
	[[ $? == 2 ]] && exit 0 # fuzzel's cancel binding
	fail 'Could not open clipboard history.'
}
[[ -n $id ]] || exit 0
[[ $id =~ ^[0-9]+$ ]] || fail 'Invalid history selection.'

# Stage the complete byte stream before touching the clipboard. Unlink the
# private runtime file while still empty; the two FDs have independent offsets.
tmp=$(mktemp --tmpdir="${XDG_RUNTIME_DIR:?}" cliphist-fuzzel.XXXXXXXX)
trap 'rm -f -- "$tmp"' EXIT
exec 3<"$tmp"
exec 4>"$tmp"
rm -- "$tmp"
trap - EXIT
cliphist decode "$id" >&4 || fail 'Entry is no longer available. Clipboard unchanged.'
exec 4>&-
wl-copy <&3 3<&- || fail 'Could not set the clipboard.'
