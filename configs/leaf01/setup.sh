#!/bin/bash
# leaf01: VXLAN / bridge 作成 (containerlab の exec から実行される)
set -euo pipefail
VTEP=172.16.2.1

add_vni() { # <vni> <server側IF>
  local vni=$1 port=$2
  ip link add br$vni type bridge
  ip link set br$vni addrgenmode none
  ip link add vxlan$vni type vxlan id $vni local $VTEP dstport 4789 nolearning
  ip link set vxlan$vni master br$vni addrgenmode none
  bridge link set dev vxlan$vni learning off   # リモートMACはEVPNだけから学習
  ip link set $port master br$vni addrgenmode none
  ip link set $port up
  ip link set vxlan$vni up
  ip link set br$vni up
}

add_vni 10 eth3
add_vni 20 eth4
add_vni 30 eth5
