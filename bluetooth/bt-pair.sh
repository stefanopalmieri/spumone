#!/usr/bin/env bash
# bt-pair — pair a Bluetooth device on the X61's BT 2.0 chip.
#
# The X61's Broadcom BCM2045B is a Bluetooth 2.0 controller. Two quirks make
# plain `bluetoothctl` pairing fail silently:
#
#   1. `bluetoothctl scan on` only keeps discovery alive while the bluetoothctl
#      client stays connected. A one-shot `bluetoothctl scan on` exits
#      immediately, bluetoothd stops discovery, and the device is never found
#      (or is dropped from the cache as a "temporary" device).
#   2. Pairing must happen *while* discovery is active, or bluetoothd reports
#      "Device ... not available".
#
# So scan + pair + trust + connect all happen in ONE persistent bluetoothctl
# session (a here-doc keeps the client alive across the sleeps).
#
# Usage:
#   bt-pair              # scan 15s, list devices, prompt for the address
#   bt-pair AA:BB:CC:..  # pair a known address directly
set -euo pipefail

addr="${1:-}"

if [[ -z "$addr" ]]; then
  echo "Scanning 15s for devices — put the device in pairing mode…"
  (echo "scan on"; sleep 15; echo "devices"; echo "exit") | bluetoothctl
  echo
  read -r -p "Device address to pair: " addr
  [[ -n "$addr" ]] || { echo "no address given — aborting"; exit 1; }
fi

echo "Pairing $addr — keep it in pairing mode…"
(echo "scan on"; sleep 6; echo "pair $addr"; sleep 12; echo "trust $addr"; echo "connect $addr"; sleep 12; echo "info $addr"; echo "exit") | bluetoothctl
