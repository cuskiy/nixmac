# shellcheck shell=bash
# Invoked by Sway: type a single printable field without using the clipboard.
set +x
set +a
unset pw value entries entry
app=keepassxc-fuzzel
field=${1-password}
case "$#:$field" in
0:password | 1:password) attr=(-a Password) ;;
1:username) attr=(-a UserName) ;;
1:totp) attr=(-t) ;;
*)
	printf 'usage: %s [password|username|totp]\n' "$app" >&2
	exit 2
	;;
esac

notify() { notify-send -t 2500 -a "$app" 'KeePassXC' "$1" || :; }
fail() {
	notify "$1"
	printf '%s: %s\n' "$app" "$1" >&2
	exit 1
}
menu_exit() {
	# fuzzel 1.15 dmenu returns 2 for the cancel binding.
	[[ $1 == 2 ]] && exit 0
	fail 'Menu failed; nothing typed.'
}
focused_window() {
	swaymsg -r -t get_tree | jq -er '
		[.. | objects | select(.focused == true and (.pid | type == "number") and .pid > 0 and (.type == "con" or .type == "floating_con")) | .id]
		| select(length == 1) | .[0] | numbers | select(. > 0)'
}

db=${KEEPASSXC_DB:-$HOME/Others/keepassxc/Passwords.kdbx}
[[ -f $db ]] || fail 'Database not found.'
target=$(focused_window) || fail 'No focused application window; nothing typed.'
pw=$(fuzzel --dmenu --password --prompt-only='KeePassXC master password: ') || menu_exit "$?"
[[ -n $pw ]] || exit 0
entries=$(printf '%s\n' "$pw" | keepassxc-cli ls -R -f -q -- "$db" 2>/dev/null) || fail 'Could not open database.'
items=()
while IFS= read -r line; do
	[[ -z $line || $line == */ ]] || items+=("$line")
done <<<"$entries"
unset entries line
((${#items[@]})) || fail 'No selectable entries.'
entry=$(printf '%s\n' "${items[@]}" | fuzzel --dmenu --only-match --prompt='Entry: ') || menu_exit "$?"
[[ -n $entry ]] || exit 0
# Validate the CLI's UTF-8 output before command substitution (Bash cannot
# represent NUL and strips trailing newlines). Remove only the CLI terminator.
value=$(printf '%s\n' "$pw" | keepassxc-cli show -q "${attr[@]}" -- "$db" "$entry" 2>/dev/null |
	jq -Rsej 'rtrimstr("\n") | select(length > 0 and (explode | all(. >= 32 and (. < 127 or . > 159))))' 2>/dev/null) || fail 'Cannot type this field: unreadable, empty or contains controls.'
unset pw entry items

# This catches focus changes during selection/unlock, not changes during typing.
sleep 0.15
current=$(focused_window) && [[ $current == "$target" ]] || fail 'Focus changed or unavailable; nothing typed.'
printf '%s' "$value" | wtype - || fail 'Auto-type failed; input may be incomplete.'
unset value
notify "Typed $field."
