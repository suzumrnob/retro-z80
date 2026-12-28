# retro-z80

![アクセス数 (今日 / 累計)](https://hits.sh/github.com/suzumrnob/retro-z80.svg?view=today-total&label=%E3%82%A2%E3%82%AF%E3%82%BB%E3%82%B9&color=0067c0)

ブラウザで動く Z80 パソコンのエミュレータです。画面の作りは [intellec-8080](https://github.com/suzumrnob/intellec-8080) と [retro-6502](https://github.com/suzumrnob/retro-6502) に合わせています。

**https://suzumrnob.github.io/retro-z80/**

| 機種 | 状態 |
|---|---|
| TRS-80 Model I | 使えます |
| CP/M 2.2（GW-BASIC、Turbo Pascal 3 互換の Pascal、PL/M-80、BDS C 入り） | 使えます |
| PC-8001 | 使えます |
| MZ-80K | 使えます |
| MSX | 使えます |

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

## CP/M について

特定の機種ではなく、Z80（4 MHz）に 61K の CP/M 2.2、80 桁 25 行・8 色・160×100 点の画面（PC-8001 と同じ見え方）、ハードディスク 5 台をつないだ機械です。

- `cpm/CCPBDOS.SYS` … CCP と BDOS。[brouhaha/cpm22](https://github.com/brouhaha/cpm22) のソースを D800H 番地で組み立てたもの（シリアル番号の検査は省く）
- `cpm/bios.asm`、`boot.asm`、`rom.asm`、`mon.asm`、`plm80.asm` … 自作の BIOS・起動部・モニターなど
- `basic/cpm.asm` … BASIC.COM の画面とファイル。ファイルは BDOS だけを使う。点を打つ文は、この端末だけの書き方（ESC P）を使う
- `basic/gfx.asm` … PSET、LINE、POINT（PC-8001 と共用）
- `plm.js`、`asm8080.js` … PL/M-80 コンパイラー（intellec-8080 と同じもの）。Z80 の上ではなく JavaScript で動き、PLM80.COM から呼ばれる
- `turbo.js` … Turbo Pascal 3（CP/M 版）の書き方に合わせて一から作った Pascal コンパイラー。Z80 のアセンブリを作り、`asm.js` で .COM にする。JavaScript で動き、TURBO.COM から装置（ポート E4H～E6H）で呼ばれる。Borland 社のプログラムは含まない
- `turbo/rt.asm`、`turbo/lib.pas` … その実行時ライブラリ。6 バイトの Real、文字列、集合、ファイルなど。使うものだけが .COM に入る
- `turbo/turbo.pas` … TURBO.COM のメニューと編集画面。この Pascal 自身で書いてある（ディスクにも入っているので、TURBO の中で直せる）
- BDS C は本物のコンパイラーが Z80 の上で動く
- `cpmfs.js` … ディスク装置と CP/M のファイル。`tools/cpmdisk.mjs` が `cpm/` の中身をまとめて `rom-cpm.js` を作る

## PC-8001 について

- `basic/pc8001.asm` … 画面（CRTC と DMA の設定、属性の並べ直し）とキー。N-BASIC は含まない
- `basic/screen.asm`、`monitor.asm` … 画面エディターとモニター（MZ-80K、MSX と共用）
- `basic/pc8001b.asm` … BASIC の文と、600 ボーのカセット
- `machine-pc8001.js` … μPD3301、μPD8257、μPD8251、キーボードの行列。色は 1 行 20 か所まで

## MZ-80K について

- `basic/mz80k.asm` … 0000H～0FFFH の ROM（画面・キー・音）。BASIC は 1200H からの RAM に置く
- `basic/mz80kb.asm` … SET / RESET、MUSIC、TEMPO、SOUND と、パルス幅方式のカセット
- `basic/tape.asm` … CSAVE と CLOAD（PC-8001、MSX と共用）
- `tools/mzcode.mjs` … 画面の文字の番号。英大文字・数字・記号は実機と同じ、小文字・図形・一部のカナは独自の並び

## MSX について

- `basic/msx.asm` … 0000H～7FFFH の ROM。画面・スプライト・音・キーと、よく使われる BIOS の入口
- `basic/msxb.asm` … SCREEN、COLOR、CIRCLE、PUT SPRITE、PLAY などと、1200 ボーのカセット
- `msx/` … カートリッジを動かすときの本体に使う C-BIOS 0.35（日本語版）。BASIC の文字の形にも使う
- `machine-msx.js` … TMS9918A、AY-3-8910、スロット、カートリッジ（普通のもの、コナミ、ASCII 8K、ASCII 16K。SCC の音はなし）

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
    node test/cpm.test.mjs
    node test/pas.test.mjs
    node test/pc8001.test.mjs
    node test/mz80k.test.mjs
    node test/msx.test.mjs
    node test/cpu.test.mjs <SingleStepTests/z80 の v1> <zexall.com>

Pascal は、言語のテスト（`test/pas/lang.pas`）と、でたらめに作ったプログラム 約 70 本の結果を Free Pascal（`-Mtp`）と比べました。違いは、負の数の `shr`（Free Pascal は 16 ビットより広く計算する）と、`x mod 1` の `x` にある関数の呼び出しを Free Pascal が省く場合だけでした。本物の Turbo Pascal とは比べていません。

CPU は SingleStepTests の 160 万件と zexall の 67 項目に合格しています。

## ライセンスの表示

retro-z80 のコードの多くは、AI（Claude Opus 5.6 など）が著者の指示を受けて書いたものです。

retro-z80 自身のコードは [MIT License](LICENSE) です（Copyright (c) 2026 suzumrnob）。使う、直す、配る、売るなど自由にできます。条件は、この表示を残すことだけです。

次の部品には、それぞれの条件があり、上の MIT License の対象ではありません。

- BASIC: Copyright (c) Microsoft Corporation, MIT License（`LICENSES/GW-BASIC.txt`）
- 文字の形: Daniel Hepper 氏の font8x8（パブリックドメイン）
- CP/M 2.2: Digital Research。2022 年に権利者の DRDOS, Inc. が利用・改変・配布を許可（`LICENSES/CPM.txt`）
- BDS C 1.60: Leor Zolman 氏（パブリックドメイン）
- カナと漢字の形: 美咲フォント（Num Kadoma 氏、自由に利用・改変・再配布可）。図形の文字はオリジナル
- C-BIOS: Copyright (c) 2002-2005 BouKiCHi ほか（BSD 形式。`LICENSES/C-BIOS.txt`）
