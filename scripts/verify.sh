#!/bin/bash
# docs/requirements.md「3. 検証項目」1〜6 を確認する。全て成功で終了コード 0。
# 使い方: scripts/verify.sh [-v]   (-v: 各showコマンドの出力も表示)
set -uo pipefail
P=clab-evpn-vxlan
VERBOSE=${1:-}
WAIT=${WAIT:-90}      # 収束待ちの上限(秒)。スクリプト全体で共有する
fail=0
declare -A LO=([leaf01]=172.16.2.1 [leaf02]=172.16.2.2 [leaf03]=172.16.2.3)
# srcサーバ srcLeaf dstサーバ dstLeaf VNI
PAIRS=("srv11 leaf01 srv31 leaf03 10" "srv12 leaf01 srv22 leaf02 20" "srv13 leaf01 srv33 leaf03 30")

dx()  { local n=$1; shift; docker exec "$P-$n" "$@"; }
vt()  { dx "$1" vtysh -c "$2"; }
ip_of() { echo "192.168.$2.${1#srv}"; }
mac() { dx "$1" cat /sys/class/net/eth1/address; }
show() { [ "$VERBOSE" = -v ] && "$@"; return 0; }
check() { # <説明> <コマンド...>
  local d=$1; shift
  if "$@" >/dev/null 2>&1; then echo "  [OK] $d"; else echo "  [NG] $d"; fail=1; fi
}
retry() { # 成功するまで繰り返す。開始から WAIT 秒を過ぎたら 1 回だけ判定する
  until "$@" >/dev/null 2>&1; do [ $SECONDS -lt "$WAIT" ] || return 1; sleep 1; done
}
bgp_up() { # <node> <期待peer数> : IPv4/EVPN とも全peer Established
  vt "$1" "show bgp summary json" | python3 -c '
import json,sys
d=json.load(sys.stdin); n=int(sys.argv[1])
for af in ("ipv4Unicast","l2VpnEvpn"):
    p=d[af]["peers"]
    assert len(p)==n and all(x["state"]=="Established" for x in p.values())' "$2"
}
has() { # <パターン> <コマンド...> : 出力に固定文字列を含む
  local pat=$1; shift; local out; out=$("$@") || return 1; grep -qF -- "$pat" <<<"$out"
}
fdb_has() { # <leaf> <vni> <mac> <vtep>
  local out; out=$(dx "$1" bridge fdb show dev "vxlan$2") || return 1
  grep -qE "^$3 .*dst $4( |$)" <<<"$out"
}
vni_ok() { # <leaf> <期待VNI一覧>
  vt "$1" "show evpn vni json" | python3 -c '
import json,sys
assert sorted(json.load(sys.stdin))==sorted(sys.argv[1].split())' "$2"
}
isolated() { # <src> <dst ip> : 直結経路を一時追加して同一L2にARPを流しても届かないこと
  local r rc
  r="${2%.*}.0/24"
  dx "$1" ip route add "$r" dev eth1 || return 1
  dx "$1" ping -c 2 -W 1 "$2"; rc=$?
  dx "$1" ip route del "$r" dev eth1 || return 1
  [ $rc -eq 1 ]   # 1 = 応答なし (2 はコマンド自体のエラー)
}

echo "1. BGP セッション (IPv4 unicast / L2VPN EVPN)"
for n in spine01 spine02; do check "$n: 3 peer Established" retry bgp_up $n 3; done
for n in leaf01 leaf02 leaf03; do check "$n: 2 peer Established" retry bgp_up $n 2; done
for n in spine01 spine02 leaf01 leaf02 leaf03; do show vt $n "show bgp summary"; done

echo "2. Loopback 到達性"
for a in leaf01 leaf02 leaf03; do for b in leaf01 leaf02 leaf03; do
  [ $a = $b ] || check "$a -> $b (${LO[$b]})" retry dx $a ping -c 1 -W 1 -I ${LO[$a]} ${LO[$b]}
done; done

echo "3a. EVPN VNI / Type-3 経路"
check "leaf01: VNI 10 20 30" retry vni_ok leaf01 "10 20 30"
check "leaf02: VNI 20"       retry vni_ok leaf02 "20"
check "leaf03: VNI 10 30"    retry vni_ok leaf03 "10 30"
for p in "${PAIRS[@]}"; do read -r s sl d dl v <<<"$p"
  for x in "$sl $dl" "$dl $sl"; do read -r l r <<<"$x"
    check "$l: VNI $v に $r の IMET 経路" retry has "[3]:[0]:[32]:[${LO[$r]}]" vt $l "show bgp l2vpn evpn route vni $v"
  done
done

echo "5. サーバ疎通 (同一VNI・Leaf間)"
for p in "${PAIRS[@]}"; do read -r s sl d dl v <<<"$p"
  check "$s -> $d (VNI $v)" retry dx $s ping -c 2 -W 1 "$(ip_of $d $v)"
  check "$d -> $s (VNI $v)" retry dx $d ping -c 2 -W 1 "$(ip_of $s $v)"
  check "$s -> $d 1500byte / DF" dx $s ping -c 2 -W 1 -M "do" -s 1472 "$(ip_of $d $v)"
done

echo "3b. EVPN Type-2 経路 (ping 後)"
for p in "${PAIRS[@]}"; do read -r s sl d dl v <<<"$p"
  check "$sl: $d の MAC" retry has "[$(mac $d)]" vt $sl "show bgp l2vpn evpn route vni $v"
  check "$dl: $s の MAC" retry has "[$(mac $s)]" vt $dl "show bgp l2vpn evpn route vni $v"
done
for n in leaf01 leaf02 leaf03; do show vt $n "show evpn vni"; show vt $n "show bgp l2vpn evpn route"; done

echo "4. VXLAN FDB"
for p in "${PAIRS[@]}"; do read -r s sl d dl v <<<"$p"
  for x in "$sl $dl $d" "$dl $sl $s"; do read -r l r h <<<"$x"
    check "$l vxlan$v: BUM -> ${LO[$r]}"  retry fdb_has $l $v 00:00:00:00:00:00 ${LO[$r]}
    check "$l vxlan$v: $h -> ${LO[$r]}"   retry fdb_has $l $v "$(mac $h)" ${LO[$r]}
    show dx $l bridge fdb show dev vxlan$v
  done
done

echo "6. 異なる VNI 間は不通"
for x in "srv11 srv12 20" "srv11 srv22 20" "srv12 srv33 30" "srv31 srv33 30"; do read -r s d v <<<"$x"
  check "$s -x-> $d" isolated $s "$(ip_of $d $v)"
done

echo
if [ $fail = 0 ]; then echo "結果: 全て OK"; else echo "結果: NG あり"; fi
exit $fail
