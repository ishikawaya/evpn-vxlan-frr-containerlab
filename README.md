# EVPN-VXLAN over IPv6 Unnumbered (Containerlab + FRRouting)

2 Spine / 3 Leaf の EVPN-VXLAN ファブリックを、Containerlab と FRRouting だけで動かすラボです。
`deploy` 一発で構築でき、付属のスクリプトで BGP からサーバ間疎通まで自動で検証できます。

![topology](docs/topology01.png)

## 特徴

- **IPv6 Unnumbered の eBGP アンダーレイ**: Spine-Leaf 間に IPv4 アドレスは不要。loopback の IPv4 経路は IPv6 next-hop で運ぶ(RFC 5549)
- **EVPN コントロールプレーン**: MAC と VTEP の情報を BGP で配布し、VXLAN のデータプレーン学習は使わない
- **ECMP**: ASN の異なる 2 台の Spine を同時に使う(`bestpath as-path multipath-relax`)
- **自動検証**: `scripts/verify.sh` が経路・FDB・疎通・VNI 間の分離まで確認する

## 必要なもの

- Linux ホスト(カーネルの `vxlan` モジュールが使えること)
- Docker、[Containerlab](https://containerlab.dev/)
- Python 3(`verify.sh` が使用)

Containerlab 0.79.0 / FRR 10.7.1 / カーネル 6.8 で動作を確認しています。

## 使い方

```bash
sudo containerlab deploy -t evpn-vxlan.clab.yml              # 構築
scripts/verify.sh                                            # 検証(-v で show の出力も表示)
sudo containerlab destroy -t evpn-vxlan.clab.yml --cleanup   # 削除
```

ノードに入るとき:

```bash
docker exec -it clab-evpn-vxlan-leaf01 vtysh
docker exec -it clab-evpn-vxlan-srv11 ping 192.168.10.31
```

設定ファイルは読み取り専用でマウントしているため、`write memory` は使えません。`configs/` を編集して再デプロイしてください。

## 構成

| ノード | ASN | Loopback (VTEP) | VNI |
|---|---|---|---|
| spine01 | 65011 | 172.16.1.1/32 | - |
| spine02 | 65012 | 172.16.1.2/32 | - |
| leaf01 | 65021 | 172.16.2.1/32 | 10, 20, 30 |
| leaf02 | 65022 | 172.16.2.2/32 | 20 |
| leaf03 | 65023 | 172.16.2.3/32 | 10, 30 |

| VNI | サーバ | サブネット |
|---|---|---|
| 10 | srv11 (leaf01) / srv31 (leaf03) | 192.168.10.0/24 |
| 20 | srv12 (leaf01) / srv22 (leaf02) | 192.168.20.0/24 |
| 30 | srv13 (leaf01) / srv33 (leaf03) | 192.168.30.0/24 |

管理ネットワークは 172.20.30.0/24 です。サーバは管理ネットワークに接続していません。

## 設定のポイント

Leaf(leaf01 の抜粋):

```
router bgp 65021
 bgp bestpath as-path multipath-relax
 neighbor FABRIC remote-as external
 neighbor eth1 interface peer-group FABRIC
 neighbor eth2 interface peer-group FABRIC
 address-family l2vpn evpn
  neighbor FABRIC activate
  advertise-all-vni
  vni 10
   route-target both 65000:10
```

- Leaf ごとに ASN が異なるため、Route Target は `65000:<VNI>` に揃えている
- Spine は `attribute-unchanged next-hop` で、EVPN 経路の next-hop を Leaf の VTEP のまま中継する
- VXLAN と bridge は Linux 側で作る(`configs/leaf*/setup.sh`)

## 検証内容

| 項目 | 確認すること |
|---|---|
| BGP | 全セッションが IPv4 unicast / L2VPN EVPN の両方で Established |
| アンダーレイ | Leaf の loopback 間の疎通 |
| EVPN | Type-2(MAC)/ Type-3(IMET)経路の受信 |
| VXLAN FDB | リモート VTEP とリモート MAC の登録 |
| オーバーレイ | 同一 VNI のサーバ間の疎通(1500 byte / DF を含む) |
| 分離 | 異なる VNI 間が通らないこと |

実際の show コマンドの出力は [docs/lab01-result.md](docs/lab01-result.md) にあります。

## 対象外

- VNI 間のルーティング(IRB / L3VNI)
- EVPN Multihoming(ESI)。各サーバは Leaf 1 台に接続

## ファイル構成

```
├── evpn-vxlan.clab.yml      トポロジ定義
├── configs/<node>/          FRR の設定、Leaf の setup.sh
├── scripts/verify.sh        検証スクリプト
└── docs/
    ├── requirements.md      元の要件と作業ログ
    ├── lab01-result.md      show コマンドなどの実行結果
    └── topology01.png       構成図
```
