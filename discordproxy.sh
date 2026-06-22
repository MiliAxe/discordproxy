#!/bin/bash

if [[ $EUID -ne 0 ]]; then
  echo "This script must be run as root."
  exit 1
fi

NS="discord_ns"
VETH_HOST="veth_host"
VETH_NS="veth_ns"
IP_HOST="10.254.254.1"
IP_NS="10.254.254.2"
PROXY="socks5://${IP_HOST}:2080"
TUN="tun0"

ip netns del $NS 2>/dev/null

ip netns add $NS
ip netns exec $NS ip link set dev lo up

mkdir -p /etc/netns/$NS
echo "nameserver 1.1.1.1" >/etc/netns/$NS/resolv.conf
echo "hosts: files dns" >/etc/netns/$NS/nsswitch.conf

ip link add $VETH_HOST type veth peer name $VETH_NS
ip link set $VETH_NS netns $NS

ip addr add $IP_HOST/24 dev $VETH_HOST
ip link set dev $VETH_HOST up

ip netns exec $NS ip addr add $IP_NS/24 dev $VETH_NS
ip netns exec $NS ip link set dev $VETH_NS up

ip netns exec $NS ip tuntap add dev $TUN mode tun
ip netns exec $NS ip link set dev $TUN up
ip netns exec $NS ip route add default dev $TUN

echo "Starting tun2socks..."
ip netns exec $NS tun2socks -device $TUN -proxy $PROXY &
TUN_PID=$!

sleep 1

echo "Launching Discord in namespace..."

TARGET_USER=${SUDO_USER:-$USER}
TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
TARGET_UID=$(id -u "$TARGET_USER")

REAL_XDG_RUNTIME_DIR="/run/user/$TARGET_UID"

REAL_DBUS_ADDRESS="unix:path=${REAL_XDG_RUNTIME_DIR}/bus"
REAL_PULSE_SOCKET="unix:${REAL_XDG_RUNTIME_DIR}/pulse/native"

ip netns exec $NS sudo -u "$TARGET_USER" \
  env HOME="$TARGET_HOME" \
  USER="$TARGET_USER" \
  DISPLAY="${DISPLAY:-:0}" \
  WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
  XDG_RUNTIME_DIR="$REAL_XDG_RUNTIME_DIR" \
  XAUTHORITY="$TARGET_HOME/.Xauthority" \
  DBUS_SESSION_BUS_ADDRESS="$REAL_DBUS_ADDRESS" \
  PULSE_SERVER="$REAL_PULSE_SOCKET" \
  PIPEWIRE_RUNTIME_DIR="$REAL_XDG_RUNTIME_DIR" \
  discord

echo "Cleaning up..."
kill $TUN_PID
ip link del $VETH_HOST
ip netns del $NS
rm -rf /etc/netns/$NS
