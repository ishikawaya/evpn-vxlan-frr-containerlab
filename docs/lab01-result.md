# lab01 結果: EVPN-VXLAN over IPv6 Unnumbered

- 取得日時: 2026-12-19 03:00 UTC
- 環境: Containerlab 0.79.0 / FRR 10.7.1(`quay.io/frrouting/frr:containerlab-10.7.1`)/ カーネル 6.8.0-155-generic
- 出力はすべて稼働中のラボ `evpn-vxlan` から取得した実際のもの。長い出力は折りたたんである

| ノード | ASN | Loopback (VTEP) | 収容サーバ (VNI) |
|---|---|---|---|
| spine01 | 65011 | 172.16.1.1 | - |
| spine02 | 65012 | 172.16.1.2 | - |
| leaf01 | 65021 | 172.16.2.1 | srv11 (10), srv12 (20), srv13 (30) |
| leaf02 | 65022 | 172.16.2.2 | srv22 (20) |
| leaf03 | 65023 | 172.16.2.3 | srv31 (10), srv33 (30) |

## 1. EVPN-VXLAN over IPv6 Unnumbered の設定(FRR)

| 設定 | 役割 |
|---|---|
| `neighbor ethX interface peer-group FABRIC` | IF 名で BGP を張る(unnumbered)。相手のリンクローカルアドレスは RA で見つける |
| `no ipv6 nd suppress-ra` | RA を送信する |
| `neighbor FABRIC remote-as external` | 相手の ASN を個別に書かずに eBGP を張る |
| `no bgp ebgp-requires-policy` | route-map なしで eBGP の経路を送受信する |
| `network 172.16.x.x/32` | VTEP になる loopback を広告する |
| `bgp bestpath as-path multipath-relax` | ASN の異なる 2 台の Spine 経由の経路を ECMP にする |
| `advertise-all-vni`(Leaf のみ) | カーネルの VNI を EVPN で広告する |
| `vni N` / `route-target both 65000:N`(Leaf のみ) | ASN の異なる Leaf 間で RT を揃える |
| `attribute-unchanged next-hop`(Spine のみ) | EVPN 経路の next-hop を Leaf の VTEP のまま中継する |

### leaf01

```
leaf01# show running-config
Building configuration...

Current configuration:
!
frr version 10.7.1_git
frr defaults traditional
hostname leaf01
log syslog informational
service integrated-vtysh-config
!
interface eth1
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth2
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface lo
 ip address 172.16.2.1/32
exit
!
router bgp 65021
 bgp router-id 172.16.2.1
 no bgp ebgp-requires-policy
 no bgp default ipv4-unicast
 bgp bestpath as-path multipath-relax
 neighbor FABRIC peer-group
 neighbor FABRIC remote-as external
 neighbor FABRIC timers 3 9
 neighbor FABRIC timers connect 5
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 !
 address-family ipv4 unicast
  network 172.16.2.1/32
  neighbor FABRIC activate
 exit-address-family
 !
 address-family l2vpn evpn
  neighbor FABRIC activate
  advertise-all-vni
  vni 30
   route-target import 65000:30
   route-target export 65000:30
  exit-vni
  vni 20
   route-target import 65000:20
   route-target export 65000:20
  exit-vni
  vni 10
   route-target import 65000:10
   route-target export 65000:10
  exit-vni
 exit-address-family
exit
!
end
```

### spine01

```
spine01# show running-config
Building configuration...

Current configuration:
!
frr version 10.7.1_git
frr defaults traditional
hostname spine01
log syslog informational
service integrated-vtysh-config
!
interface eth1
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth2
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth3
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface lo
 ip address 172.16.1.1/32
exit
!
router bgp 65011
 bgp router-id 172.16.1.1
 no bgp ebgp-requires-policy
 no bgp default ipv4-unicast
 bgp bestpath as-path multipath-relax
 neighbor FABRIC peer-group
 neighbor FABRIC remote-as external
 neighbor FABRIC timers 3 9
 neighbor FABRIC timers connect 5
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 neighbor eth3 interface peer-group FABRIC
 !
 address-family ipv4 unicast
  network 172.16.1.1/32
  neighbor FABRIC activate
 exit-address-family
 !
 address-family l2vpn evpn
  neighbor FABRIC activate
 exit-address-family
exit
!
end
```

<details><summary>spine02 の running-config</summary>

```
spine02# show running-config
Building configuration...

Current configuration:
!
frr version 10.7.1_git
frr defaults traditional
hostname spine02
log syslog informational
service integrated-vtysh-config
!
interface eth1
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth2
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth3
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface lo
 ip address 172.16.1.2/32
exit
!
router bgp 65012
 bgp router-id 172.16.1.2
 no bgp ebgp-requires-policy
 no bgp default ipv4-unicast
 bgp bestpath as-path multipath-relax
 neighbor FABRIC peer-group
 neighbor FABRIC remote-as external
 neighbor FABRIC timers 3 9
 neighbor FABRIC timers connect 5
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 neighbor eth3 interface peer-group FABRIC
 !
 address-family ipv4 unicast
  network 172.16.1.2/32
  neighbor FABRIC activate
 exit-address-family
 !
 address-family l2vpn evpn
  neighbor FABRIC activate
 exit-address-family
exit
!
end
```

</details>

<details><summary>leaf02 の running-config</summary>

```
leaf02# show running-config
Building configuration...

Current configuration:
!
frr version 10.7.1_git
frr defaults traditional
hostname leaf02
log syslog informational
service integrated-vtysh-config
!
interface eth1
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth2
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface lo
 ip address 172.16.2.2/32
exit
!
router bgp 65022
 bgp router-id 172.16.2.2
 no bgp ebgp-requires-policy
 no bgp default ipv4-unicast
 bgp bestpath as-path multipath-relax
 neighbor FABRIC peer-group
 neighbor FABRIC remote-as external
 neighbor FABRIC timers 3 9
 neighbor FABRIC timers connect 5
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 !
 address-family ipv4 unicast
  network 172.16.2.2/32
  neighbor FABRIC activate
 exit-address-family
 !
 address-family l2vpn evpn
  neighbor FABRIC activate
  advertise-all-vni
  vni 20
   route-target import 65000:20
   route-target export 65000:20
  exit-vni
 exit-address-family
exit
!
end
```

</details>

<details><summary>leaf03 の running-config</summary>

```
leaf03# show running-config
Building configuration...

Current configuration:
!
frr version 10.7.1_git
frr defaults traditional
hostname leaf03
log syslog informational
service integrated-vtysh-config
!
interface eth1
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface eth2
 ipv6 nd ra-interval 10
 no ipv6 nd suppress-ra
exit
!
interface lo
 ip address 172.16.2.3/32
exit
!
router bgp 65023
 bgp router-id 172.16.2.3
 no bgp ebgp-requires-policy
 no bgp default ipv4-unicast
 bgp bestpath as-path multipath-relax
 neighbor FABRIC peer-group
 neighbor FABRIC remote-as external
 neighbor FABRIC timers 3 9
 neighbor FABRIC timers connect 5
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 !
 address-family ipv4 unicast
  network 172.16.2.3/32
  neighbor FABRIC activate
 exit-address-family
 !
 address-family l2vpn evpn
  neighbor FABRIC activate
  advertise-all-vni
  vni 30
   route-target import 65000:30
   route-target export 65000:30
  exit-vni
  vni 10
   route-target import 65000:10
   route-target export 65000:10
  exit-vni
 exit-address-family
exit
!
end
```

</details>

## 2. Linux 側で必要だった設定

### 2.1 sysctl(全ルータ。`evpn-vxlan.clab.yml` の `sysctls:`)

```yaml
      sysctls:
        net.ipv4.ip_forward: 1
        net.ipv6.conf.all.disable_ipv6: 0
        net.ipv6.conf.default.disable_ipv6: 0
        net.ipv6.conf.all.forwarding: 1
        net.ipv4.conf.all.rp_filter: 0
        net.ipv4.conf.default.rp_filter: 0

```

### 2.2 VXLAN / ブリッジ(Leaf。`configs/leafXX/setup.sh`)

VNI ごとに bridge と vxlan を作り、サーバ向け IF を同じ bridge に入れる。
リモートの MAC は EVPN から学習するので、データプレーンでの学習は止める(`nolearning` / `learning off`)。

```bash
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

```

leaf02 は `add_vni 20 eth3`、leaf03 は `add_vni 10 eth3` と `add_vni 30 eth4` で、`VTEP` は各自の loopback。

### 2.3 サーバ(`exec:`。srv11 の例)

```bash
ip addr replace 192.168.10.11/24 dev eth1
ip link set eth1 up
```

### 2.4 MTU

Leaf-サーバ間のリンクは `mtu: 1500` を指定(Containerlab の既定は 9500)。fabric 側は 9500 のままで、VXLAN のヘッダ 50 byte を収容できる。

### 2.5 設定後の状態(leaf01)

```
leaf01:~# sysctl net.ipv4.ip_forward net.ipv6.conf.all.forwarding net.ipv6.conf.all.disable_ipv6 net.ipv4.conf.all.rp_filter net.ipv4.conf.default.rp_filter
net.ipv4.ip_forward = 1
net.ipv6.conf.all.forwarding = 1
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv4.conf.all.rp_filter = 0
net.ipv4.conf.default.rp_filter = 0
```

```
leaf01:~# bridge link
77: eth3@if76: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br10 state forwarding priority 32 cost 2 
63: eth4@if64: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br20 state forwarding priority 32 cost 2 
59: eth5@if60: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br30 state forwarding priority 32 cost 2 
4: vxlan10: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br10 state forwarding priority 32 cost 100 
6: vxlan20: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br20 state forwarding priority 32 cost 100 
8: vxlan30: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 master br30 state forwarding priority 32 cost 100 
```

```
leaf01:~# ip -d link show vxlan10
4: vxlan10: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc noqueue master br10 state UNKNOWN mode DEFAULT group default qlen 1000
    link/ether aa:78:63:f5:b9:14 brd ff:ff:ff:ff:ff:ff promiscuity 1 allmulti 1 minmtu 68 maxmtu 65535 
    vxlan id 10 local 172.16.2.1 srcport 0 0 dstport 4789 ttl auto ageing 300 nolearning 
    bridge_slave state forwarding priority 32 cost 100 hairpin off guard off root_block off fastleave off learning off flood on port_id 0x8001 port_no 0x1 designated_port 32769 designated_cost 0 designated_bridge 8000.AA:78:63:F5:B9:14 designated_root 8000.AA:78:63:F5:B9:14 hold_timer    0.00 message_age_timer    0.00 forward_delay_timer    0.00 topology_change_ack 0 config_pending 0 proxy_arp off proxy_arp_wifi off mcast_router 1 mcast_fast_leave off mcast_flood on bcast_flood on mcast_to_unicast off neigh_suppress off neigh_vlan_suppress off group_fwd_mask 0 group_fwd_mask_str 0x0 vlan_tunnel off isolated off locked off mab off addrgenmode none numtxqueues 1 numrxqueues 1 gso_max_size 65536 gso_max_segs 65535 tso_max_size 65536 tso_max_segs 65535 gro_max_size 65536 gso_ipv4_max_size 65536 gro_ipv4_max_size 65536 
```

```
leaf01:~# ip -br addr
lo               UNKNOWN        127.0.0.1/8 172.16.2.1/32 ::1/128 
eth0@if71        UP             172.20.30.3/24 
br10             UP             
vxlan10          UNKNOWN        
br20             UP             
vxlan20          UNKNOWN        
br30             UP             
vxlan30          UNKNOWN        
eth5@if60        UP             fe80::a8c1:abff:feed:9371/64 
eth4@if64        UP             fe80::a8c1:abff:fe46:fc96/64 
eth2@if66        UP             fe80::a8c1:abff:fead:8314/64 
eth1@if74        UP             fe80::a8c1:abff:feb1:da76/64 
eth3@if76        UP             
```

## 3. BGP neighbor 情報

全セッションが IPv4 unicast / L2VPN EVPN の両方で Established。

```
spine01# show bgp summary

IPv4 Unicast Summary:
BGP router identifier 172.16.1.1, local AS number 65011 VRF default vrf-id 0
BGP table version 15
RIB entries 5, using 800 bytes of memory
Peers 3, using 69 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65021       194       196       15    0    0 00:05:14            2        5 N/A
eth2            4      65022       194       193       15    0    0 00:05:14            4        5 N/A
eth3            4      65023       196       197       15    0    0 00:05:14            2        5 N/A

Total number of neighbors 3

L2VPN EVPN Summary:
BGP router identifier 172.16.1.1, local AS number 65011 VRF default vrf-id 0
BGP table version 0
RIB entries 6, using 960 bytes of memory
Peers 3, using 69 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65021       194       196        9    0    0 00:05:14            9       18 N/A
eth2            4      65022       194       193        9    0    0 00:05:14            3       18 N/A
eth3            4      65023       196       197        9    0    0 00:05:14            6       18 N/A

Total number of neighbors 3
```

```
spine02# show bgp summary

IPv4 Unicast Summary:
BGP router identifier 172.16.1.2, local AS number 65012 VRF default vrf-id 0
BGP table version 14
RIB entries 5, using 800 bytes of memory
Peers 3, using 69 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65021       202       201       14    0    0 00:05:14            4        5 N/A
eth2            4      65022       192       193       14    0    0 00:05:14            2        5 N/A
eth3            4      65023       196       196       14    0    0 00:05:14            4        5 N/A

Total number of neighbors 3

L2VPN EVPN Summary:
BGP router identifier 172.16.1.2, local AS number 65012 VRF default vrf-id 0
BGP table version 0
RIB entries 6, using 960 bytes of memory
Peers 3, using 69 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65021       202       201        9    0    0 00:05:14           18       18 N/A
eth2            4      65022       192       193        9    0    0 00:05:14           18       18 N/A
eth3            4      65023       196       196        9    0    0 00:05:14           18       18 N/A

Total number of neighbors 3
```

```
leaf01# show bgp summary

IPv4 Unicast Summary:
BGP router identifier 172.16.2.1, local AS number 65021 VRF default vrf-id 0
BGP table version 14
RIB entries 5, using 800 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       193       195       14    0    0 00:05:14            3        5 N/A
eth2            4      65012       195       198       14    0    0 00:05:14            3        5 N/A

Total number of neighbors 2

L2VPN EVPN Summary:
BGP router identifier 172.16.2.1, local AS number 65021 VRF default vrf-id 0
BGP table version 0
RIB entries 6, using 960 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       193       195       15    0    0 00:05:14            9       18 N/A
eth2            4      65012       195       198       15    0    0 00:05:14            9       18 N/A

Total number of neighbors 2
```

```
leaf02# show bgp summary

IPv4 Unicast Summary:
BGP router identifier 172.16.2.2, local AS number 65022 VRF default vrf-id 0
BGP table version 18
RIB entries 5, using 800 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       193       195       18    0    0 00:05:14            4        5 N/A
eth2            4      65012       194       195       18    0    0 00:05:14            4        5 N/A

Total number of neighbors 2

L2VPN EVPN Summary:
BGP router identifier 172.16.2.2, local AS number 65022 VRF default vrf-id 0
BGP table version 0
RIB entries 6, using 960 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       193       195       18    0    0 00:05:14           15       18 N/A
eth2            4      65012       194       195       18    0    0 00:05:14           15       18 N/A

Total number of neighbors 2
```

```
leaf03# show bgp summary

IPv4 Unicast Summary:
BGP router identifier 172.16.2.3, local AS number 65023 VRF default vrf-id 0
BGP table version 14
RIB entries 5, using 800 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       194       196       14    0    0 00:05:15            4        5 N/A
eth2            4      65012       195       198       14    0    0 00:05:15            4        5 N/A

Total number of neighbors 2

L2VPN EVPN Summary:
BGP router identifier 172.16.2.3, local AS number 65023 VRF default vrf-id 0
BGP table version 0
RIB entries 6, using 960 bytes of memory
Peers 2, using 46 KiB of memory
Peer groups 1, using 72 bytes of memory

Neighbor        V         AS   MsgRcvd   MsgSent   TblVer  InQ OutQ  Up/Down State/PfxRcd   PfxSnt Desc
eth1            4      65011       194       196       15    0    0 00:05:15           12       18 N/A
eth2            4      65012       195       198       15    0    0 00:05:15           12       18 N/A

Total number of neighbors 2
```

unnumbered の確認: 相手が IPv6 リンクローカルアドレスで表示され、IPv4 経路を IPv6 next-hop で運ぶ `Extended nexthop` が有効になっている。

```
leaf01# show bgp neighbors  (抜粋)
BGP neighbor on eth1: fe80::a8c1:abff:fe15:8e61, remote AS 65011, local AS 65021, external link
  Local Role: undefined
  Remote Role: undefined
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
  Last reset 00:05:16,  Notification sent (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:feb1:da76, Local port: 55178
BGP neighbor on eth2: fe80::a8c1:abff:fe0a:cba7, remote AS 65012, local AS 65021, external link
  Local Role: undefined
  Remote Role: undefined
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
  Last reset 00:05:16,  Notification sent (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:fead:8314, Local port: 36824
```

<details><summary>leaf01: show bgp neighbors(全文)</summary>

```
leaf01# show bgp neighbors
BGP neighbor on eth1: fe80::a8c1:abff:fe15:8e61, remote AS 65011, local AS 65021, external link
  Local Role: undefined
  Remote Role: undefined
Hostname: spine01
 Member of peer-group FABRIC for session parameters
  BGP version 4, remote router ID 172.16.1.1, local router ID 172.16.2.1
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
  Configured hold time is 9 seconds, keepalive interval is 3 seconds
  Configured tcp-mss is 0, synced tcp-mss is 9428
  Configured conditional advertisements interval is 60 seconds
  Neighbor capabilities:
    4 Byte AS: advertised and received
    Extended Message: advertised and received
    AddPath:
      IPv4 Unicast: RX advertised and received
      L2VPN EVPN: RX advertised and received
    Paths-Limit:
      IPv4 Unicast: advertised (0) and received (0)
      L2VPN EVPN: advertised (0) and received (0)
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
    Long-lived Graceful Restart: advertised and received
      Address families by peer:
    Route refresh: advertised and received
    Enhanced Route Refresh: advertised and received
    Address Family IPv4 Unicast: advertised and received
    Address Family L2VPN EVPN: advertised and received
    Hostname Capability: advertised (name: leaf01,domain name: n/a) received (name: spine01,domain name: n/a)
    Version Capability: not advertised not received
    Link-Local Next Hop Capability: not advertised not received
    Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Address families by peer:
            Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Peer has restarted (N-bit is set)
      Address families by peer:
        none
  Graceful restart information:
    End-of-RIB send: IPv4 Unicast, L2VPN EVPN
    End-of-RIB received: IPv4 Unicast, L2VPN EVPN
    Local GR Mode: Helper*
    Remote GR Mode: Helper

    R bit: False
    N bit: True
    Timers:
      Configured Restart Time(sec): 120
      Received Restart Time(sec): 120
      Configured LLGR Stale Path Time(sec): 0
    IPv4 Unicast:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
    L2VPN EVPN:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
  Message statistics:
    Inq depth is 0
    Outq depth is 0
                         Sent       Rcvd
    Opens:                  2          2
    Notifications:          1          0
    Updates:               40         39
    Keepalives:           153        153
    Route Refresh:          0          0
    Capability:             0          0
    Total:                196        194

  Prefix statistics:
    Inbound filtered: 0
    AS-PATH loop: 21
    Originator loop: 0
    Cluster loop: 0
    Invalid next-hop: 0
    Withdrawn: 0
    Attributes discarded: 0

  Minimum time between advertisement runs is 0 seconds
  Update delay timer is 0 seconds (remaining: 0)

 For address family: IPv4 Unicast
  FABRIC peer-group member
  Update group 3, subgroup 5
  Packet Queue length 0
  Community attribute sent to this neighbor(all)
  3 accepted, 5 sent prefixes, 0 received duplicates

 For address family: L2VPN EVPN
  FABRIC peer-group member
  Update group 4, subgroup 6
  Packet Queue length 0
  NEXT_HOP is propagated unchanged to this neighbor
  Community attribute sent to this neighbor(all)
  advertise-all-vni
  9 accepted, 18 sent prefixes, 0 received duplicates

  Connections established 2; dropped 1
  Last reset 00:05:16,  Notification sent (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:feb1:da76, Local port: 55178
Foreign host: fe80::a8c1:abff:fe15:8e61, Foreign port: 179
Nexthop: 172.16.2.1
Nexthop global: fe80::a8c1:abff:feb1:da76
Nexthop local: fe80::a8c1:abff:feb1:da76
BGP connection: shared network
BGP Connect Retry Timer in Seconds: 5
Estimated round trip time: 20 ms
Read thread: on  Write thread: on  FD used: 29

BGP neighbor on eth2: fe80::a8c1:abff:fe0a:cba7, remote AS 65012, local AS 65021, external link
  Local Role: undefined
  Remote Role: undefined
Hostname: spine02
 Member of peer-group FABRIC for session parameters
  BGP version 4, remote router ID 172.16.1.2, local router ID 172.16.2.1
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
  Configured hold time is 9 seconds, keepalive interval is 3 seconds
  Configured tcp-mss is 0, synced tcp-mss is 9428
  Configured conditional advertisements interval is 60 seconds
  Neighbor capabilities:
    4 Byte AS: advertised and received
    Extended Message: advertised and received
    AddPath:
      IPv4 Unicast: RX advertised and received
      L2VPN EVPN: RX advertised and received
    Paths-Limit:
      IPv4 Unicast: advertised (0) and received (0)
      L2VPN EVPN: advertised (0) and received (0)
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
    Long-lived Graceful Restart: advertised and received
      Address families by peer:
    Route refresh: advertised and received
    Enhanced Route Refresh: advertised and received
    Address Family IPv4 Unicast: advertised and received
    Address Family L2VPN EVPN: advertised and received
    Hostname Capability: advertised (name: leaf01,domain name: n/a) received (name: spine02,domain name: n/a)
    Version Capability: not advertised not received
    Link-Local Next Hop Capability: not advertised not received
    Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Address families by peer:
            Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Peer has restarted (N-bit is set)
      Address families by peer:
        none
  Graceful restart information:
    End-of-RIB send: IPv4 Unicast, L2VPN EVPN
    End-of-RIB received: IPv4 Unicast, L2VPN EVPN
    Local GR Mode: Helper*
    Remote GR Mode: Helper

    R bit: False
    N bit: True
    Timers:
      Configured Restart Time(sec): 120
      Received Restart Time(sec): 120
      Configured LLGR Stale Path Time(sec): 0
    IPv4 Unicast:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
    L2VPN EVPN:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
  Message statistics:
    Inq depth is 0
    Outq depth is 0
                         Sent       Rcvd
    Opens:                  3          2
    Notifications:          1          0
    Updates:               40         40
    Keepalives:           155        154
    Route Refresh:          0          0
    Capability:             0          0
    Total:                199        196

  Prefix statistics:
    Inbound filtered: 0
    AS-PATH loop: 22
    Originator loop: 0
    Cluster loop: 0
    Invalid next-hop: 0
    Withdrawn: 0
    Attributes discarded: 0

  Minimum time between advertisement runs is 0 seconds
  Update delay timer is 0 seconds (remaining: 0)

 For address family: IPv4 Unicast
  FABRIC peer-group member
  Update group 3, subgroup 5
  Packet Queue length 0
  Community attribute sent to this neighbor(all)
  3 accepted, 5 sent prefixes, 0 received duplicates

 For address family: L2VPN EVPN
  FABRIC peer-group member
  Update group 4, subgroup 6
  Packet Queue length 0
  NEXT_HOP is propagated unchanged to this neighbor
  Community attribute sent to this neighbor(all)
  advertise-all-vni
  9 accepted, 18 sent prefixes, 0 received duplicates

  Connections established 2; dropped 1
  Last reset 00:05:16,  Notification sent (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:fead:8314, Local port: 36824
Foreign host: fe80::a8c1:abff:fe0a:cba7, Foreign port: 179
Nexthop: 172.16.2.1
Nexthop global: fe80::a8c1:abff:fead:8314
Nexthop local: fe80::a8c1:abff:fead:8314
BGP connection: shared network
BGP Connect Retry Timer in Seconds: 5
Estimated round trip time: 33 ms
Read thread: on  Write thread: on  FD used: 30


```

</details>

<details><summary>spine01: show bgp neighbors(全文)</summary>

```
spine01# show bgp neighbors
BGP neighbor on eth1: fe80::a8c1:abff:feb1:da76, remote AS 65021, local AS 65011, external link
  Local Role: undefined
  Remote Role: undefined
Hostname: leaf01
 Member of peer-group FABRIC for session parameters
  BGP version 4, remote router ID 172.16.2.1, local router ID 172.16.1.1
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
  Configured hold time is 9 seconds, keepalive interval is 3 seconds
  Configured tcp-mss is 0, synced tcp-mss is 9428
  Configured conditional advertisements interval is 60 seconds
  Neighbor capabilities:
    4 Byte AS: advertised and received
    Extended Message: advertised and received
    AddPath:
      IPv4 Unicast: RX advertised and received
      L2VPN EVPN: RX advertised and received
    Paths-Limit:
      IPv4 Unicast: advertised (0) and received (0)
      L2VPN EVPN: advertised (0) and received (0)
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
    Long-lived Graceful Restart: advertised and received
      Address families by peer:
    Route refresh: advertised and received
    Enhanced Route Refresh: advertised and received
    Address Family IPv4 Unicast: advertised and received
    Address Family L2VPN EVPN: advertised and received
    Hostname Capability: advertised (name: spine01,domain name: n/a) received (name: leaf01,domain name: n/a)
    Version Capability: not advertised not received
    Link-Local Next Hop Capability: not advertised not received
    Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Address families by peer:
            Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Peer has restarted (N-bit is set)
      Address families by peer:
        none
  Graceful restart information:
    End-of-RIB send: IPv4 Unicast, L2VPN EVPN
    End-of-RIB received: IPv4 Unicast, L2VPN EVPN
    Local GR Mode: Helper*
    Remote GR Mode: Helper

    R bit: False
    N bit: True
    Timers:
      Configured Restart Time(sec): 120
      Received Restart Time(sec): 120
      Configured LLGR Stale Path Time(sec): 0
    IPv4 Unicast:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
    L2VPN EVPN:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
  Message statistics:
    Inq depth is 0
    Outq depth is 0
                         Sent       Rcvd
    Opens:                  4          2
    Notifications:          1          0
    Updates:               39         40
    Keepalives:           153        153
    Route Refresh:          0          0
    Capability:             0          0
    Total:                197        195

  Prefix statistics:
    Inbound filtered: 0
    AS-PATH loop: 18
    Originator loop: 0
    Cluster loop: 0
    Invalid next-hop: 0
    Withdrawn: 0
    Attributes discarded: 0

  Minimum time between advertisement runs is 0 seconds
  Update delay timer is 0 seconds (remaining: 0)

 For address family: IPv4 Unicast
  FABRIC peer-group member
  Update group 3, subgroup 5
  Packet Queue length 0
  Community attribute sent to this neighbor(all)
  2 accepted, 5 sent prefixes, 0 received duplicates

 For address family: L2VPN EVPN
  FABRIC peer-group member
  Update group 4, subgroup 6
  Packet Queue length 0
  NEXT_HOP is propagated unchanged to this neighbor
  Community attribute sent to this neighbor(all)
  9 accepted, 18 sent prefixes, 0 received duplicates

  Connections established 2; dropped 1
  Last reset 00:05:16,  Notification sent (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:fe15:8e61, Local port: 179
Foreign host: fe80::a8c1:abff:feb1:da76, Foreign port: 55178
Nexthop: 172.16.1.1
Nexthop global: fe80::a8c1:abff:fe15:8e61
Nexthop local: fe80::a8c1:abff:fe15:8e61
BGP connection: shared network
BGP Connect Retry Timer in Seconds: 5
Estimated round trip time: 6 ms
Read thread: on  Write thread: on  FD used: 30

BGP neighbor on eth2: fe80::a8c1:abff:fe36:4296, remote AS 65022, local AS 65011, external link
  Local Role: undefined
  Remote Role: undefined
Hostname: leaf02
 Member of peer-group FABRIC for session parameters
  BGP version 4, remote router ID 172.16.2.2, local router ID 172.16.1.1
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
  Configured hold time is 9 seconds, keepalive interval is 3 seconds
  Configured tcp-mss is 0, synced tcp-mss is 9428
  Configured conditional advertisements interval is 60 seconds
  Neighbor capabilities:
    4 Byte AS: advertised and received
    Extended Message: advertised and received
    AddPath:
      IPv4 Unicast: RX advertised and received
      L2VPN EVPN: RX advertised and received
    Paths-Limit:
      IPv4 Unicast: advertised (0) and received (0)
      L2VPN EVPN: advertised (0) and received (0)
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
    Long-lived Graceful Restart: advertised and received
      Address families by peer:
    Route refresh: advertised and received
    Enhanced Route Refresh: advertised and received
    Address Family IPv4 Unicast: advertised and received
    Address Family L2VPN EVPN: advertised and received
    Hostname Capability: advertised (name: spine01,domain name: n/a) received (name: leaf02,domain name: n/a)
    Version Capability: not advertised not received
    Link-Local Next Hop Capability: not advertised not received
    Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Address families by peer:
            Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Peer has restarted (N-bit is set)
      Address families by peer:
        none
  Graceful restart information:
    End-of-RIB send: IPv4 Unicast, L2VPN EVPN
    End-of-RIB received: IPv4 Unicast, L2VPN EVPN
    Local GR Mode: Helper*
    Remote GR Mode: Helper

    R bit: False
    N bit: True
    Timers:
      Configured Restart Time(sec): 120
      Received Restart Time(sec): 120
      Configured LLGR Stale Path Time(sec): 0
    IPv4 Unicast:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
    L2VPN EVPN:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
  Message statistics:
    Inq depth is 0
    Outq depth is 0
                         Sent       Rcvd
    Opens:                  2          2
    Notifications:          0          2
    Updates:               38         38
    Keepalives:           154        153
    Route Refresh:          0          0
    Capability:             0          0
    Total:                194        195

  Prefix statistics:
    Inbound filtered: 0
    AS-PATH loop: 17
    Originator loop: 0
    Cluster loop: 0
    Invalid next-hop: 0
    Withdrawn: 0
    Attributes discarded: 0

  Minimum time between advertisement runs is 0 seconds
  Update delay timer is 0 seconds (remaining: 0)

 For address family: IPv4 Unicast
  FABRIC peer-group member
  Update group 3, subgroup 5
  Packet Queue length 0
  Community attribute sent to this neighbor(all)
  4 accepted, 5 sent prefixes, 0 received duplicates

 For address family: L2VPN EVPN
  FABRIC peer-group member
  Update group 4, subgroup 6
  Packet Queue length 0
  NEXT_HOP is propagated unchanged to this neighbor
  Community attribute sent to this neighbor(all)
  3 accepted, 18 sent prefixes, 0 received duplicates

  Connections established 2; dropped 1
  Last reset 00:05:16,  Notification received (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:fe5d:18bc, Local port: 179
Foreign host: fe80::a8c1:abff:fe36:4296, Foreign port: 54914
Nexthop: 172.16.1.1
Nexthop global: fe80::a8c1:abff:fe5d:18bc
Nexthop local: fe80::a8c1:abff:fe5d:18bc
BGP connection: shared network
BGP Connect Retry Timer in Seconds: 5
Estimated round trip time: 86 ms
Read thread: on  Write thread: on  FD used: 29

BGP neighbor on eth3: fe80::a8c1:abff:fe39:3c50, remote AS 65023, local AS 65011, external link
  Local Role: undefined
  Remote Role: undefined
Hostname: leaf03
 Member of peer-group FABRIC for session parameters
  BGP version 4, remote router ID 172.16.2.3, local router ID 172.16.1.1
  BGP state = Established, up for 00:05:15
  Last read 00:00:01, Last write 00:00:01
  Hold time is 9 seconds, keepalive interval is 3 seconds
  Configured hold time is 9 seconds, keepalive interval is 3 seconds
  Configured tcp-mss is 0, synced tcp-mss is 9428
  Configured conditional advertisements interval is 60 seconds
  Neighbor capabilities:
    4 Byte AS: advertised and received
    Extended Message: advertised and received
    AddPath:
      IPv4 Unicast: RX advertised and received
      L2VPN EVPN: RX advertised and received
    Paths-Limit:
      IPv4 Unicast: advertised (0) and received (0)
      L2VPN EVPN: advertised (0) and received (0)
    Extended nexthop: advertised and received
      Address families by peer:
                   IPv4 Unicast
    Long-lived Graceful Restart: advertised and received
      Address families by peer:
    Route refresh: advertised and received
    Enhanced Route Refresh: advertised and received
    Address Family IPv4 Unicast: advertised and received
    Address Family L2VPN EVPN: advertised and received
    Hostname Capability: advertised (name: spine01,domain name: n/a) received (name: leaf03,domain name: n/a)
    Version Capability: not advertised not received
    Link-Local Next Hop Capability: not advertised not received
    Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Address families by peer:
            Graceful Restart Capability: advertised and received
      Remote Restart timer is 120 seconds
      Peer has restarted (N-bit is set)
      Address families by peer:
        none
  Graceful restart information:
    End-of-RIB send: IPv4 Unicast, L2VPN EVPN
    End-of-RIB received: IPv4 Unicast, L2VPN EVPN
    Local GR Mode: Helper*
    Remote GR Mode: Helper

    R bit: False
    N bit: True
    Timers:
      Configured Restart Time(sec): 120
      Received Restart Time(sec): 120
      Configured LLGR Stale Path Time(sec): 0
    IPv4 Unicast:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
    L2VPN EVPN:
      F bit: False
      End-of-RIB sent: Yes
      End-of-RIB sent after update: Yes
      End-of-RIB received: Yes
      Timers:
        Configured Stale Path Time(sec): 360
        LLGR Stale Path Time(sec): 0
  Message statistics:
    Inq depth is 0
    Outq depth is 0
                         Sent       Rcvd
    Opens:                  5          2
    Notifications:          0          2
    Updates:               39         40
    Keepalives:           154        153
    Route Refresh:          0          0
    Capability:             0          0
    Total:                198        197

  Prefix statistics:
    Inbound filtered: 0
    AS-PATH loop: 20
    Originator loop: 0
    Cluster loop: 0
    Invalid next-hop: 0
    Withdrawn: 0
    Attributes discarded: 0

  Minimum time between advertisement runs is 0 seconds
  Update delay timer is 0 seconds (remaining: 0)

 For address family: IPv4 Unicast
  FABRIC peer-group member
  Update group 3, subgroup 5
  Packet Queue length 0
  Community attribute sent to this neighbor(all)
  2 accepted, 5 sent prefixes, 0 received duplicates

 For address family: L2VPN EVPN
  FABRIC peer-group member
  Update group 4, subgroup 6
  Packet Queue length 0
  NEXT_HOP is propagated unchanged to this neighbor
  Community attribute sent to this neighbor(all)
  6 accepted, 18 sent prefixes, 0 received duplicates

  Connections established 2; dropped 1
  Last reset 00:05:16,  Notification received (Hold Timer Expired)
  External BGP neighbor may be up to 1 hops away.
Local host: fe80::a8c1:abff:fe75:6d50, Local port: 179
Foreign host: fe80::a8c1:abff:fe39:3c50, Foreign port: 58258
Nexthop: 172.16.1.1
Nexthop global: fe80::a8c1:abff:fe75:6d50
Nexthop local: fe80::a8c1:abff:fe75:6d50
BGP connection: shared network
BGP Connect Retry Timer in Seconds: 5
Estimated round trip time: 20 ms
Read thread: on  Write thread: on  FD used: 31


```

</details>

> **補足: セッションが一度張り直されている**
> デプロイは 02:49 だが、02:55:45 に全セッションが `Hold Timer Expired` で切れ、直後に自動で復旧した。
> 全ノードの watchfrr が 02:55:42 に約 238 秒の遅延を同時に記録しており、VM 全体が一時停止した(ホスト PC のスリープなど)ためと推測される。Hold Timer は 9 秒に設定している。

## 4. 受信した経路情報

### 4.1 neighbor から受信した経路(leaf01)

受信後に有効となった経路。同じ宛先を spine01(eth1)と spine02(eth2)の両方から受け取っている。

```
leaf01# show bgp ipv4 unicast neighbors eth1 routes
BGP table version is 14, local router ID is 172.16.2.1, vrf id 0
Default local pref 100, local AS 65021
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Nexthop codes: @NNN nexthop's vrf id, < announce-nh-self
Origin codes:  i - IGP, e - EGP, ? - incomplete
RPKI validation codes: V valid, I invalid, N Not found

     Network          Next Hop            Metric LocPrf Weight Path
 *>  172.16.1.1/32    eth1                     0             0 65011 i
 *>  172.16.2.2/32    eth1                                   0 65011 65022 i
 *>  172.16.2.3/32    eth1                                   0 65011 65023 i

Displayed 3 routes and 7 total paths
```

```
leaf01# show bgp ipv4 unicast neighbors eth2 routes
BGP table version is 14, local router ID is 172.16.2.1, vrf id 0
Default local pref 100, local AS 65021
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Nexthop codes: @NNN nexthop's vrf id, < announce-nh-self
Origin codes:  i - IGP, e - EGP, ? - incomplete
RPKI validation codes: V valid, I invalid, N Not found

     Network          Next Hop            Metric LocPrf Weight Path
 *>  172.16.1.2/32    eth2                     0             0 65012 i
 *=  172.16.2.2/32    eth2                                   0 65012 65022 i
 *=  172.16.2.3/32    eth2                                   0 65012 65023 i

Displayed 3 routes and 7 total paths
```

```
leaf01# show bgp l2vpn evpn neighbors eth1 routes
BGP table version is 9, local router ID is 172.16.2.1
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
Route Distinguisher: 172.16.2.2:2
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f]
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.2]
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.3:2
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.3:3
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3]
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8

Displayed 9 out of 27 total prefixes
```

```
leaf01# show bgp l2vpn evpn neighbors eth2 routes
BGP table version is 9, local router ID is 172.16.2.1
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
Route Distinguisher: 172.16.2.2:2
 *=  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f]
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
 *=  [3]:[0]:[32]:[172.16.2.2]
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.3:2
 *=  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.3:3
 *=  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3]
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8

Displayed 9 out of 27 total prefixes
```

### 4.2 各 Leaf のルーティングテーブル

loopback 宛の IPv4 経路の next-hop が、IPv6 リンクローカルアドレスになっている。

```
leaf01# show ip route bgp
Codes: K - kernel route, C - connected, L - local, S - static,
       R - RIP, O - OSPF, I - IS-IS, B - BGP, E - EIGRP, N - NHRP,
       T - Table, v - VNC, V - VNC-Direct, A - Babel, F - PBR,
       f - OpenFabric, t - Table-Direct,
       > - selected route, * - FIB route, q - queued, r - rejected, b - backup
       t - trapped, o - offload failure

IPv4 unicast VRF default:
B>* 172.16.1.1/32 [20/0] via fe80::a8c1:abff:fe15:8e61, eth1, weight 1, 00:05:15
B>* 172.16.1.2/32 [20/0] via fe80::a8c1:abff:fe0a:cba7, eth2, weight 1, 00:05:15
B>* 172.16.2.2/32 [20/0] via fe80::a8c1:abff:fe0a:cba7, eth2, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe15:8e61, eth1, weight 1, 00:05:15
B>* 172.16.2.3/32 [20/0] via fe80::a8c1:abff:fe0a:cba7, eth2, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe15:8e61, eth1, weight 1, 00:05:15
```

```
leaf02# show ip route bgp
Codes: K - kernel route, C - connected, L - local, S - static,
       R - RIP, O - OSPF, I - IS-IS, B - BGP, E - EIGRP, N - NHRP,
       T - Table, v - VNC, V - VNC-Direct, A - Babel, F - PBR,
       f - OpenFabric, t - Table-Direct,
       > - selected route, * - FIB route, q - queued, r - rejected, b - backup
       t - trapped, o - offload failure

IPv4 unicast VRF default:
B>* 172.16.1.1/32 [20/0] via fe80::a8c1:abff:fe5d:18bc, eth1, weight 1, 00:05:15
B>* 172.16.1.2/32 [20/0] via fe80::a8c1:abff:fe45:3c50, eth2, weight 1, 00:05:15
B>* 172.16.2.1/32 [20/0] via fe80::a8c1:abff:fe45:3c50, eth2, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe5d:18bc, eth1, weight 1, 00:05:15
B>* 172.16.2.3/32 [20/0] via fe80::a8c1:abff:fe45:3c50, eth2, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe5d:18bc, eth1, weight 1, 00:05:15
```

```
leaf03# show ip route bgp
Codes: K - kernel route, C - connected, L - local, S - static,
       R - RIP, O - OSPF, I - IS-IS, B - BGP, E - EIGRP, N - NHRP,
       T - Table, v - VNC, V - VNC-Direct, A - Babel, F - PBR,
       f - OpenFabric, t - Table-Direct,
       > - selected route, * - FIB route, q - queued, r - rejected, b - backup
       t - trapped, o - offload failure

IPv4 unicast VRF default:
B>* 172.16.1.1/32 [20/0] via fe80::a8c1:abff:fe75:6d50, eth1, weight 1, 00:05:15
B>* 172.16.1.2/32 [20/0] via fe80::a8c1:abff:fe8b:8461, eth2, weight 1, 00:05:15
B>* 172.16.2.1/32 [20/0] via fe80::a8c1:abff:fe75:6d50, eth1, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe8b:8461, eth2, weight 1, 00:05:15
B>* 172.16.2.2/32 [20/0] via fe80::a8c1:abff:fe75:6d50, eth1, weight 1, 00:05:15
  *                      via fe80::a8c1:abff:fe8b:8461, eth2, weight 1, 00:05:15
```

<details><summary>leaf02: BGP テーブル(IPv4 / EVPN)</summary>

```
leaf02# show bgp ipv4 unicast
BGP table version is 18, local router ID is 172.16.2.2, vrf id 0
Default local pref 100, local AS 65022
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Nexthop codes: @NNN nexthop's vrf id, < announce-nh-self
Origin codes:  i - IGP, e - EGP, ? - incomplete
RPKI validation codes: V valid, I invalid, N Not found

     Network          Next Hop            Metric LocPrf Weight Path
 *>  172.16.1.1/32    eth1                     0             0 65011 i
 *                    eth2                                   0 65012 65021 65011 i
 *>  172.16.1.2/32    eth2                     0             0 65012 i
 *                    eth1                                   0 65011 65021 65012 i
 *>  172.16.2.1/32    eth2                                   0 65012 65021 i
 *=                   eth1                                   0 65011 65021 i
 *>  172.16.2.2/32    0.0.0.0                  0         32768 i
 *>  172.16.2.3/32    eth2                                   0 65012 65023 i
 *=                   eth1                                   0 65011 65023 i

Displayed 5 routes and 9 total paths
```

```
leaf02# show bgp l2vpn evpn route
BGP table version is 18, local router ID is 172.16.2.2
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
                    Extended Community
Route Distinguisher: 172.16.2.1:2
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:95:7f:54] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54]:[128]:[fe80::a8c1:abff:fe95:7f54] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:95:7f:54]:[128]:[fe80::a8c1:abff:fe95:7f54] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.1:3
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1]:[128]:[fe80::a8c1:abff:fe7d:ffd1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1]:[128]:[fe80::a8c1:abff:fe7d:ffd1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.1:4
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:69:23:24] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24]:[128]:[fe80::a8c1:abff:fe69:2324] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:69:23:24]:[128]:[fe80::a8c1:abff:fe69:2324] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
Route Distinguisher: 172.16.2.2:2
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] RD 172.16.2.2:2
                    172.16.2.2                         32768 i
                    ET:8 RT:65000:20
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] RD 172.16.2.2:2
                    172.16.2.2                         32768 i
                    ET:8 RT:65000:20
 *>  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                         32768 i
                    ET:8 RT:65000:20
Route Distinguisher: 172.16.2.3:2
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] RD 172.16.2.3:2
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] RD 172.16.2.3:2
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] RD 172.16.2.3:2
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] RD 172.16.2.3:2
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.3:3
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8

Displayed 18 prefixes (33 paths)
```

</details>

<details><summary>leaf03: BGP テーブル(IPv4 / EVPN)</summary>

```
leaf03# show bgp ipv4 unicast
BGP table version is 14, local router ID is 172.16.2.3, vrf id 0
Default local pref 100, local AS 65023
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Nexthop codes: @NNN nexthop's vrf id, < announce-nh-self
Origin codes:  i - IGP, e - EGP, ? - incomplete
RPKI validation codes: V valid, I invalid, N Not found

     Network          Next Hop            Metric LocPrf Weight Path
 *>  172.16.1.1/32    eth1                     0             0 65011 i
 *                    eth2                                   0 65012 65021 65011 i
 *>  172.16.1.2/32    eth2                     0             0 65012 i
 *                    eth1                                   0 65011 65021 65012 i
 *>  172.16.2.1/32    eth1                                   0 65011 65021 i
 *=                   eth2                                   0 65012 65021 i
 *>  172.16.2.2/32    eth1                                   0 65011 65022 i
 *=                   eth2                                   0 65012 65022 i
 *>  172.16.2.3/32    0.0.0.0                  0         32768 i

Displayed 5 routes and 9 total paths
```

```
leaf03# show bgp l2vpn evpn route
BGP table version is 15, local router ID is 172.16.2.3
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
                    Extended Community
Route Distinguisher: 172.16.2.1:2
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:95:7f:54] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54]:[128]:[fe80::a8c1:abff:fe95:7f54] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:95:7f:54]:[128]:[fe80::a8c1:abff:fe95:7f54] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:10 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.1:3
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1]:[128]:[fe80::a8c1:abff:fe7d:ffd1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1]:[128]:[fe80::a8c1:abff:fe7d:ffd1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:20 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.1:4
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:69:23:24] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24]:[128]:[fe80::a8c1:abff:fe69:2324] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:69:23:24]:[128]:[fe80::a8c1:abff:fe69:2324] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                             0 65011 65021 i
                    RT:65000:30 ET:8
 *=  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                             0 65012 65021 i
                    RT:65000:30 ET:8
Route Distinguisher: 172.16.2.2:2
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] RD 172.16.2.2:2
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] RD 172.16.2.2:2
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] RD 172.16.2.2:2
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *=  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] RD 172.16.2.2:2
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *=  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.3:2
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] RD 172.16.2.3:2
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:10
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] RD 172.16.2.3:2
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:10
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:10
Route Distinguisher: 172.16.2.3:3
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] RD 172.16.2.3:3
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:30
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] RD 172.16.2.3:3
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:30
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                         32768 i
                    ET:8 RT:65000:30

Displayed 18 prefixes (30 paths)
```

</details>

<details><summary>spine01: BGP テーブル(IPv4 / EVPN)</summary>

```
spine01# show bgp ipv4 unicast
BGP table version is 15, local router ID is 172.16.1.1, vrf id 0
Default local pref 100, local AS 65011
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Nexthop codes: @NNN nexthop's vrf id, < announce-nh-self
Origin codes:  i - IGP, e - EGP, ? - incomplete
RPKI validation codes: V valid, I invalid, N Not found

     Network          Next Hop            Metric LocPrf Weight Path
 *>  172.16.1.1/32    0.0.0.0                  0         32768 i
 *>  172.16.1.2/32    eth1                                   0 65021 65012 i
 *=                   eth2                                   0 65022 65012 i
 *=                   eth3                                   0 65023 65012 i
 *>  172.16.2.1/32    eth1                     0             0 65021 i
 *                    eth2                                   0 65022 65012 65021 i
 *>  172.16.2.2/32    eth2                     0             0 65022 i
 *>  172.16.2.3/32    eth3                     0             0 65023 i
 *                    eth2                                   0 65022 65012 65023 i

Displayed 5 routes and 9 total paths
```

```
spine01# show bgp l2vpn evpn route
BGP table version is 9, local router ID is 172.16.1.1
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
                    Extended Community
Route Distinguisher: 172.16.2.1:2
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54] RD 172.16.2.1:2
                    172.16.2.1                             0 65021 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:95:7f:54]:[128]:[fe80::a8c1:abff:fe95:7f54] RD 172.16.2.1:2
                    172.16.2.1                             0 65021 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                             0 65021 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.1:3
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1] RD 172.16.2.1:3
                    172.16.2.1                             0 65021 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:7d:ff:d1]:[128]:[fe80::a8c1:abff:fe7d:ffd1] RD 172.16.2.1:3
                    172.16.2.1                             0 65021 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                             0 65021 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.1:4
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24] RD 172.16.2.1:4
                    172.16.2.1                             0 65021 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:69:23:24]:[128]:[fe80::a8c1:abff:fe69:2324] RD 172.16.2.1:4
                    172.16.2.1                             0 65021 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                             0 65021 i
                    RT:65000:30 ET:8
Route Distinguisher: 172.16.2.2:2
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] RD 172.16.2.2:2
                    172.16.2.2                             0 65022 i
                    RT:65000:20 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] RD 172.16.2.2:2
                    172.16.2.2                             0 65022 i
                    RT:65000:20 ET:8
 *>  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                             0 65022 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.3:2
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] RD 172.16.2.3:2
                    172.16.2.3                             0 65023 i
                    RT:65000:10 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] RD 172.16.2.3:2
                    172.16.2.3                             0 65023 i
                    RT:65000:10 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                             0 65023 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.3:3
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65023 i
                    RT:65000:30 ET:8
 *>  [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] RD 172.16.2.3:3
                    172.16.2.3                             0 65023 i
                    RT:65000:30 ET:8
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                             0 65023 i
                    RT:65000:30 ET:8

Displayed 18 prefixes (18 paths)
```

</details>

## 5. 受信した経路情報(詳細)

### 5.1 IPv4: leaf03 の loopback(leaf01)

```
leaf01# show bgp ipv4 unicast 172.16.2.3/32
BGP routing table entry for 172.16.2.3/32, version 13
Paths: (2 available, best #1, table default)
  Advertised to peers:
  eth1 eth2
  65011 65023
    fe80::a8c1:abff:fe15:8e61 from eth1 (172.16.1.1)
    (fe80::a8c1:abff:fe15:8e61) (used)
      Origin IGP, valid, external, multipath, best (Router ID)
      Last update: Sat Dec 19 02:55:45 2026
  65012 65023
    fe80::a8c1:abff:fe0a:cba7 from eth2 (172.16.1.2)
    (fe80::a8c1:abff:fe0a:cba7) (used)
      Origin IGP, valid, external, multipath
      Last update: Sat Dec 19 02:55:45 2026
```

### 5.2 EVPN: leaf02 / leaf03 から受信した経路(leaf01)

- **Type-2**: サーバの MAC。たとえば `aa:c1:ab:c7:b5:0d` は srv31
- **Type-3**: IMET。BUM トラフィックの複製先になる VTEP(`PMSI Tunnel Type: Ingress Replication`)
- next-hop は Spine ではなく、Leaf の VTEP のまま
- Type-2 の IP は IPv6 リンクローカルだけで、サーバの IPv4 アドレスは載っていない。L2 のみの構成なので、MAC が載っていれば転送できる

自分が生成した経路(RD `172.16.2.1:*`)は除いた。

```
leaf01# show bgp l2vpn evpn route detail  (リモート RD のみ抜粋)
Route Distinguisher: 172.16.2.2:2
BGP routing table entry for 172.16.2.2:2:[2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] VNI 20
  65011 65022
    172.16.2.2 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f] VNI 20
  65012 65022
    172.16.2.2 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.2:2:[2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] VNI 20
  65011 65022
    172.16.2.2 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:f6:e1:3f]:[128]:[fe80::a8c1:abff:fef6:e13f] VNI 20
  65012 65022
    172.16.2.2 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.2:2:[3]:[0]:[32]:[172.16.2.2]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [3]:[0]:[32]:[172.16.2.2]
  65011 65022
    172.16.2.2 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 20 ID:172.16.2.2
  Route [3]:[0]:[32]:[172.16.2.2]
  65012 65022
    172.16.2.2 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:20 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 20 ID:172.16.2.2
Route Distinguisher: 172.16.2.3:2
BGP routing table entry for 172.16.2.3:2:[2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] VNI 10
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d] VNI 10
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.3:2:[2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] VNI 10
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:c7:b5:0d]:[128]:[fe80::a8c1:abff:fec7:b50d] VNI 10
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.3:2:[3]:[0]:[32]:[172.16.2.3]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [3]:[0]:[32]:[172.16.2.3]
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 10 ID:172.16.2.3
  Route [3]:[0]:[32]:[172.16.2.3]
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:10 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 10 ID:172.16.2.3
Route Distinguisher: 172.16.2.3:3
BGP routing table entry for 172.16.2.3:3:[2]:[0]:[48]:[aa:c1:ab:0e:09:d7]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] VNI 30
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:0e:09:d7] VNI 30
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.3:3:[2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] VNI 30
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
  Route [2]:[0]:[48]:[aa:c1:ab:0e:09:d7]:[128]:[fe80::a8c1:abff:fe0e:9d7] VNI 30
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
BGP routing table entry for 172.16.2.3:3:[3]:[0]:[32]:[172.16.2.3]
Paths: (2 available, best #1)
  Advertised to peers:
  eth1 eth2
  Route [3]:[0]:[32]:[172.16.2.3]
  65011 65023
    172.16.2.3 from eth1 (172.16.1.1)
      Origin IGP, valid, external, multipath, best (Router ID)
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 30 ID:172.16.2.3
  Route [3]:[0]:[32]:[172.16.2.3]
  65012 65023
    172.16.2.3 from eth2 (172.16.1.2)
      Origin IGP, valid, external, multipath
      Extended Community: RT:65000:30 ET:8
      Last update: Sat Dec 19 02:55:44 2026
      PMSI Tunnel Type: Ingress Replication, label: 30 ID:172.16.2.3

Displayed 18 prefixes (27 paths)
```

### 5.3 EVPN から反映された状態(leaf01)

```
leaf01# show evpn vni detail
VNI: 10
 Type: L2
 Vlan: 1
 Bridge: br10
 Tenant VRF: default
 VxLAN interface: vxlan10
 VxLAN ifIndex: 4
 SVI interface: br10
 SVI ifIndex: 3
 Local VTEP IP: 172.16.2.1
 Mcast group: 0.0.0.0
 Remote VTEPs for this VNI:
  172.16.2.3 flood: HER
 Number of MACs (local and remote) known for this VNI: 2
 Number of ARPs (IPv4 and IPv6, local and remote) known for this VNI: 2
 Advertise-gw-macip: No
 Advertise-svi-macip: No

VNI: 30
 Type: L2
 Vlan: 1
 Bridge: br30
 Tenant VRF: default
 VxLAN interface: vxlan30
 VxLAN ifIndex: 8
 SVI interface: br30
 SVI ifIndex: 7
 Local VTEP IP: 172.16.2.1
 Mcast group: 0.0.0.0
 Remote VTEPs for this VNI:
  172.16.2.3 flood: HER
 Number of MACs (local and remote) known for this VNI: 2
 Number of ARPs (IPv4 and IPv6, local and remote) known for this VNI: 2
 Advertise-gw-macip: No
 Advertise-svi-macip: No

VNI: 20
 Type: L2
 Vlan: 1
 Bridge: br20
 Tenant VRF: default
 VxLAN interface: vxlan20
 VxLAN ifIndex: 6
 SVI interface: br20
 SVI ifIndex: 5
 Local VTEP IP: 172.16.2.1
 Mcast group: 0.0.0.0
 Remote VTEPs for this VNI:
  172.16.2.2 flood: HER
 Number of MACs (local and remote) known for this VNI: 2
 Number of ARPs (IPv4 and IPv6, local and remote) known for this VNI: 2
 Advertise-gw-macip: No
 Advertise-svi-macip: No

```

```
leaf01# show evpn mac vni all

VNI 10 #MACs (local and remote) 2

Flags: N=sync-neighs, I=local-inactive, P=peer-active, X=peer-proxy
MAC               Type   Flags Intf/Remote ES/VTEP                     VLAN  Seq #'s
aa:c1:ab:c7:b5:0d remote       172.16.2.3                                    0/0
aa:c1:ab:95:7f:54 local        eth3                                          0/0

VNI 30 #MACs (local and remote) 2

Flags: N=sync-neighs, I=local-inactive, P=peer-active, X=peer-proxy
MAC               Type   Flags Intf/Remote ES/VTEP                     VLAN  Seq #'s
aa:c1:ab:69:23:24 local        eth5                                          0/0
aa:c1:ab:0e:09:d7 remote       172.16.2.3                                    0/0

VNI 20 #MACs (local and remote) 2

Flags: N=sync-neighs, I=local-inactive, P=peer-active, X=peer-proxy
MAC               Type   Flags Intf/Remote ES/VTEP                     VLAN  Seq #'s
aa:c1:ab:f6:e1:3f remote       172.16.2.2                                    0/0
aa:c1:ab:7d:ff:d1 local        eth4                                          0/0
```

```
leaf01:~# bridge fdb show dev vxlan10
aa:c1:ab:c7:b5:0d vlan 1 extern_learn master br10 
aa:c1:ab:c7:b5:0d extern_learn master br10 
aa:78:63:f5:b9:14 vlan 1 master br10 permanent
aa:78:63:f5:b9:14 master br10 permanent
00:00:00:00:00:00 dst 172.16.2.3 self permanent
aa:c1:ab:c7:b5:0d dst 172.16.2.3 self extern_learn 
```

```
leaf01:~# bridge fdb show dev vxlan20
aa:c1:ab:f6:e1:3f vlan 1 extern_learn master br20 
aa:c1:ab:f6:e1:3f extern_learn master br20 
ea:e8:a1:5f:d7:a4 vlan 1 master br20 permanent
ea:e8:a1:5f:d7:a4 master br20 permanent
00:00:00:00:00:00 dst 172.16.2.2 self permanent
aa:c1:ab:f6:e1:3f dst 172.16.2.2 self extern_learn 
```

```
leaf01:~# bridge fdb show dev vxlan30
aa:c1:ab:0e:09:d7 vlan 1 extern_learn master br30 
aa:c1:ab:0e:09:d7 extern_learn master br30 
ce:d3:37:d6:51:21 vlan 1 master br30 permanent
ce:d3:37:d6:51:21 master br30 permanent
00:00:00:00:00:00 dst 172.16.2.3 self permanent
aa:c1:ab:0e:09:d7 dst 172.16.2.3 self extern_learn 
```

## 6. 同セグメントのサーバ間通信(ICMP 3 回)

どれも Leaf をまたぐ VXLAN 経由の通信で、全て損失 0%。

### VNI 10: srv11 (leaf01) → srv31 (leaf03)

```
srv11:~# ping -c 3 192.168.10.31
PING 192.168.10.31 (192.168.10.31) 56(84) bytes of data.
64 bytes from 192.168.10.31: icmp_seq=1 ttl=64 time=0.129 ms
64 bytes from 192.168.10.31: icmp_seq=2 ttl=64 time=0.100 ms
64 bytes from 192.168.10.31: icmp_seq=3 ttl=64 time=0.103 ms

--- 192.168.10.31 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2059ms
rtt min/avg/max/mdev = 0.100/0.110/0.129/0.013 ms
```

### VNI 20: srv12 (leaf01) → srv22 (leaf02)

```
srv12:~# ping -c 3 192.168.20.22
PING 192.168.20.22 (192.168.20.22) 56(84) bytes of data.
64 bytes from 192.168.20.22: icmp_seq=1 ttl=64 time=0.121 ms
64 bytes from 192.168.20.22: icmp_seq=2 ttl=64 time=0.201 ms
64 bytes from 192.168.20.22: icmp_seq=3 ttl=64 time=0.105 ms

--- 192.168.20.22 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2037ms
rtt min/avg/max/mdev = 0.105/0.142/0.201/0.042 ms
```

### VNI 30: srv13 (leaf01) → srv33 (leaf03)

```
srv13:~# ping -c 3 192.168.30.33
PING 192.168.30.33 (192.168.30.33) 56(84) bytes of data.
64 bytes from 192.168.30.33: icmp_seq=1 ttl=64 time=0.748 ms
64 bytes from 192.168.30.33: icmp_seq=2 ttl=64 time=0.108 ms
64 bytes from 192.168.30.33: icmp_seq=3 ttl=64 time=0.105 ms

--- 192.168.30.33 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2042ms
rtt min/avg/max/mdev = 0.105/0.320/0.748/0.302 ms
```

## 7. マルチホームに関する設定と show 結果

| 種類 | この構成 |
|---|---|
| Leaf が 2 台の Spine につながるマルチホーム(アンダーレイの ECMP) | **あり** |
| サーバが複数の Leaf につながるマルチホーム(EVPN Multihoming / ESI-LAG) | **なし**。各サーバは Leaf 1 台に 1 本で接続 |

### 7.1 Leaf-Spine 間の ECMP

設定で効いているのは次の 1 行。spine01(65011)と spine02(65012)は ASN が違い、AS-path の中身が一致しないため、これがないと ECMP にならない。

```
router bgp 65021
 bgp bestpath as-path multipath-relax
```

BGP では 2 経路とも `multipath`(5.1 の出力)、RIB とカーネルでも next-hop が 2 つ入っている。

```
leaf01# show ip route 172.16.2.3/32
Routing entry for 172.16.2.3/32
  Known via "bgp", distance 20, metric 0, best
  Last update 00:05:24 ago
  Flags: Selected 
  Status: Installed 
  * fe80::a8c1:abff:fe0a:cba7, via eth2, weight 1
  * fe80::a8c1:abff:fe15:8e61, via eth1, weight 1

```

```
leaf01:~# ip route show 172.16.2.3
172.16.2.3 nhid 19 proto bgp metric 20 
	nexthop via inet6 fe80::a8c1:abff:fe0a:cba7 dev eth2 weight 1 
	nexthop via inet6 fe80::a8c1:abff:fe15:8e61 dev eth1 weight 1 
```

```
leaf01:~# ip nexthop
id 14 via fe80::a8c1:abff:fe0a:cba7 dev eth2 scope link proto zebra 
id 19 group 14/20 proto zebra 
id 20 via fe80::a8c1:abff:fe15:8e61 dev eth1 scope link proto zebra 
```

EVPN 経路も 2 台の Spine から受信している(`*>` が best、`*=` が multipath)。

```
leaf01# show bgp l2vpn evpn route type multicast
BGP table version is 4, local router ID is 172.16.2.1
Status codes:  s suppressed, d damped, h history, u unsorted, * valid, > best, = multipath,
               i internal, r RIB-failure, S Stale, R Removed
Origin codes:  i - IGP, e - EGP, ? - incomplete
EVPN type-1 prefix: [1]:[EthTag]:[ESI]:[IPlen]:[VTEP-IP]:[Frag-id]
EVPN type-2 prefix: [2]:[EthTag]:[MAClen]:[MAC]:[IPlen]:[IP]
EVPN type-3 prefix: [3]:[EthTag]:[IPlen]:[OrigIP]
EVPN type-4 prefix: [4]:[ESI]:[IPlen]:[OrigIP]
EVPN type-5 prefix: [5]:[EthTag]:[IPlen]:[IP]

   Network          Next Hop            Metric LocPrf Weight Path
                    Extended Community
Route Distinguisher: 172.16.2.1:2
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:2
                    172.16.2.1                         32768 i
                    ET:8 RT:65000:10
Route Distinguisher: 172.16.2.1:3
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:3
                    172.16.2.1                         32768 i
                    ET:8 RT:65000:20
Route Distinguisher: 172.16.2.1:4
 *>  [3]:[0]:[32]:[172.16.2.1] RD 172.16.2.1:4
                    172.16.2.1                         32768 i
                    ET:8 RT:65000:30
Route Distinguisher: 172.16.2.2:2
 *>  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                             0 65011 65022 i
                    RT:65000:20 ET:8
 *=  [3]:[0]:[32]:[172.16.2.2] RD 172.16.2.2:2
                    172.16.2.2                             0 65012 65022 i
                    RT:65000:20 ET:8
Route Distinguisher: 172.16.2.3:2
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:10 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:2
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:10 ET:8
Route Distinguisher: 172.16.2.3:3
 *>  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                             0 65011 65023 i
                    RT:65000:30 ET:8
 *=  [3]:[0]:[32]:[172.16.2.3] RD 172.16.2.3:3
                    172.16.2.3                             0 65012 65023 i
                    RT:65000:30 ET:8

Displayed 6 prefixes (9 paths) (of requested type)
```

どちらの Spine を通るかはフローのハッシュで決まる。`0` は L3(送信元 / 宛先 IP)だけで計算する設定なので、同じ Leaf 間の VXLAN 通信は片方の Spine に偏る。`1`(L4 も使用)にすると、VXLAN の送信元 UDP ポートによって分散できる。今回は既定値のまま。

```
leaf01:~# sysctl net.ipv4.fib_multipath_hash_policy
net.ipv4.fib_multipath_hash_policy = 0
```

### 7.2 EVPN Multihoming(ESI)

Ethernet Segment は設定していないので、空になる。Type-1(EAD)/ Type-4(ES)経路も無い。

```
leaf01# show evpn es
Type: B bypass, L local, R remote, N non-DF
ESI                            Type ES-IF                 State VTEPs
```

```
leaf01# show bgp l2vpn evpn es
ES Flags: B - bypass, L local, R remote, I inconsistent
VTEP Flags: E ESR/Type-4, A active nexthop
ESI                            Flags RD                    #VNIs    VTEPs
```

```
leaf01# show bgp l2vpn evpn route type ead
No EVPN prefixes (of requested type) exist
```

```
leaf01# show bgp l2vpn evpn route type es
No EVPN prefixes (of requested type) exist
```

試す場合は、サーバを 2 台の Leaf に LACP bond で接続し、Leaf 側の bond に `evpn mh es-id` と `evpn mh es-sys-mac` を設定する。結線の変更が必要なため、このラボでは未実施。
