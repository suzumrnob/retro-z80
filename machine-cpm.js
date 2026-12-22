// CP/M 2.2 の動く Z80 機（特定の機種ではない）：RAM 62KB、80x25 の端末、ハードディスク 5 台
(()=>{
class CpmM extends MachineBase{
constructor(h){super(4e6,h);this.lpt='';this.disk=new CpmDisk(this);this.mon.sp0=0xf700;this.mon.monRet=ROMS.cpm.sym.MONRET;this.mon.std='C';this.sym=ROMS.cpm.sym;this.term=null;this.t=new Terminal();this.own=true;this.monWidth=16}
loadRoms(){this.mem.fill(0,0xf800);loadRom(this.mem,'cpm');this.own=true}
rd(a){return this.mem[a]}
wr(a,v){if(a<0xf800||!this.protect)this.mem[a]=v}
in(p){p&=255;switch(p){case 0:return this.fifo.length?255:0;case 1:return this.getKey();case 4:return this.t.ans}
if(p>=0xe0&&p<0xe8)return this.disk.in(p-0xe0);if(p>=0xf8&&p<0xfa)return this.mon.in(p-0xf8);return 255}
out(p,v){p&=255;if(p===1)this.t.put(v);else if(p===2)this.lpt+=String.fromCharCode(v);else if(p>=0xe0&&p<0xe8)this.disk.out(p-0xe0,v);else if(p>=0xf8&&p<0xfa)this.mon.out(p-0xf8,v);else if(p===0xfa)this.mon.load(this.cpu);else if(p===0xfb)this.mon.act=v}
reset(boot){this.disk.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.t.reset();this.mem[0xee00]=0;if(this.own)loadRom(this.mem,'cpm');this.cpu.reset();this.cpu.pc=0xf800;if(boot==='basic')this.paste('BASIC\r')}
// BIOS がメモリにあって、CP/M が動いているか
cpmUp(){const m=this.mem;return m[0xee00]===0xc3&&m[0]===0xc3&&m[2]===0xee}
ready(){return this.idle>200&&!this.queued}
key(c){this.fifo.push(c)}
keyEvent(e,d){if(!d||e.ctrlKey)return false;const c={ArrowUp:5,ArrowDown:24,ArrowLeft:19,ArrowRight:4,PageUp:18,PageDown:3,Tab:9}[e.key];if(c===undefined||e.shiftKey&&e.key==='Tab')return false;this.key(c);return true}
clear(){this.t.clear()}
draw(px){const t=this.t;t.draw(px,t.cur&&performance.now()%800<480?t.y*80+Math.min(79,t.x):-1)}
text(){return this.t.text()}
beep(){}
// ベル
audio(rate){const t1=this.cpu.cycles,t0=this.sndT||t1;this.sndT=t1;const n=Math.max(0,Math.min(rate/5|0,Math.round((t1-t0)/this.clock*rate))),b=new Float32Array(n);if(this.t.bell){this.t.bell=false;this.bl=rate*.12|0}for(let i=0;i<n&&this.bl>0;i++,this.bl--){this.bp=(this.bp||0)+880/rate;b[i]=Math.sin(this.bp*6.2832)*.12*Math.min(1,this.bl/300)}return b}}
const help=`<h3>CP/M 2.2</h3><p>1970～80 年代の 8 ビット機で広く使われた、Digital Research 社の基本ソフトです。特定の機種ではなく、Z80（4 MHz）と 61KB の CP/M、80 桁 25 行・8 色の画面、ハードディスク 5 台をつないだ機械として作っています。画面の見え方は PC-8001 と同じで、160×100 の点も使えます。</p>
<table>
<tr><td>DIR　DIR A:</td><td>ファイルの一覧</td></tr>
<tr><td>A:　C:</td><td>ドライブを切り替える。A: B: は 1MB、C: は 8MB、D: は 8MB、E: は 4MB</td></tr>
<tr><td>TYPE HELLO.C</td><td>文字のファイルを見る（Ctrl+S で止める）</td></tr>
<tr><td>ERA NAME　REN NEW=OLD</td><td>消す・名前を変える</td></tr>
<tr><td>PIP A:=C:HELLO.C</td><td>写す</td></tr>
<tr><td>STAT　ED　DDT　DUMP</td><td>空き容量・行エディタ・デバッガ・16 進表示</td></tr>
<tr><td>ASM HELLO → LOAD HELLO → HELLO</td><td>8080 アセンブラ（HELLO.ASM から）</td></tr>
<tr><td>SUBMIT NAME</td><td>NAME.SUB に書いた命令を順に実行。A: で使います</td></tr>
<tr><td>BASIC　BASIC KUKU</td><td>GW-BASIC を起動 / 起動して実行</td></tr>
<tr><td>PLM80 PHELLO</td><td>PL/M-80 のコンパイル（PHELLO.PLM → PHELLO.COM）</td></tr>
<tr><td>CC HELLO → CLINK HELLO</td><td>BDS C のコンパイルとリンク（HELLO.C → HELLO.COM）</td></tr>
<tr><td>MON</td><td>モニターへ</td></tr></table>
<h3>「アセンブラ / BASIC …」タブ</h3><p>言語を選んで「実行」を押すと、ソースを C: に保存し、CP/M を起動して、コンパイルから実行までの命令を順に打ち込みます。Z80 アセンブラと PL/M はこのページの中で .COM にします。BDS C は本物のコンパイラーが Z80 の上で動きます。急ぐときは速度を「最高速」にしてください。</p>
<h3>GW-BASIC</h3><p>Microsoft 社が公開した GW-BASIC を Z80 に戻したものです。CP/M の決まり（BDOS）だけでファイルを読み書きします。</p><table>
<tr><td>SAVE "KUKU"　LOAD "A:KUKU"</td><td>拡張子を省くと .BAS。最後に ,A を付けると文字で保存</td></tr>
<tr><td>FILES　FILES "*.BAS"　KILL　NAME … AS …</td><td>一覧・消す・名前を変える</td></tr>
<tr><td>OPEN "DATA.TXT" FOR OUTPUT AS #1</td><td>PRINT#1, INPUT#1, LINE INPUT#1, EOF(1), CLOSE。同時に 4 つまで</td></tr>
<tr><td>COLOR 色</td><td>文字と点の色。0 黒 1 青 2 赤 3 紫 4 緑 5 水色 6 黄 7 白</td></tr>
<tr><td>PSET(x,y),色　PRESET(x,y)</td><td>点をつける・消す。x は 0～159、y は 0～99。色は 2×4 の点ごとに 1 色</td></tr>
<tr><td>LINE(x,y)-(x,y),色,B</td><td>線。B で四角、BF で中を塗る</td></tr>
<tr><td>POINT(x,y)</td><td>点の色（なければ 0）</td></tr>
<tr><td>CLS　LOCATE 行,桁　BEEP</td><td>画面を消す・表示する場所（1 から）・ベル</td></tr>
<tr><td>SYSTEM</td><td>CP/M に戻る（BYE でも同じ）</td></tr></table>
<p>中断は Ctrl+C、一時停止は Ctrl+S です。SOUND・SCREEN・DRAW・CIRCLE・EDIT・CHAIN はありません。Microsoft の MBASIC とは保存の形が違うので、入れ替えるときは ,A を付けて文字で保存してください。</p>
<h3>モニター</h3>`+HELP_MON().replace('C D1:','C C:').replace('機械語を保存','メモリをファイルに保存').replace('読み込む / 読み込んで実行','0100 に読み込む / 読み込んで実行').replace('BASIC へ','CP/M を起動').replace(/([^0-9A-F])4000/g,'$10100').replace(/40FF/g,'01FF')+`<table><tr><td>F806H F809H F80CH</td><td>1 文字入力 → A / C の文字を表示 / 打たれていれば A=FFH</td></tr>
<tr><td>0100H～E005H</td><td>CP/M のプログラムの場所（TPA）</td></tr><tr><td>D800H E006H EE00H</td><td>CCP / BDOS / BIOS</td></tr><tr><td>ポート 00H 01H 02H</td><td>打たれているか / 文字の入出力 / プリンタ</td></tr><tr><td>ポート E0H～E7H</td><td>ディスク装置</td></tr></table>
<h3>画面の制御</h3><table><tr><td>1AH　ESC = 行 桁</td><td>ADM-3A の書き方（行と桁は +32）。画面消去・カーソル移動。08H 0AH 0BH 0CH 1EH も同じ</td></tr>
<tr><td>ESC T　ESC Y　ESC E　ESC R</td><td>TeleVideo の書き方。行末まで・画面の終わりまで消す、行を入れる・消す</td></tr>
<tr><td>ESC [ …</td><td>ANSI の書き方。H J K A B C D L M m（色・反転・下線）r</td></tr></table>`;
MACHINES.cpm={id:'cpm',name:'CP/M 2.2',clock:4e6,files:['rom-cpm.js','screen80.js','asm8080.js','plm.js','cpmfs.js','samples-cpm.js'],screen:{w:640,h:200,cssW:820,cssH:560},sound:true,cpm:true,noTape:true,drives:null,
boots:[{id:'cpm',name:'CP/M'},{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'}],langs:['basic','asm','plm','c'],ramTop:0xf800,ramBase:0,samples:()=>SAMPLES_CPM,basicSamples:()=>BASIC_CPM,plmSamples:()=>PLM_CPM,cSamples:()=>C_CPM,
hint:'CP/M の印は「C>」、モニターの印は「*」、BASIC の印は「Ok」です。中断は Ctrl+C。矢印キーは WordStar と同じ Ctrl+E X S D を送ります。',help,
romNote:'この機械の ROM は、CP/M を起動する部分とモニターだけです。',tapeHelp:'',tapeNote:'',sources:[['cpm/rom.asm','ROM とモニター'],['cpm/bios.asm','BIOS'],['basic/cpm.asm','BASIC の画面・キー・ファイル'],['basic/gfx.asm','BASIC の点と線'],['basic/glue.asm','BASIC の入出力'],['basic/math1.asm','計算パッケージ'],['basic/core.asm','BASIC 本体（GW-BASIC から変換）']],
romBase:0xf800,romMax:0x10000,memStart:0x100,asmOrg:0x100,
prepare:async M=>{await M.disk.load()},create:h=>new CpmM(h)};
MACHINES.cpm.drives=['C','A','B','D','E'];
})();
