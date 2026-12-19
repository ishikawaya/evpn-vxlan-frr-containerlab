# EVPN-VXLAN Spine-Leaf ラボ（Containerlab + FRRouting）

このディレクトリに、Containerlab と FRRouting（FRR）で下記のトポロジを構築してください。
作業者（Claude Code）は、このREADMEの内容に沿って **topology ファイル・各ノードの設定ファイル・検証手順** を作成し、デプロイと疎通確認まで行うこと。

## 0. 前提環境

- ホスト: ノートPC上の VirtualBox で動く Ubuntu
- Docker と Containerlab はインストール済みの想定。無ければ導入してから進める
- ホストのカーネルで MPLS / VXLAN 関連モジュールが使えること（`lsmod | grep -E 'vxlan|mpls'` で確認。vxlan が無ければ `sudo modprobe vxlan`）
- 既存のラボ（lab01 など）と名前・管理ネットワークが衝突しないようにする

## 1. 基本構成

- Spine-Leaf 間は **IPv6 Unnumbered（BGP unnumbered）による eBGP** で、その上で **EVPN-VXLAN** を動かす
- 各スイッチの loopback を BGP で広告し、VXLAN の VTEP アドレスとして使う
- サーバは各 Leaf のブリッジ経由で VXLAN に収容する

### 1.1 ノード一覧

| SW | ASN | Loopback (lo) |
|---|---|---|
| spine01 | 65011 | 172.16.1.1/32 |
| spine02 | 65012 | 172.16.1.2/32 |
| leaf01 | 65021 | 172.16.2.1/32 |
| leaf02 | 65022 | 172.16.2.2/32 |
| leaf03 | 65023 | 172.16.2.3/32 |

### 1.2 結線（links）

Spine-Leaf（fabric）

| A側 | B側 |
|---|---|
| spine01:eth1 | leaf01:eth1 |
| spine01:eth2 | leaf02:eth1 |
| spine01:eth3 | leaf03:eth1 |
| spine02:eth1 | leaf01:eth2 |
| spine02:eth2 | leaf02:eth2 |
| spine02:eth3 | leaf03:eth2 |

Leaf-Server

| Leaf側 | Server側 |
|---|---|
| leaf01:eth3 | srv11:eth1 |
| leaf01:eth4 | srv12:eth1 |
| leaf01:eth5 | srv13:eth1 |
| leaf02:eth3 | srv22:eth1 |
| leaf03:eth3 | srv31:eth1 |
| leaf03:eth4 | srv33:eth1 |

### 1.3 VXLAN / ブリッジ

サーバ名の末尾の数字で VNI が決まる（srvx1 → 10、srvx2 → 20、srvx3 → 30）。

| サーバ | 収容Leaf:IF | VXLAN ID (VNI) | Bridge |
|---|---|---|---|
| srv11 | leaf01:eth3 | 10 | br10 |
| srv31 | leaf03:eth3 | 10 | br10 |
| srv12 | leaf01:eth4 | 20 | br20 |
| srv22 | leaf02:eth3 | 20 | br20 |
| srv13 | leaf01:eth5 | 30 | br30 |
| srv33 | leaf03:eth4 | 30 | br30 |

Leaf ごとに作る VNI / ブリッジ

| Leaf | VNI |
|---|---|
| leaf01 | 10, 20, 30 |
| leaf02 | 20 |
| leaf03 | 10, 30 |

## 2. 実装方針

### 2.1 イメージ

- ルータ（spine/leaf）: `quay.io/frrouting/frr:<安定版タグ>`（`kind: linux`）。タグは `latest` ではなく、その時点の安定版を固定して使う
- サーバ: 軽量な Linux イメージ（例: `ghcr.io/hellt/network-multitool`）。ping / ip コマンドが使えれば何でもよい

### 2.2 ディレクトリ構成（例）

```
evpn-vxlan-lab/
├── README.md
├── evpn-vxlan.clab.yml
├── configs/
│   ├── spine01/{daemons,frr.conf,vtysh.conf}
│   ├── spine02/...
│   ├── leaf01/{daemons,frr.conf,vtysh.conf,setup.sh}
│   ├── leaf02/...
│   └── leaf03/...
└── scripts/
    └── verify.sh
```

### 2.3 カーネル設定（各ルータコンテナ内）

sysctl はコンテナのネットワーク名前空間ごとなので、ホストではなく **各ノードの `sysctls:`** で設定する。

- `net.ipv4.ip_forward: 1`
- `net.ipv6.conf.all.forwarding: 1`
- `net.ipv6.conf.all.disable_ipv6: 0`
- `net.ipv4.conf.all.rp_filter: 0`（必要に応じて）

### 2.4 FRR デーモン

- `daemons` で `bgpd=yes` にする（zebra は常に起動）。他は不要
- `frr.conf` は topology の `binds:` でコンテナに渡す

### 2.5 Spine-Leaf 間（IPv6 unnumbered eBGP）

- fabric 側インターフェイス（eth1〜eth3）に IPv4 アドレスは振らない。IPv6 リンクローカルのみで BGP を張る
- FRR の `neighbor <IF名> interface remote-as external` を使う（peer-group にまとめてよい）
- IPv4 の経路（loopback）は RFC 5549（IPv6 ネクストホップ）で運ぶ。FRR の interface neighbor なら自動で有効になる
- RA が抑止されていると unnumbered が上がらないので、該当 IF で `no ipv6 nd suppress-ra` を入れておく
- `bfd` は任意

### 2.6 アドレスファミリ

全ノード共通
- `address-family ipv4 unicast`: 自分の loopback（`network 172.16.x.x/32` または `redistribute connected` + route-map で lo のみに絞る）を広告

Leaf
- `address-family l2vpn evpn`: fabric の neighbor を activate、`advertise-all-vni`
- **ASN が Leaf ごとに異なるため、自動生成の Route Target（ASN:VNI）が一致しない。** `autort rfc8365-compatible` を入れるか、VNI ごとに RT を明示（例: `vni 10` → `route-target both 65000:10`）して、Leaf 間で RT が揃うようにする

Spine
- `address-family l2vpn evpn`: Leaf の neighbor を activate するだけ（VTEP にはならない、`advertise-all-vni` は入れない）
- eBGP で EVPN 経路を中継する際に next-hop が Spine に書き換わらないよう、`neighbor <peer-group> attribute-unchanged next-hop` を入れる

### 2.7 Leaf の VXLAN / ブリッジ設定（Linux 側）

FRR ではなく Linux のコマンドで作る。`exec:` か、bind した `setup.sh` をデプロイ後に実行する形にする。各 VNI について以下を作る（例: leaf01 の VNI 10）。

```
ip link add br10 type bridge
ip link set br10 addrgenmode none
ip link add vxlan10 type vxlan id 10 local 172.16.2.1 dstport 4789 nolearning
ip link set vxlan10 master br10 addrgenmode none
ip link set eth3 master br10
ip link set vxlan10 up; ip link set br10 up
```

- `local` は各 Leaf の loopback を使う
- loopback アドレス（172.16.2.x/32）は `lo` に付与する（FRR の `interface lo` / `ip address` でも Linux 側でもよい）
- Leaf ごとに作る VNI と、どのサーバ向け IF をどのブリッジに入れるかは 1.3 の表に従う（例: leaf01 は eth3→br10、eth4→br20、eth5→br30）
- サーバ向け IF はアクセスポート扱い（VLAN タグなし）でよい

### 2.8 サーバの IP アドレス（仮置き）

構成図に指定が無いので、以下で仮置きする。変更してよい。

| サーバ | IP |
|---|---|
| srv11 / srv31（VNI 10） | 192.168.10.11 / 192.168.10.31 /24 |
| srv12 / srv22（VNI 20） | 192.168.20.12 / 192.168.20.22 /24 |
| srv13 / srv33（VNI 30） | 192.168.30.13 / 192.168.30.33 /24 |

## 3. 検証項目

`scripts/verify.sh` にまとめ、デプロイ後に実行できるようにする。

1. BGP セッション: 各 spine/leaf で `vtysh -c "show bgp summary"`。IPv4 unicast と L2VPN EVPN の両方で Established
2. Loopback 到達性: 各 Leaf の loopback 間で ping（`ping -I 172.16.2.1 172.16.2.3` など）
3. EVPN: Leaf で `show evpn vni`、`show bgp l2vpn evpn route`。Type-3（IMET）経路が載り、サーバ間で ping した後は Type-2（MAC/IP）経路も載ること
4. VXLAN: `bridge fdb show dev vxlanNN` にリモート VTEP の 00:00:00:00:00:00 エントリと、相手サーバの MAC があること
5. サーバ疎通（全て Leaf をまたぐ）: srv11 ⇔ srv31（leaf01-leaf03、VNI 10）、srv12 ⇔ srv22（leaf01-leaf02、VNI 20）、srv13 ⇔ srv33（leaf01-leaf03、VNI 30）
6. 異なる VNI 間（例: srv11 ⇔ srv12）は通らないこと

## 4. 注意点・確認してほしいこと

- 異なる VNI 間（srv11 ⇔ srv22 など）の通信は L3 ゲートウェイ（IRB / L3VNI）が無いので通らない。今回は対象外
- 設定を変えたら `containerlab destroy` → `deploy` で作り直せる状態を保つ（手作業の設定はファイルに残す）

## 5. 完了条件

- `sudo containerlab deploy -t evpn-vxlan.clab.yml` 一発で構成が上がる
- `scripts/verify.sh` の 1〜6 が全て期待どおりになる
- 詰まった点と解決方法を、このREADMEの末尾に「作業ログ」として追記する

## 作業ログ

### 2026-12-19 構築

#### 使い方

```
sudo containerlab deploy -t evpn-vxlan.clab.yml
scripts/verify.sh        # -v を付けると show コマンドの出力も表示
sudo containerlab destroy -t evpn-vxlan.clab.yml --cleanup
```

ノードには `docker exec -it clab-evpn-vxlan-leaf01 vtysh`、`docker exec -it clab-evpn-vxlan-srv11 bash` などで入る。

#### 構成上の判断

- FRR イメージは `quay.io/frrouting/frr:containerlab-10.7.1` に固定した
- 既存ラボと衝突しないよう、ラボ名は `evpn-vxlan`、管理NWは `clab-evpn-vxlan`(172.20.30.0/24)とした
- Route Target は VNI ごとに `65000:<VNI>` を明示した(2.6 の後者の案)
- サーバは `network-mode: none` とし、管理NW(eth0)を持たせない。管理NW経由の迂回路を作らないため
- サーバ側リンクの MTU は 1500。Containerlab の既定は 9500 で、vxlan/bridge の 1500 と合わないため。fabric 側は 9500 のまま
- FRR の設定ファイルは読み取り専用でマウントした。コンテナ内の `write memory` は使えないので、`configs/` を編集して再デプロイする

#### 詰まった点と解決方法

- `verify.sh` の Type-2 / Type-3 の確認が、疎通できているのに NG になった
  - 原因: `show bgp l2vpn evpn vni <N>` は VNI の属性(RD/RT)を表示するコマンドで、経路は出ない
  - 解決: `show bgp l2vpn evpn route vni <N>` に変更した
- NG が多いと `verify.sh` が 10 分以上かかった
  - 原因: 項目ごとに最大 60 秒待っていた
  - 解決: 収束待ちの期限をスクリプト全体で共有する形にした(既定 90 秒。`WAIT=<秒>` で変更可)。期限後も全項目を 1 回は判定する
