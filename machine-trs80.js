// TRS-80 Model I：64x16 文字、128x48 の点、キーボードの行列、500 ボーのカセット
(()=>{
// 行ごとのキー（番地 3801 3802 3804 3808 3810 3820 3840 3880）
const KM={};['@ABCDEFG','HIJKLMNO','PQRSTUVW','XYZ','01234567','89:;,-./'].forEach((s,r)=>[...s].forEach((c,b)=>KM[c]=[r,b]));
const SH={'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','*':':','+':';','<':',','=':'-','>':'.','?':'/','`':'@'};
const SP={Enter:[6,0],Home:[6,1],Escape:[6,2],ArrowUp:[6,3],ArrowDown:[6,4],ArrowLeft:[6,5],Backspace:[6,5],ArrowRight:[6,6],' ':[6,7],Shift:[7,0]};
class Trs80 extends MachineBase{
constructor(h){super(1774080,h);this.mx=new Uint8Array(8);this.down=new Map();this.ff=0;this.latch=0;this.clv=0;this.lpt='';this.mon.sp0=0x4200;this.mon.monRet=ROMS.trs80.sym.MONRET;this.sym=ROMS.trs80.sym;this.font=this.makeFont();this.own=true}
loadRoms(){this.mem.fill(0,0,0x3800);loadRom(this.mem,'trs80');this.own=true}
rd(a){if(a>=0x3800&&a<0x3c00){let v=0;for(let i=0;i<8;i++)if(a>>i&1)v|=this.mx[i];return v}return this.mem[a]}
wr(a,v){if(a<0x3c00){if(a<0x3800&&!this.protect)this.mem[a]=v;return}this.mem[a]=v}
in(p){p&=255;if(p===0xff){this.poll();return(this.latch?0x80:0)|(this.ff&8?0:0x40)|0x3f}if(p>=0xe0&&p<0xf0){const v=this.devIn(p-0xe0);if(v!==undefined)return v}return 255}
poll(){if(!(this.ff&4)||(this.cass.rec&&this.cpu.cycles-this.cass.lastOut<this.clock*.3))return;this.cass.input(this.cpu.cycles);const l=this.cass.pos;if(l!==this.clv){this.clv=l;this.latch=1}}
out(p,v){p&=255;if(p===0xff){const o=this.ff;this.poll();this.latch=0;if(v&4){if((o&3)!==(v&3)&&((v&3)===1||((o&3)===2&&(v&3)===0)))this.cass.toggle(this.cpu.cycles)}else this.beep((v&3)===1?1:(v&3)===2?-1:0);this.ff=v;if(!(v&4))this.latch=0;return}if(p>=0xe0&&p<0xf0)this.devOut(p-0xe0,v)}
reset(boot){this.disk.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.brk=false;this.mx.fill(0);this.down.clear();this.ff=0;if(this.own)loadRom(this.mem,'trs80');this.cpu.reset();this.cpu.halted=false}
ready(){return this.idle>200}
makeFont(){const f=new Uint8Array(256*12);for(let c=0;c<256;c++)for(let y=0;y<12;y++){let r=0;if(c>=128){const g=c&63,b=y>>2;r=(g>>(b*2)&1?0xf0:0)|(g>>(b*2+1)&1?0x0f:0)}else{const d=c<32?c+64:c;if(y>=1&&y<9){const v=FONT8[(d-32)*8+y-1]||0;r=v}}f[c*12+y]=r}
const up=[0x18,0x3c,0x7e,0x18,0x18,0x18,0x18,0];for(let i=0;i<8;i++){f[91*12+1+i]=up[i];f[92*12+1+i]=up[7-i]||(i?0x18:0);f[93*12+1+i]=[0,0x10,0x30,0x7f,0x30,0x10,0,0][i];f[94*12+1+i]=[0,8,12,0xfe,12,8,0,0][i]}return f}
draw(px){const m=this.mem,F=this.font,on=rgb(214,236,255),off=rgb(6,9,16),w=this.ff&8;const cur=m[0x4020]|m[0x4021]<<8,show=this.own&&m[0x4022]&&performance.now()%800<480;
for(let r=0;r<16;r++)for(let c=0;c<64;c+=w?2:1){const a=0x3c00+r*64+c;let ch=m[a];if(show&&a===cur)ch=0xbf;for(let y=0;y<12;y++){const b=F[ch*12+y],o=(r*12+y)*512+c*8;if(w)for(let x=0;x<16;x++)px[o+x]=b>>(7-(x>>1))&1?on:off;else for(let x=0;x<8;x++)px[o+x]=b>>(7-x)&1?on:off}}}
// 行列のキーと、打った文字の両方を伝える
keyEvent(e,d){const id=e.code||e.key;let k=SP[e.key],ch=null;if(!k&&e.key.length===1){let c=e.key.toUpperCase(),s=false;if(SH[c]){c=SH[c];s=true}k=KM[c];if(k)ch=s?[7,0]:null}
if(d){if(k){this.down.set(id,[k,ch]);this.scan()}if(e.ctrlKey)return false;const A={ArrowUp:91,ArrowDown:10,ArrowLeft:8,ArrowRight:9,Home:31}[e.key];if(A){this.key(A);return true}return false}
this.down.delete(id);this.scan();return false}
scan(){this.mx.fill(0);for(const[k,s]of this.down.values()){this.mx[k[0]]|=1<<k[1];if(s)this.mx[s[0]]|=1<<s[1]}}
pressChar(c){let k=c===13?[6,0]:c===8?[6,5]:null,h=null;if(!k){let u=String.fromCharCode(c).toUpperCase();if(u===' ')k=[6,7];else{if(SH[u]){u=SH[u];h=[7,0]}k=KM[u]}}if(k){this.down.set('paste',[k,h]);this.scan()}}
key(c){if(this.own)super.key(c)}
clear(){this.mem.fill(32,0x3c00,0x4000);this.mem[0x4020]=0;this.mem[0x4021]=0x3c}
releaseKeys(){this.down.clear();this.mx.fill(0)}}
const TEXT={hint:'BASIC の印は「READY」、モニターの印は「*」です。中断（BREAK）は Esc か Ctrl+C。矢印キーは実機の ↑↓←→ と同じ所につながっています。モニターは BASIC で「BYE」、戻るのは「Q」。',
rom:'お持ちの Level II ROM（12KB）を 0000 に置くと、実機と同じ BASIC で起動します。ROM は同梱していません。実機 ROM では、このページのディスクは使えません（カセットは使えます）。実機 ROM での動作は確かめていません。',
tape:`<table><tr><td>CSAVE "A"</td><td>プログラムをテープに録音</td></tr><tr><td>CLOAD / CLOAD "A"</td><td>読み込む（名前を付けると、その名前をさがします）。先に「巻き戻し」を押してください</td></tr></table><p class="hint">信号は実機と同じですが、中身は GW-BASIC の形なので、実機のテープのプログラムとは入れ替えられません。</p>`,
help:`<h3>TRS-80 Model I</h3><p>1977 年に Radio Shack が発売したパソコンです。64 桁 16 行の文字と、128×48 の点を表示します。CPU は 1.77 MHz の Z80、RAM は 48KB です。</p>
<h3>BASIC</h3><p>GW-BASIC の文に、TRS-80 の次の文を足しています。</p><table>
<tr><td>SET(x,y) RESET(x,y)</td><td>点をつける・消す。x は 0～127、y は 0～47</td></tr>
<tr><td>POINT(x,y)</td><td>点がついていれば -1</td></tr>
<tr><td>PRINT@n, …</td><td>画面の n 番目（0～1023、1 行 64）から表示</td></tr>
<tr><td>CLS　LOCATE 行,桁</td><td>画面を消す / 表示する場所（1 から）</td></tr>
<tr><td>SOUND 周波数,長さ</td><td>音を出す。長さは 50 分の 1 秒が単位。BEEP も使えます</td></tr>
<tr><td>CSAVE　CLOAD</td><td>カセット</td></tr>
<tr><td>SAVE "D1:NAME"　LOAD　RUN</td><td>ディスク。D1: D2: は 140KB、H1: は 4MB。SAVE の最後に ,A を付けると文字で保存</td></tr>
<tr><td>FILES　KILL　NAME … AS …</td><td>一覧・消す・名前を変える</td></tr>
<tr><td>OPEN "NAME" FOR OUTPUT AS #1</td><td>データのファイル。PRINT#1, INPUT#1, LINE INPUT#1, EOF(1), CLOSE</td></tr>
<tr><td>WIDTH 32</td><td>大きい字にする（CLS で戻る）</td></tr>
<tr><td>BYE</td><td>モニターへ</td></tr></table>
<p>変数は A%（整数）A!（単精度）A#（倍精度）A$（文字）。PRINT USING、WHILE～WEND、ON ERROR GOTO、RENUM、AUTO、DEF FN、LINE INPUT も使えます。Level II BASIC とは別のものなので、市販ソフトは動かないことがあります。DRAW・CIRCLE・EDIT・CHAIN はありません。</p>
<h3>モニター</h3>`+HELP_MON()+`<p>自作の機械語は C000 から置くのが安全です。4300 から 7BD0 あたりまでは BASIC が使います。</p>
<table><tr><td>0033H</td><td>A の文字を表示</td></tr><tr><td>002BH / 0049H</td><td>キーを調べる（なければ 0）/ 待つ</td></tr><tr><td>01C9H / 0060H</td><td>画面を消す / BC の回数だけ待つ</td></tr><tr><td>3C00H～3FFFH</td><td>画面のメモリ</td></tr><tr><td>3801H～3880H</td><td>キーボードの行列</td></tr><tr><td>ポート FFH</td><td>カセットと音</td></tr></table>`};
MACHINES.trs80={id:'trs80',name:'TRS-80 Model I',clock:1774080,files:['rom-trs80.js','samples-trs80.js'],screen:{w:512,h:192,cssW:820,cssH:560},sound:true,boots:[{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'}],ramTop:0x10000,ramBase:0x4000,samples:()=>SAMPLES_TRS80,basicSamples:()=>BASIC_TRS80,hint:TEXT.hint,help:TEXT.help,romNote:TEXT.rom,tapeHelp:TEXT.tape,tapeNote:'信号は Level II BASIC と同じ 500 ボーです。',sources:[['basic/trs80.asm','モニターと画面・キー'],['basic/trs80b.asm','TRS-80 の BASIC の文とカセット'],['basic/glue.asm','BASIC の入出力'],['basic/math1.asm','計算パッケージ'],['basic/core.asm','BASIC 本体（GW-BASIC から変換）']],romBase:0,romMax:0x3000,memStart:0x3c00,asmOrg:0xc000,create:h=>new Trs80(h)};
})();
