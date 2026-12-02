#!/usr/bin/env bash
# Find hosts with SSH open on the local network and flag Raspberry Pi MACs.
# Usage: scripts/scan-ssh.sh [CIDR]   (default: subnet of the default-route interface)
#        PORT=2222 scripts/scan-ssh.sh 192.168.1.0/24
set -euo pipefail

port="${PORT:-22}"
subnet="${1:-}"

if [[ -z $subnet ]]; then
	dev=$(ip -4 route show default | awk '{for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit }}')
	[[ -n $dev ]] && subnet=$(ip -4 route show dev "$dev" scope link | awk '$1 ~ /\// { print $1; exit }')
fi
[[ -n $subnet ]] || { echo "usage: $0 [CIDR]" >&2; exit 1; }

# Raspberry Pi Foundation / Raspberry Pi Ltd OUIs
pi_re='^(2c:cf:67|d8:3a:dd|dc:a6:32|e4:5f:01|b8:27:eb|28:cd:c1)'

ip2int() { local IFS=.; read -r a b c d <<<"$1"; echo $(((a << 24) | (b << 16) | (c << 8) | d)); }
int2ip() { echo "$((($1 >> 24) & 255)).$((($1 >> 16) & 255)).$((($1 >> 8) & 255)).$(($1 & 255))"; }

probe() { timeout 1 bash -c "exec 3<>/dev/tcp/$1/$port" 2>/dev/null && echo "$1"; }

scan() {
	if command -v nmap >/dev/null; then
		nmap -n -Pn -T4 --max-retries 1 -p "$port" --open -oG - "$subnet" |
			awk '/\/open\// { print $2 }'
	else
		local base bits n first last i
		base=$(ip2int "${subnet%/*}")
		bits=${subnet#*/}
		[[ $subnet == */* ]] || bits=32
		n=$((1 << (32 - bits)))
		first=$((base & ~(n - 1) & 0xFFFFFFFF))
		last=$((first + n - 1))
		((n > 2)) && { first=$((first + 1)); last=$((last - 1)); }
		for ((i = first; i <= last; i++)); do
			probe "$(int2ip "$i")" &
			(((i - first) % 64 == 63)) && wait
		done
		wait
	fi
}

echo "Scanning $subnet for port $port ($(command -v nmap >/dev/null && echo nmap || echo bash /dev/tcp))..." >&2

found=0
while read -r host; do
	[[ -n $host ]] || continue
	found=1
	mac=$(ip neigh show "$host" | awk '/lladdr/ { print $5; exit }')
	name=$(getent hosts "$host" | awk '{ print $2; exit }' || true)
	banner=$(timeout 2 bash -c "exec 3<>/dev/tcp/$host/$port; head -n1 <&3" 2>/dev/null | tr -d '\r' || true)
	tag=""
	[[ ${mac,,} =~ $pi_re ]] && tag="  <-- Raspberry Pi"
	printf '%-15s  %-17s  %-25s  %s%s\n' "$host" "${mac:--}" "${name:--}" "${banner:--}" "$tag"
done < <(scan | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n)

((found)) || { echo "No hosts with port $port open on $subnet" >&2; exit 1; }
