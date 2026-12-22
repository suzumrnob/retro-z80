// PC-8001：CRTC (μPD3301) と DMA (μPD8257) が画面のメモリを読んで表示する。キーボードの行列、600 ボーのカセット (μPD8251)、ビープ
(()=>{
// 文字の形: 80～9F と E0～F7 の図形は、PC-8001 の並びに合わせて描いたオリジナル
// （素材のファイルはこの機種を選んだときに読まれるので、使うときに作る）
const makeFont=()=>{const f=FONT80.slice(),set=(c,b)=>f.set(b,c*8),L=(u,d,l,r)=>Array.from({length:8},(_,y)=>{let v=0;if(y===4)v|=(l?0xf0:0)|(r?0x1f:0)|0x10;if(y<4&&u||y>4&&d)v|=0x10;return v});
for(let i=0;i<8;i++){set(0x80+i,Array.from({length:8},(_,y)=>y>=7-i?255:0));if(i<7)set(0x88+i,Array(8).fill(0xff<<7-i&255))}
[[1,1,1,1],[1,0,1,1],[0,1,1,1],[1,1,1,0],[1,1,0,1]].forEach((a,i)=>set(0x8f+i,L(...a)));set(0x94,[255,0,0,0,0,0,0,0]);set(0x95,[0,0,0,0,255,0,0,0]);set(0x96,Array(8).fill(16));set(0x97,Array(8).fill(1));
[[0,1,0,1],[0,1,1,0],[1,0,0,1],[1,0,1,0]].forEach((a,i)=>{set(0x98+i,L(...a));const g=L(...a);g[4]=0;const c=[[0,0,0,0,7,8,16,16],[0,0,0,0,0xc0,0x20,16,16],[16,16,16,8,7,0,0,0],[16,16,16,0x20,0xc0,0,0,0]][i];set(0x9c+i,c)});
set(0xe0,[0,0,0,255,0,255,0,0]);set(0xe1,[16,16,16,31,16,31,16,16]);set(0xe2,[16,16,16,255,16,255,16,16]);set(0xe3,[16,16,16,240,16,240,16,16]);
for(let y=0;y<8;y++){f[0xe4*8+y]=(2<<y)-1&255;f[0xe5*8+y]=0xff<<7-y&255;f[0xe6*8+y]=0xff>>y;f[0xe7*8+y]=0xff<<y&255;f[0xee*8+y]=1<<y;f[0xef*8+y]=128>>y;f[0xf0*8+y]=1<<y|128>>y}
set(0xe8,[8,28,62,127,127,28,62,0]);set(0xe9,[0x36,127,127,127,62,28,8,0]);set(0xea,[8,28,62,127,62,28,8,0]);set(0xeb,[28,28,107,127,107,8,62,0]);set(0xec,[60,126,255,255,255,255,126,60]);set(0xed,[60,66,129,129,129,129,66,60]);
[...'円年月日時分秒'].forEach((c,i)=>set(0xf1+i,MISAKI[c]));[...KATA63].forEach((c,i)=>set(0xa1+i,MISAKI[c]));set(0x5c,[0xc6,0x6c,0x38,0xfe,0x38,0xfe,0x38,0]);return f};
// キー: 番号 0～9 の行の、下のビットから
const KM={};['','','@ABCDEFG','HIJKLMNO','PQRSTUVW','XYZ[\\]^-','01234567','89:;,./_'].forEach((s,r)=>[...s].forEach((c,b)=>KM[c]=[r,b]));
const SH={'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','=':'-','~':'^','|':'\\','`':'@','{':'[','}':']','+':';','*':':','<':',','>':'.','?':'/'};
const SP={Enter:[1,7],Home:[8,0],ArrowUp:[8,1],ArrowRight:[8,2],Backspace:[8,3],Delete:[8,3],Alt:[8,4],Shift:[8,6],Control:[8,7],F1:[9,1],F2:[9,2],F3:[9,3],F4:[9,4],' ':[9,6],Escape:[9,7],End:[9,0],ArrowDown:[8,1,1],ArrowLeft:[8,2,1],Insert:[8,3,1]};
const KEY={ArrowUp:30,ArrowDown:31,ArrowLeft:29,ArrowRight:28,Home:11,Delete:127,Insert:18,Tab:9};
// 8251 とモデム: 1=2400Hz、0=1200Hz
class Modem{
constructor(m){this.m=m;this.H=m.clock/4800;this.B=m.clock/600;this.reset()}
reset(){this.mode=-1;this.cmd=0;this.txEnd=0;this.on=false;this.rx=[];this.dec=null}
ctl(v){if(this.mode<0){this.mode=v;return}if(v&0x40){this.mode=-1;this.cmd=0;return}this.cmd=v;if(v&4){this.rx=[];this.dec=null}if(v&1)this.txEnd=this.m.cpu.cycles}
motor(on){if(this.on&&!on&&this.cmd&1)this.fill();this.on=on;if(on&&this.cmd&1){this.txEnd=this.m.cpu.cycles;this.m.cass.lastOut=this.txEnd-1e7}if(!on)this.m.cass.playing=false}
tone(b){const c=this.m.cass,n=b?8:4,d=b?this.H:this.H*2;for(let i=0;i<n;i++){this.txEnd+=d;c.toggle(Math.round(this.txEnd))}}
fill(){const t=this.m.cpu.cycles;while(this.txEnd<t)this.tone(1)}
tx(v){if(!(this.cmd&1)||!this.on)return;this.fill();this.tone(0);for(let i=0;i<8;i++)this.tone(v>>i&1);this.tone(1);this.tone(1)}
poll(){if(!this.on||!(this.cmd&4))return;const c=this.m.cass,t=this.m.cpu.cycles;if(c.rec)c.flush();if(!c.data.length){c.lastRd=t;return}
if(!c.playing||t-c.lastRd>this.m.clock*.5){if(c.pos>=c.length)c.pos=0;c.playing=true;c.segT=t;this.dec=null}c.lastRd=t;
while(c.pos<c.length&&c.segT+c.data[c.pos]<=t){const d=c.data[c.pos++],a=c.segT;c.segT+=d;const v=d>this.H*3?-1:d>this.H*1.5?0:1;let q=this.dec;if(!q){if(v===0)this.dec={s:a,n:0,v:0};continue}
while((q=this.dec)&&q.s+(q.n+1.5)*this.B<c.segT){if(q.n===8){this.rx.push(q.v);if(this.rx.length>1)this.rx.shift();this.dec=null}else{if(v===1)q.v|=1<<q.n;q.n++}}}
if(c.pos>=c.length&&t-c.segT>this.m.clock*2){c.pos=0;c.segT=t}}
stat(){this.poll();const t=this.m.cpu.cycles;return(this.txEnd-t<this.B*11?1:0)|(this.rx.length?2:0)|(this.txEnd<=t?4:0)|0x80}
read(){this.poll();return this.rx.length?this.rx.shift():0}}
class Pc8001 extends MachineBase{
constructor(h){super(3993600,h);this.mon.sp0=0xe9f0;this.mon.monRet=ROMS.pc8001.sym.MONRET;this.monWidth=16;this.lpt='';this.mx=new Uint8Array(16);this.down=new Map();this.s=new Screen80();this.s.font=makeFont();this.usart=new Modem(this);this.own=true;this.p30=this.p40=0;this.crt=[];this.dma=new Uint16Array(9)}
loadRoms(){this.mem.fill(0,0,0x8000);loadRom(this.mem,'pc8001');this.own=true}
rd(a){return this.mem[a]}
wr(a,v){if(a>=0x8000||!this.protect)this.mem[a]=v}
vbl(){return this.cpu.cycles%66560>66560*.78}
in(p){p&=255;if(p<16)return~this.mx[p]&255;if(p<0x20)return 255;if(p<0x30)return p&1?this.usart.stat():this.usart.read();
if(p>=0x40&&p<0x50)return(this.vbl()?0x20:0)|0x10|0x0a;if(p>=0x50&&p<0x60)return p&1?(this.con?0x10:0)|(this.vbl()?2:0):0;if(p===0x68)return this.dmam&4?4:0;
if(this.own&&p>=0xe0&&p<0xf0){const v=this.devIn(p-0xe0);if(v!==undefined)return v}return 255}
out(p,v){p&=255;if(p>=0x20&&p<0x30){p&1?this.usart.ctl(v):this.usart.tx(v)}else if(p>=0x30&&p<0x40){const o=this.p30;this.p30=v;if((o^v)&8)this.usart.motor(!!(v&8))}
else if(p>=0x40&&p<0x50){this.p40=v;this.beep(v>>5&1)}else if(p>=0x50&&p<0x60)this.crtc(p&1,v);
else if(p>=0x60&&p<0x68){const i=p-0x60;this.dma[i]=this.ff?this.dma[i]&255|v<<8:this.dma[i]&0xff00|v;this.ff^=1}else if(p===0x68){this.dmam=v;this.ff=0}
else if(this.own&&p>=0xe0&&p<0xf0)this.devOut(p-0xe0,v)}
// CRTC: 50H 値 51H 命令
crtc(c,v){if(c){this.cc=v>>5;this.cp=[];if(this.cc===0){this.con=false}else if(this.cc===1){this.con=true;this.rev=v&1}else if(this.cc===4)this.cur=v&1;return}
this.cp.push(v);if(this.cc===0&&this.cp.length<=5)this.crt=this.cp.slice();else if(this.cc===4&&this.cp.length===2)[this.cx,this.cy]=this.cp}
reset(boot){this.disk.reset();this.usart.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.brk=false;this.releaseKeys();this.con=false;this.cur=0;this.cx=this.cy=0;this.dmam=0;this.ff=0;this.cp=[];this.cc=7;this.p40=0;this.beep(0);if(this.own)loadRom(this.mem,'pc8001');this.cpu.reset()}
ready(){return this.idle>200&&!this.queued}
// 画面のメモリ → 文字と属性
expand(){const s=this.s,P=this.crt,n=Math.min(80,(P[0]&127)+2||80),at=(P[4]&31)+1,md=P[4]>>5,rows=Math.min(25,(P[1]&63)+1||25),pair=!(md&1),pitch=n+(pair?at*2:0),m=this.mem;let a=this.dma[4],cl=7,fl=0;s.rows=rows;s.lh=Math.min(16,200/rows|0);
if(!this.con||!(this.dmam&4)){s.ch.fill(32);s.at.fill(0);return false}const col=(md&3)===2&&!(this.p30&2),blink=performance.now()%1000<300;s.at.fill(7);s.ch.fill(32);
for(let r=0;r<rows;r++,a+=pitch){const f=new Int16Array(81).fill(-1);if(pair)for(let i=at-1;i>=0;i--){const x=m[a+n+i*2&65535];if(x<80)f[x]=m[a+n+i*2+1&65535]}
for(let c=0;c<n;c++){const v=f[c];if(v>=0){if(col&&v&8){cl=v>>5;fl=fl&~0x80|(v&16?0x80:0)}else{fl=(col?fl&0x80:v&0x80)|(v&4?8:0)|(v&32?16:0)|(v&16?32:0)|(v&1||v&2&&blink?0x100:0);if(!col)cl=7}}
const i=r*80+c;s.ch[i]=fl&0x100?32:m[a+c&65535];s.at[i]=cl|fl&(fl&0x100?0x3f:0xff)}}
if(this.rev)for(let i=0;i<2000;i++)s.at[i]^=8;return true}
draw(px){this.expand();const w=!(this.p30&1);px.fill(this.s.off);this.s.draw(px,this.cur&&performance.now()%800<480?this.cy*80+this.cx:-1,w)}
text(){this.expand();const s=!(this.p30&1)?2:1;return this.s.text().split('\n').map(l=>s===2?[...l].filter((_,i)=>!(i&1)).join('').trimEnd():l).join('\n')}
clear(){}
keyEvent(e,d){const id=e.code||e.key;let k=SP[e.key],sh=false;if(k&&k[2])sh=true;if(!k&&e.key.length===1){let c=e.key;if(/[A-Z]/.test(c))sh=true;c=c.toUpperCase();if(SH[c]){c=SH[c];sh=true}k=KM[c]}
if(d){if(k){this.down.set(id,[k,sh]);this.scan()}if(!this.own)return!!k&&!e.ctrlKey;if(e.ctrlKey){return false}const c=KEY[e.key];if(c!==undefined){this.key(e.key==='Home'&&e.shiftKey?12:c);return true}return false}
this.down.delete(id);this.scan();return false}
scan(){this.mx.fill(0);for(const[k,s]of this.down.values()){this.mx[k[0]]|=1<<k[1];if(s)this.mx[8]|=64}}
pressChar(c){let k=c===13?[1,7]:c===8?[8,3]:c===3?[9,0]:null,s=false;if(!k){let u=String.fromCharCode(c);if(u===' ')k=[9,6];else{if(/[a-z]/.test(u));u=u.toUpperCase();if(SH[u]){u=SH[u];s=true}k=KM[u]}}if(k){this.down.set('paste',[k,s]);this.scan()}}
releaseKeys(){this.down.clear();this.mx.fill(0)}
paste(t){super.paste(MACHINES.pc8001.enc(t))}
// ビープは 2400Hz
audio(rate){const t1=this.cpu.cycles,t0=this.sndT||t1;this.sndT=t1;const n=Math.max(0,Math.min(rate/5|0,Math.round((t1-t0)/this.clock*rate))),b=new Float32Array(n),s=this.snd;this.snd=[];let k=0,l=this.sl||0;for(let i=0;i<n;i++){const t=t0+i/rate*this.clock;while(k<s.length&&s[k]<=t){l=s[k+1];k+=2}if(l){this.bp=((this.bp||0)+2400/rate)%1;b[i]=this.bp<.5?.08:-.08}}while(k<s.length){l=s[k+1];k+=2}this.sl=l;return b}}
// カナと図形の文字の番号
const G=[...'▁▂▃▄▅▆▇█▏▎▍▌▋▊▉┼┴┬┤├▔─│▕┌┐└┘╭╮╰╯'],G2=[...'═╞╪╡◢◣◥◤♠♥♦♣●○╱╲╳円年月日時分秒'],MAP={},BACK={};const maps=()=>{if(MAP['¥'])return;KATA63.split('').forEach((c,i)=>MAP[c]=0xa1+i);G.forEach((c,i)=>MAP[c]=0x80+i);G2.forEach((c,i)=>MAP[c]=0xe0+i);MAP['¥']=0x5c;for(const k in MAP)if(k!=='¥')BACK[MAP[k]]=k};
const enc=t=>{maps();let o='';for(const c of t){if(c.charCodeAt(0)<128||MAP[c]){o+=MAP[c]?String.fromCharCode(MAP[c]):c;continue}for(const x of toHalfKana(c)){const v=MAP[x]||(x.charCodeAt(0)<128?x.charCodeAt(0):0);o+=v?String.fromCharCode(v):String.fromCharCode(0x100)}}return o},dec=t=>(maps(),[...t]).map(c=>BACK[c.charCodeAt(0)]||c).join('');
const help=`<h3>PC-8001</h3><p>1979 年に NEC が発売したパソコンです。80 桁 25 行の文字を 8 色で表示し、160×100 の点も打てます。CPU は 4 MHz の Z80、RAM は 32KB です。色は 1 行に 20 か所まで変えられます（実機と同じ制限。超えた分は前の色のまま）。</p>
<h3>BASIC</h3><p>NEC の N-BASIC ではなく、GW-BASIC を Z80 に戻したものに、PC-8001 の画面の文を足しています。</p><table>
<tr><td>COLOR 色</td><td>文字と点の色。0 黒 1 青 2 赤 3 紫 4 緑 5 水色 6 黄 7 白</td></tr>
<tr><td>WIDTH 80,25　WIDTH 40,20</td><td>桁数（40 か 80）と行数（20 か 25）</td></tr>
<tr><td>LOCATE 行,桁</td><td>表示する場所（1 から）。N-BASIC とは順番が逆です</td></tr>
<tr><td>PSET(x,y),色　PRESET(x,y)</td><td>点をつける・消す。x は 0～159、y は 0～99。色は 2×4 の点ごとに 1 色</td></tr>
<tr><td>LINE(x,y)-(x,y),色,B</td><td>線。B で四角、BF で中を塗る</td></tr>
<tr><td>POINT(x,y)　SCREEN(行,桁)</td><td>点の色（なければ 0）/ その場所の文字の番号</td></tr>
<tr><td>BEEP　BEEP 1　BEEP 0</td><td>ビープ / 鳴らし続ける / 止める</td></tr>
<tr><td>CLS　PRINT CHR$(12)</td><td>画面を消す</td></tr>
<tr><td>CSAVE "NAME"　CLOAD "NAME"</td><td>カセット</td></tr>
<tr><td>SAVE "D1:NAME"　LOAD　RUN　FILES　KILL</td><td>ディスク。D1: D2: は 140KB、H1: は 4MB。SAVE の最後に ,A を付けると文字で保存</td></tr>
<tr><td>OPEN "NAME" FOR OUTPUT AS #1</td><td>データのファイル。PRINT#1, INPUT#1, LINE INPUT#1, EOF(1), CLOSE</td></tr>
<tr><td>BYE</td><td>モニターへ</td></tr></table>
<p>カタカナと図形の文字も使えます。ひらがな・カタカナは半角カナになります。SOUND・SCREEN（文）・CONSOLE・TERM・DRAW・CIRCLE・EDIT・CHAIN はありません。CP/M 版の GW-BASIC と、画面の文は同じです。</p>
<h3>画面での編集</h3><table><tr><td>矢印</td><td>カーソルを動かす。画面のどの行でも、直して Enter を押すと入力になります</td></tr><tr><td>Insert　Delete　Backspace</td><td>空白を入れる / その場所の字を消す / 左の字を消す</td></tr><tr><td>Home　Shift+Home</td><td>左上へ / 画面を消す</td></tr><tr><td>Ctrl+U</td><td>その行を消す</td></tr><tr><td>Esc　Ctrl+C</td><td>中断（STOP）</td></tr></table>
<h3>モニター</h3>`+HELP_MON().replace(/([^0-9A-F])4000/g,'$1C000').replace(/40FF/g,'C0FF').replace('5000','D000')+`<p>自作の機械語は C000 から置くのが安全です（BASIC のプログラムが長いときは、先に CLEAR ,&HBFFF）。</p>
<table><tr><td>0257H</td><td>A の文字を表示（実機と同じ番地）</td></tr><tr><td>025AH / 025DH / 0260H</td><td>キーを調べる（なければ 0）/ 待つ / 画面を消す</td></tr><tr><td>F300H～FEB7H</td><td>画面のメモリ。1 行 120 バイトで、文字 80 と属性 20 組（桁, 属性）</td></tr><tr><td>属性</td><td>bit7～5 緑赤青、bit4 点、bit3 1。bit3 が 0 なら反転など</td></tr><tr><td>ポート 00H～09H</td><td>キーボードの行列（押すと 0）</td></tr><tr><td>ポート 40H</td><td>書: bit5 ビープ　読: bit5 画面を書き終えた所</td></tr></table>`;
MACHINES.pc8001={id:'pc8001',name:'PC-8001',clock:3993600,files:['fonts-kana.js','rom-pc8001.js','screen80.js','samples-pc8001.js'],screen:{w:640,h:200,cssW:820,cssH:560},sound:true,enc,dec,boots:[{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'}],ramTop:0x10000,ramBase:0x8000,samples:()=>SAMPLES_PC8001,basicSamples:()=>BASIC_PC8001,
hint:'BASIC の印は「Ok」、モニターの印は「*」です。中断（STOP）は Esc か Ctrl+C。矢印キーで画面のどの行でも直せます。モニターは BASIC で「BYE」、戻るのは「Q」。',help,
romNote:'お持ちの N-BASIC ROM（24KB）を 0000 に置くと、実機と同じ BASIC で起動する作りにしています。ROM は同梱していません。実機 ROM では、このページのディスクは使えません。実機 ROM での動作は確かめていません。',
tapeHelp:`<table><tr><td>CSAVE "A"</td><td>プログラムをテープに録音（名前は 6 文字まで）</td></tr><tr><td>CLOAD / CLOAD "A"</td><td>読み込む。先に「巻き戻し」を押してください</td></tr></table><p class="hint">信号は実機と同じですが、中身は GW-BASIC の形なので、実機のテープのプログラムとは入れ替えられません。</p>`,tapeNote:'信号は実機と同じ 600 ボー（1200Hz / 2400Hz）です。',
sources:[['basic/pc8001.asm','画面・キー'],['basic/screen.asm','画面エディター'],['basic/monitor.asm','モニター'],['basic/pc8001b.asm','BASIC の文とカセット'],['basic/gfx.asm','点と線'],['basic/glue.asm','BASIC の入出力'],['basic/math1.asm','計算パッケージ'],['basic/core.asm','BASIC 本体（GW-BASIC から変換）']],romBase:0,romMax:0x8000,memStart:0xf300,asmOrg:0xc000,create:h=>new Pc8001(h)};
})();
