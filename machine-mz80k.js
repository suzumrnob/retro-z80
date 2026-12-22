// MZ-80K：RAM の多い「クリーンコンピューター」。40x25 の文字、8255 (キー・カセット)、8253 (音)
(()=>{
// キーの行列（行 0～9、ビットは下から）。英数字の並びは実機をもとにしたもの、ほかは確かめていない
const KM={};['13579-','24680','QETUO@','WRYIP[','ADGJL:','SFHK;]','ZCBM.','XVN,/'].forEach((s,r)=>[...s].forEach((c,b)=>KM[c]=[r,b]));
const SH={'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','=':'-','+':';','*':':','<':',','>':'.','?':'/'};
const SP={Shift:[8,0],' ':[9,1],Enter:[8,4],Home:[8,1],Backspace:[8,2],Escape:[8,3],ArrowDown:[9,2],ArrowUp:[9,2,1],ArrowRight:[9,3],ArrowLeft:[9,3,1]};
const KEY={ArrowUp:30,ArrowDown:31,ArrowLeft:29,ArrowRight:28,Home:11,Delete:127,Insert:18,Tab:9};
class Mz80k extends MachineBase{
constructor(h){super(2e6,h);const S=ROMS.mz80k.sym;this.sym=S;this.mon.sp0=0xcff0;this.mon.monRet=S.MONRET;this.lpt='';this.mx=new Uint8Array(16);this.down=new Map();this.own=true;this.ctr=[{n:0},{n:0},{n:0}];this.pc=0;this.gate=0;this.ev=[];this.toneF=0;this.phase=0}
loadRoms(){this.mem.fill(0,0,0x1000);loadRom(null,'mz80k',(a,v)=>{if(a<0x1000)this.mem[a]=v});this.own=true;this.makeFont()}
loadBasic(){loadRom(null,'mz80k',(a,v)=>{if(a>=0x1200)this.mem[a]=v})}
// 表示の番号ごとの形: ROM の変換表から作る
makeFont(){const J=jisFont(),t=this.mem.slice(this.sym.CTAB,this.sym.CTAB+256),f=this.font=new Uint8Array(2048);for(let c=33;c<256;c++)if(t[c])f.set(J.subarray(c*8,c*8+8),t[c]*8);for(let q=0;q<16;q++)for(let y=0;y<8;y++)f[(0xf0+q)*8+y]=(q>>(y>>2)*2&1?0xf0:0)|(q>>(y>>2)*2+1&1?15:0)}
rd(a){if((a&0xf000)===0xe000)return this.io(a&15);if(a>=0xd400&&a<0xe000)return this.mem[0xd000|a&0x3ff];return this.mem[a]}
rdm(a){return this.mem[a]}
wr(a,v){if(a<0x1000){if(!this.protect)this.mem[a]=v}else if((a&0xf000)===0xe000)this.iow(a&15,v);else if(a>=0xd400&&a<0xe000)this.mem[0xd000|a&0x3ff]=v;else if(a<0xf000)this.mem[a]=v}
get motor(){return this.mot}
io(r){const t=this.cpu.cycles;switch(r){case 1:return~this.mx[this.pa&15]&255;case 2:{let v=this.pc&15;if(this.mot)v|=16;if(this.mot&&!(this.cass.rec&&t-this.cass.lastOut<this.clock*.05)&&(this.cass.input(t),!(this.cass.pos&1)))v|=32;/* 高い波が偶数番目 */if(t%1e6<5e5)v|=64;if(t%33333<26000)v|=128;return v}case 8:return t/31250&1;case 4:case 5:case 6:{const c=this.ctr[r-4],v=this.count(r-4);if(c.lt!==undefined){const x=c.lt;c.hi^=1;if(!c.hi){const y=x>>8;c.lt=undefined;return y}return x&255}c.hi^=1;return c.hi?v&255:v>>8}}return r<4?this.pa&255:0xff}
count(i){const c=this.ctr[i],p=i===0?2:i===1?64:64*(this.ctr[1].n||65536);return((c.n||65536)-Math.floor((this.cpu.cycles-(c.t||0))/p)%(c.n||65536))&65535}
iow(r,v){if(r===0)this.pa=v;else if(r===2)this.setC(v&15);else if(r===3){if(!(v&128)){const b=1<<(v>>1&7);this.setC(v&1?this.pc|b:this.pc&~b)}}
else if(r>=4&&r<7){const c=this.ctr[r-4];if(c.w){c.n=c.lo|v<<8;c.w=0;c.t=this.cpu.cycles;if(r===4)this.tone()}else{c.lo=v;c.w=1}}else if(r===7){const c=this.ctr[v>>6];if(c){if(v&0x30){c.w=0;c.hi=0;c.lt=undefined}else{c.lt=this.count(v>>6);c.hi=0}}}else if(r===8){this.gate=v&1;this.tone()}}
setC(v){const o=this.pc;this.pc=v;if(v&~o&8)this.mot=!this.mot;if((v^o)&2&&this.mot)this.cass.toggle(this.cpu.cycles)}
tone(){const n=this.ctr[0].n;this.ev.push(this.cpu.cycles,this.gate&&n>20?1e6/n:0)}
in(p){p&=255;if(this.own&&p>=0xe0&&p<0xf0){const v=this.devIn(p-0xe0);if(p===0xe9&&v===2)this.loadBasic();if(v!==undefined)return v}return 255}
out(p,v){p&=255;if(this.own&&p>=0xe0&&p<0xf0)this.devOut(p-0xe0,v)}
reset(boot){this.disk.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.brk=false;this.releaseKeys();this.pa=0;this.pc=0;this.mot=false;this.gate=0;this.tone();if(this.own){this.loadRoms();if(boot!=='mon')this.loadBasic()}this.cpu.reset()}
ready(){return this.idle>200&&!this.queued}
draw(px){const m=this.mem,F=this.font,S=this.sym,on=rgb(212,240,222),off=rgb(5,9,8),cur=this.own&&m[S.CURON]&&performance.now()%800<480?m[S.CY]*40+m[S.CX]:-1;
for(let i=0;i<1000;i++){const c=m[0xd000+i],o=(i/40|0)*2560+(i%40)*8;for(let y=0;y<8;y++){const b=i===cur?255:F[c*8+y];for(let x=0;x<8;x++)px[o+y*320+x]=b>>7-x&1?on:off}}}
text(){const m=this.mem,t=m.subarray(this.sym.CTAB,this.sym.CTAB+256),B={};for(let c=33;c<127;c++)B[t[c]]=c;const o=[];for(let r=0;r<25;r++)o.push(Array.from(m.subarray(0xd000+r*40,0xd028+r*40),c=>c>=0xf0?'#':String.fromCharCode(B[c]||32)).join('').trimEnd());return o.join('\n')}
clear(){}
keyEvent(e,d){const id=e.code||e.key;let k=SP[e.key],sh=!!(k&&k[2]);if(!k&&e.key.length===1){let c=e.key.toUpperCase();if(SH[c]){c=SH[c];sh=true}k=KM[c]}
if(d){if(k){this.down.set(id,[k,sh]);this.scan()}if(!this.own)return!!k&&!e.ctrlKey;if(e.ctrlKey)return false;const c=KEY[e.key];if(c!==undefined){this.key(e.key==='Home'&&e.shiftKey?12:c);return true}return false}
this.down.delete(id);this.scan();return false}
scan(){this.mx.fill(0);for(const[k,s]of this.down.values()){this.mx[k[0]]|=1<<k[1];if(s)this.mx[8]|=1}}
pressChar(c){let k=c===13?[8,4]:null,s=false;if(!k){let u=String.fromCharCode(c).toUpperCase();if(u===' ')k=[9,1];else{if(SH[u]){u=SH[u];s=true}k=KM[u]}}if(k){this.down.set('paste',[k,s]);this.scan()}}
releaseKeys(){this.down.clear();this.mx.fill(0)}
paste(t){super.paste(jisEnc(t))}
audio(rate){const t1=this.cpu.cycles,t0=this.sndT||t1;this.sndT=t1;const n=Math.max(0,Math.min(rate/5|0,Math.round((t1-t0)/this.clock*rate))),b=new Float32Array(n),e=this.ev;this.ev=[];let k=0;for(let i=0;i<n;i++){const t=t0+i/rate*this.clock;while(k<e.length&&e[k]<=t){this.toneF=e[k+1];k+=2}if(this.toneF){this.phase=(this.phase+this.toneF/rate)%1;b[i]=this.phase<.5?.09:-.09}}while(k<e.length){this.toneF=e[k+1];k+=2}return b}}
const help=`<h3>MZ-80K</h3><p>1978 年にシャープが発売したパソコンです。40 桁 25 行の文字を表示し、CPU は 2 MHz の Z80、RAM は 48KB です。本体の ROM は 4KB のモニターだけで、BASIC はカセットから RAM に読み込む作りでした。ここでは起動のたびに、BASIC を RAM に置いた状態から始めます。</p>
<h3>BASIC</h3><p>シャープの BASIC SP-5030 ではなく、GW-BASIC を Z80 に戻したものに、MZ-80K の次の文を足しています。</p><table>
<tr><td>SET(x,y)　RESET(x,y)</td><td>点をつける・消す。x は 0～79、y は 0～49（SP-5030 と違い、かっこが要ります）</td></tr>
<tr><td>LINE(x,y)-(x,y),1,B</td><td>線。B で四角、BF で中を塗る。PSET・PRESET も使えます</td></tr>
<tr><td>POINT(x,y)　SCREEN(行,桁)</td><td>点がついていれば 1 / その場所の文字の番号</td></tr>
<tr><td>MUSIC "C3D3E5"</td><td>曲を鳴らす。A～G、# 半音上、+ 上の段、- 下の段、R 休み、数字 0～9 は長さ（5 が 4 分音符）</td></tr>
<tr><td>TEMPO n</td><td>曲の速さ（1～7、大きいほど速い）</td></tr>
<tr><td>SOUND 周波数,長さ　BEEP</td><td>音を出す。長さは 50 分の 1 秒が単位</td></tr>
<tr><td>LOCATE 行,桁　CLS</td><td>表示する場所（1 から）/ 画面を消す</td></tr>
<tr><td>CSAVE "NAME"　CLOAD "NAME"</td><td>カセット</td></tr>
<tr><td>SAVE "D1:NAME"　LOAD　RUN　FILES　KILL</td><td>ディスク。D1: D2: は 140KB、H1: は 4MB。SAVE の最後に ,A を付けると文字で保存</td></tr>
<tr><td>OPEN "NAME" FOR OUTPUT AS #1</td><td>データのファイル。PRINT#1, INPUT#1, LINE INPUT#1, EOF(1), CLOSE</td></tr>
<tr><td>BYE</td><td>モニターへ</td></tr></table>
<p>カタカナと図形の文字も使えます。ひらがな・カタカナは半角カナになります。COLOR・DRAW・CIRCLE・EDIT・CHAIN はありません。</p>
<h3>画面での編集</h3><table><tr><td>矢印</td><td>カーソルを動かす。画面のどの行でも、直して Enter を押すと入力になります</td></tr><tr><td>Insert　Delete　Backspace</td><td>空白を入れる / その場所の字を消す / 左の字を消す</td></tr><tr><td>Home　Shift+Home</td><td>左上へ / 画面を消す</td></tr><tr><td>Ctrl+U</td><td>その行を消す</td></tr><tr><td>Esc　Ctrl+C</td><td>中断（BREAK）</td></tr></table>
<h3>モニター</h3>`+HELP_MON().replace(/([^0-9A-F])4000/g,'$1C000').replace(/40FF/g,'C0FF').replace('5000','C800')+`<p>「モニター」で起動すると、1200 から CFFF までが空いています。BASIC で起動したときは、1200 から BASIC が入っています。</p>
<table><tr><td>0006H　0012H</td><td>改行 / A の文字を表示</td></tr><tr><td>0015H</td><td>DE から 0DH までを表示（0DH は終わりの印で、改行はしない）</td></tr><tr><td>001BH　001EH</td><td>キーを調べる（なければ 0）/ BREAK なら Z</td></tr><tr><td>003EH　0044H　0047H</td><td>ベル / 11A1H の高さで音を出す / 止める</td></tr><tr><td>D000H～D3E7H</td><td>画面のメモリ（文字の番号は ASCII とは別。A～Z は 01～1A、数字は 20～29）</td></tr><tr><td>E000H～E003H</td><td>8255: キーボードの行・列、カセット、画面の合図</td></tr><tr><td>E004H～E008H</td><td>8253 と音の入・切</td></tr></table>
<p>入口の番地は実機と同じですが、渡す文字の番号は MZ の独自のものではなく ASCII と JIS カナです。画面の文字の番号も、小文字・図形・一部のカナは実機と並びが違います。</p>`;
MACHINES.mz80k={id:'mz80k',name:'MZ-80K',clock:2e6,files:['fonts-kana.js','rom-mz80k.js','samples-mz80k.js'],screen:{w:320,h:200,cssW:820,cssH:590},sound:true,enc:t=>jisEnc(t),dec:t=>jisDec(t),boots:[{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'}],ramTop:0xd000,ramBase:0x1000,samples:()=>SAMPLES_MZ80K,basicSamples:()=>BASIC_MZ80K,
hint:'BASIC の印は「Ready」、モニターの印は「*」です。中断（BREAK）は Esc か Ctrl+C。矢印キーで画面のどの行でも直せます。モニターは BASIC で「BYE」、戻るのは「Q」。',help,
romNote:'お持ちの SP-1002 などのモニター ROM（4KB）を 0000 に置くと、それで起動します。ROM は同梱していません。画面の文字の並びとキーの並びが実機と一部違うため、正しく使えないことがあります。実機 ROM での動作は確かめていません。',
tapeHelp:`<table><tr><td>CSAVE "A"</td><td>プログラムをテープに録音（名前は 6 文字まで）</td></tr><tr><td>CLOAD / CLOAD "A"</td><td>読み込む。先に「巻き戻し」を押してください</td></tr></table><p class="hint">1 と 0 の波の長さは実機に合わせていますが、中身の並びは違うので、実機のテープとは入れ替えられません。</p>`,tapeNote:'信号は実機と同じ 1200 ボーのパルス幅方式です。',
sources:[['basic/mz80k.asm','画面・キー・音'],['basic/screen.asm','画面エディター'],['basic/monitor.asm','モニター'],['basic/mz80kb.asm','BASIC の文とカセットの信号'],['basic/tape.asm','CSAVE と CLOAD'],['basic/gfx.asm','点と線'],['basic/glue.asm','BASIC の入出力'],['basic/math1.asm','計算パッケージ'],['basic/core.asm','BASIC 本体（GW-BASIC から変換）']],romBase:0,romMax:0x1000,memStart:0xd000,asmOrg:0xc000,create:h=>new Mz80k(h)};
})();
