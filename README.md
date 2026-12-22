# retro-z80

ブラウザで動く Z80 パソコンのエミュレータです。画面の作りは [intellec-8080](https://github.com/suzumrnob/intellec-8080) と [retro-6502](https://github.com/suzumrnob/retro-6502) に合わせています。

**https://suzumrnob.github.io/retro-z80/**

| 機種 | 状態 |
|---|---|
| TRS-80 Model I | 使えます |
| CP/M 2.2、PC-8001、MZ-80K、MSX | 準備中 |

各社の ROM は入っていません。ファームウェアは自作で、お持ちの ROM は「ROM」タブで読み込めます。

## BASIC について

Microsoft 社が MIT ライセンスで公開した [GW-BASIC](https://github.com/microsoft/GW-BASIC)（8088 用）のソースを、Z80 に戻したものです。公開されたソースは、もとが 8080 系の命令で書かれたものを機械的に変換した形なので、逆向きに直せます。

- `tools/x86toz80.mjs` … 8088 → Z80 の変換器
- `tools/gwbasic.mjs` … 本体をまとめて `basic/core.asm` を作る
- `basic/math1.asm`～`math4.asm` … 計算パッケージ。原本は 8088 専用なので書き下ろし
- `basic/glue.asm` … 画面・キー・ファイル・PRINT・FOR/NEXT のつなぎ
- `tools/build.mjs` … 機種ごとの `rom-*.js` を作る

作り直すとき：

    git clone https://github.com/microsoft/GW-BASIC
    node tools/gwbasic.mjs GW-BASIC
    node tools/build.mjs

## 構成

ビルドの要らない JavaScript です。`index.html` を開くと動きます。

- `cpu.js` Z80（未定義命令とフラグの 3・5 ビットも実装）
- `asm.js` アセンブラと逆アセンブラ
- `devices.js` カセット、仮想ディスク、モニター装置
- `machines.js` 機種の登録簿と共通部品、`machine-*.js` 各機種
- `app.js` 画面と実行の制御

モニターの命令の処理（逆アセンブルや 1 命令実行）は、Z80 のプログラムではなく `devices.js` の装置が行います。機種の側は、文字の入出力だけを受け持ちます。

## テスト

    node test/asm.test.mjs
    node test/math.test.mjs
    node test/basic.test.mjs
    node test/trs80.test.mjs
    node test/cpu.test.mjs <SingleStepTests/z80 の v1> <zexall.com>

CPU は SingleStepTests の 160 万件と zexall の 67 項目に合格しています。

## ライセンスの表示

- BASIC: Copyright (c) Microsoft Corporation, MIT License（`LICENSES/GW-BASIC.txt`）
- 文字の形: Daniel Hepper 氏の font8x8（パブリックドメイン）
