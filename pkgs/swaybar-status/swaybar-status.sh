# shellcheck shell=bash
# One status bar for the Sway session. Let logind clean up the private FIFO.
# Opening both ends keeps timed reads from seeing EOF between key presses.
if [[ -n ${XDG_RUNTIME_DIR:-} ]]; then
	fifo=$XDG_RUNTIME_DIR/swaybar-status.fifo
	if mkfifo -m 600 "$fifo" 2>/dev/null || [[ -p $fifo && ! -L $fifo ]]; then
		exec {wake_fd}<>"$fifo"
	fi
fi

network() {
	local state
	state=$(LC_ALL=C iwctl station wlan0 show 2>/dev/null |
		sed -n '/^[[:space:]]*State[[:space:]]/ { s/^[[:space:]]*State[[:space:]]*//; s/[[:space:]]*$//; p; }') || state=
	case $state in
	connected) echo Online ;;
	*) echo Offline ;;
	esac
}

volume() {
	local raw
	raw=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) || {
		echo "?"
		return
	}
	[[ $raw == *MUTED* ]] && {
		echo Mute
		return
	}
	awk '{printf "%.0f%%", $2 * 100}' <<<"$raw"
}

brightness() {
	local bl=/sys/class/backlight/apple-panel-bl
	if [[ -r "$bl/actual_brightness" && -r "$bl/max_brightness" ]]; then
		local curr max
		curr=$(<"$bl/actual_brightness")
		max=$(<"$bl/max_brightness")
		((max > 0)) && {
			printf '%d%%' $((curr * 100 / max))
			return
		}
	fi
	echo "?"
}

battery() {
	local p=/sys/class/power_supply/macsmc-battery
	if [[ -r "$p/capacity" && -r "$p/status" ]]; then
		local cap status
		cap=$(<"$p/capacity")
		status=$(<"$p/status")
		case $status in
		Charging) echo "${cap}% charging" ;;
		Full) echo "Full" ;;
		*) echo "${cap}%" ;;
		esac
		return
	fi
	echo "?"
}

# bluetooth() {
# 	local powered
# 	powered=$(LC_ALL=C bluetoothctl show 2>/dev/null |
# 		sed -n 's/^[[:space:]]*Powered:[[:space:]]*//p') || return 0
# 	[[ -n $powered ]] || return 0
# 
# 	if [[ $powered == yes ]]; then
# 		local connected
# 		connected=$(LC_ALL=C bluetoothctl devices Connected 2>/dev/null |
# 			awk '/^Device / {sub(/^Device [^ ]* /, ""); printf "%s%s", sep, $0; sep=", "}') || connected=
# 		echo "${connected:-on}"
# 	else
# 		echo off
# 	fi
# }

update() {
	local net vol bri bat dt # bt
	net=$(network)
	vol=$(volume)
	bri=$(brightness)
	bat=$(battery)
#	bt=$(bluetooth)

	printf -v dt '%(%a %b %d %H:%M)T' -1
	local gap=$'\u2003'
	local line="$net${gap}Vol $vol${gap}Bri $bri${gap}Bat $bat"
#	if [[ -n $bt ]]; then
#		line+="${gap}BT $bt"
#	fi
	line+="${gap}$dt"$'\u2002'
	printf '%s\n' "$line"
}

while true; do
	update
	if [[ -v wake_fd ]]; then
		if read -r -t 10 -u "$wake_fd" _; then
			# Hotkeys only invalidate the display. Sample once for a queued burst.
			read -r -N 4096 -t 0.01 -u "$wake_fd" _ || :
		fi
	else
		sleep 10
	fi
done
