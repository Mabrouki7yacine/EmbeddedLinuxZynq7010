#!/bin/sh

[ "$interface" = "eth0" ] || exit 0

STATIC_IP="10.1.1.3/24"

if ! ip -4 addr show dev eth0 | grep -q "inet $STATIC_IP"; then
    ip addr add "$STATIC_IP" dev eth0
fi

exit 0
