// MSX (MSX1)：TMS9918A の画面とスプライト、AY-3-8910 の 3 音、スロットとカートリッジ、キーの行列、カセット
(()=>{
const PAL=[[0,0,0],[0,0,0],[33,200,66],[94,220,120],[84,85,237],[125,118,252],[212,82,77],[66,235,245],[252,85,84],[255,121,120],[212,193,84],[230,206,128],[33,176,59],[201,91,186],[204,204,204],[255,255,255]].map(c=>rgb(...c));
// ===== VDP =====
class Vdp{
constructor(m){this.m=m;this.vram=new Uint8Array(16384);this.fb=new Uint8Array(256*192);this.bd=new Uint8Array(192);this.reset()}
reset(){this.r=new Uint8Array(8);this.st=0;this.latch=-1;this.a=0;this.buf=0;this.line=0;this.vram.fill(0);this.fb.fill(0)}
rd(p){if(p){const s=this.st;this.st=0;this.latch=-1;this.irq();return s}this.latch=-1;const v=this.buf;this.buf=this.vram[this.a];this.a=this.a+1&16383;return v}
wr(p,v){if(!p){this.latch=-1;this.vram[this.a]=this.buf=v;this.a=this.a+1&16383;return}
if(this.latch<0){this.latch=v;this.a=this.a&0x3f00|v;return}const l=this.latch;this.latch=-1;if(v&0x80){this.r[v&7]=l;this.irq()}else{this.a=(v&63)<<8|l;if(!(v&64)){this.buf=this.vram[this.a];this.a=this.a+1&16383}}}
irq(){this.m.cpu.irq=!!(this.st&0x80&&this.r[1]&0x20)}
get mode(){return(this.r[0]&2?2:0)|(this.r[1]&0x10?1:0)|(this.r[1]&8?4:0)}// 0:32 桁 1:40 桁 2:絵 4:粗い点
step(){if(this.line<192)this.draw(this.line);else if(this.line===192){this.st|=0x80;this.irq()}if(++this.line>=262)this.line=0}
draw(y){const R=this.r,V=this.vram,F=this.fb,o=y*256,bd=this.bd[y]=R[7]&15;if(!(R[1]&0x40)){F.fill(bd,o,o+256);return}
const nt=(R[2]&15)<<10,row=y>>3,md=this.mode;
if(md===1){F.fill(bd,o,o+8);F.fill(bd,o+248,o+256);const pt=(R[4]&7)<<11,fg=R[7]>>4||bd;for(let c=0;c<40;c++){const b=V[pt+V[nt+row*40+c]*8+(y&7)];for(let x=0;x<6;x++)F[o+8+c*6+x]=b>>7-x&1?fg:bd}return}
const pt=(R[4]&7)<<11;for(let c=0;c<32;c++){const n=V[nt+row*32+c];let b,k;if(md===2){const a=((y>>6)*256+n)*8+(y&7);b=V[(R[4]&4)<<11|a&((R[4]&3)<<11|0x7ff)];k=V[(R[3]&0x80)<<6|a&((R[3]&0x7f)<<6|0x3f)]}
else if(md===4){b=0xf0;k=V[pt+n*8+((row&3)*2+(y>>2&1))]}else{b=V[pt+n*8+(y&7)];k=V[(R[3]<<6)+(n>>3)&16383]}
const f=k>>4||bd,g=k&15||bd,p=o+c*8;for(let x=0;x<8;x++)F[p+x]=b>>7-x&1?f:g}
this.sprites(y,o)}
sprites(y,o){const R=this.r,V=this.vram,at=(R[5]&0x7f)<<7,pt=(R[6]&7)<<11,big=R[1]&2,mg=R[1]&1,sz=(big?16:8)<<mg,F=this.fb,hit=this.hit||(this.hit=new Uint8Array(256));let n=0,used=false;
for(let i=0;i<32;i++){const a=at+i*4;let sy=V[a];if(sy===208)break;if(sy>208)sy-=256;let d=y-sy-1;if(d<0||d>=sz)continue;if(++n>4){if(!(this.st&0x40))this.st=this.st&0xa0|0x40|i;break}if(!used){hit.fill(0);used=true}
d>>=mg;const c=V[a+3],sx=V[a+1]-(c&0x80?32:0),p=pt+(big?V[a+2]&0xfc:V[a+2])*8+d,bits=big?V[p]<<8|V[p+16]:V[p]<<8,w=big?16:8,cl=c&15;
for(let x=0;x<w;x++){if(!(bits>>15-x&1))continue;for(let k=0;k<=mg;k++){const q=sx+(x<<mg)+k;if(q<0||q>255)continue;if(hit[q]&1)this.st|=0x20;if(cl&&!(hit[q]&2)){F[o+q]=cl;hit[q]|=2}hit[q]|=1}}}}}
// ===== PSG =====
const VOL=Array.from({length:16},(_,i)=>i?Math.pow(2,(i-15)/2)*.22:0);
class Psg{
constructor(m){this.m=m;this.reset()}
reset(){this.r=new Uint8Array(16);this.r[7]=0xb8;this.a=0;this.q=[];this.s=new Uint8Array(16);this.s[7]=0xb8;this.c=[0,0,0];this.o=[0,0,0];this.nc=0;this.n=1;this.ec=0;this.ep=0;this.dc=0}
wr(v){const a=this.a&15;this.r[a]=v;if(a<14)this.q.push(this.m.cpu.cycles,a,v)}
rd(){const a=this.a&15;if(a===14)return this.m.portA();return this.r[a]}
env(){const s=this.s[13],p=this.ep;if(p<16)return s&4?p:15-p;if(!(s&8))return 0;const k=(p>>4)&1;if(s&1)return(s&2)?(s&4?0:15):(s&4?15:0);const x=p&15;return(s&2)?((k^(s&4?0:1))?15-x:x):(s&4?x:15-x)}
audio(b,rate,t0){const N=b.length,q=this.q,s=this.s,T=111861/rate;this.q=[];let k=0;const P=i=>Math.max(1,s[i*2]|(s[i*2+1]&15)<<8);let p=[P(0),P(1),P(2)],np=Math.max(1,s[6]&31)*2,ep=Math.max(1,s[11]|s[12]<<8);
for(let i=0;i<N;i++){const t=t0+i/rate*this.m.clock;while(k<q.length&&q[k]<=t){s[q[k+1]]=q[k+2];if(q[k+1]===13){this.ep=0;this.ec=0}k+=3;p=[P(0),P(1),P(2)];np=Math.max(1,s[6]&31)*2;ep=Math.max(1,s[11]|s[12]<<8)}
this.nc+=T*2/1;while(this.nc>=np){this.nc-=np;this.n=this.n>>1^(this.n&1?0x12000:0)}
this.ec+=T;while(this.ec>=ep){this.ec-=ep;this.ep++;if(this.ep>=48)this.ep-=32}
const mx=s[7],e=this.env();let y=0;for(let c=0;c<3;c++){const hp=p[c]/2;let hi=0,left=T,ph=this.c[c];while(left>0){const st=Math.min(left,hp-ph);if(this.o[c])hi+=st;ph+=st;left-=st;if(ph>=hp-1e-9){ph=0;this.o[c]^=1}}this.c[c]=ph;const v=s[8+c],a=VOL[v&16?e:v&15];if(!a)continue;const tn=mx>>c&1?1:hi/T,ns=mx>>c+3&1?1:this.n&1;y+=a*tn*ns}
this.dc+=(y-this.dc)*.002;b[i]=y-this.dc}while(k<q.length){s[q[k+1]]=q[k+2];if(q[k+1]===13)this.ep=0;k+=3}}}
// ===== カートリッジ =====
class Cart{
constructor(b){this.b=b;this.n=b.length;this.type=this.guess();this.bank=this.type==='ascii16'?[0,0,0,0]:this.type==='konami'?[0,1,2,3]:[0,0,0,0];if(this.type==='plain'){const n=this.n,ini=b[2]|b[3]<<8,tx=b[8]|b[9]<<8;this.org=n<=0x4000?(b[0]===0x41&&b[1]===0x42&&(ini>=0x8000||!ini&&tx>=0x8000)?0x8000:0x4000):n<=0x8000?0x4000:0}}
guess(){const b=this.b,n=this.n;if(n<=0x10000)return'plain';let k=0,a8=0,a16=0;for(let i=0;i<n-2;i++)if(b[i]===0x32){const a=b[i+1]|b[i+2]<<8;if(a===0x5000||a===0x9000||a===0xb000||a===0x4000||a===0x8000||a===0xa000)k++;if(a===0x6800||a===0x7800){a8++}if(a===0x6000||a===0x7000||a===0x77ff){a8+=.5;a16++;if(a===0x6000)k+=.5}}return k>=a8&&k>=a16?'konami':a8>=a16?'ascii8':'ascii16'}
get name(){return{plain:'普通の ROM',konami:'大容量 (コナミ)',ascii8:'大容量 (ASCII 8K)',ascii16:'大容量 (ASCII 16K)'}[this.type]}
rd(a){const b=this.b,n=this.n;if(this.type==='plain'){const o=a-this.org;if(o<0)return 255;if(n<=0x4000)return o<0x4000?b[o%(n||1)]:255;return o<n?b[o]:255}
if(a<0x4000||a>=0xc000)return 255;if(this.type==='ascii16')return b[(this.bank[a>>14]*0x4000+(a&0x3fff))%n];const i=(a-0x4000)>>13;return b[(this.bank[i]*0x2000+(a&0x1fff))%n]}
wr(a,v){const t=this.type;if(t==='plain'||a<0x4000||a>=0xc000)return;if(t==='ascii8'){if(a>=0x6000&&a<0x8000)this.bank[a-0x6000>>11]=v}else if(t==='ascii16'){if(a>=0x6000&&a<0x6800)this.bank[1]=v;else if(a>=0x7000&&a<0x7800)this.bank[2]=v}
else{const i=a-0x4000>>13;if((a&0x1fff)>=0x1000&&(a&0x1fff)<0x1800||(a&0x1fff)===0&&i)this.bank[i]=v}}}
// ===== キー（日本語配列） =====
const KM={};['01234567','89-^\\@[;',':],./_AB','CDEFGHIJ','KLMNOPQR','STUVWXYZ'].forEach((s,r)=>[...s].forEach((c,b)=>KM[c]=[r,b]));
const SH={'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','=':'-','~':'^','|':'\\','`':'@','{':'[','}':']','+':';','*':':','<':',','>':'.','?':'/'};
const SP={Shift:[6,0],Control:[6,1],Alt:[6,2],CapsLock:[6,3],F1:[6,5],F2:[6,6],F3:[6,7],F4:[7,0],Escape:[7,2],Tab:[7,3],End:[7,4],Backspace:[7,5],PageDown:[7,6],Enter:[7,7],' ':[8,0],Home:[8,1],Insert:[8,2],Delete:[8,3],ArrowLeft:[8,4],ArrowUp:[8,5],ArrowDown:[8,6],ArrowRight:[8,7]};
const KEY={ArrowUp:30,ArrowDown:31,ArrowLeft:29,ArrowRight:28,Home:11,Delete:127,Insert:18,Tab:9},JB={ArrowUp:1,ArrowDown:2,ArrowLeft:4,ArrowRight:8,' ':16,z:16,Z:16,x:32,X:32};
const unb=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0));
class Msx extends MachineBase{
constructor(h){super(3579545,h);const S=ROMS.msx.sym;this.sym=S;this.mon.sp0=0xf370;this.mon.monRet=S.MONRET;this.lpt='';this.v=new Vdp(this);this.p=new Psg(this);this.mx=new Uint8Array(16);this.down=new Map();this.joy=0;this.next=1;this.rom=new Uint8Array(0xc000).fill(255);this.cart=null;this.ins=null;this.arrows='cursor';this.boot='basic'}
loadRoms(){this.user=null}
userRom(b,a){this.user=this.user||new Uint8Array(0x8000).fill(255);this.user.set(b,a)}
setCart(b){this.cart=b&&b.length?new Cart(b):null;return this.cart}
rd(a){const s=this.slot>>(a>>14)*2&3;if(s===3)return this.mem[a];if(s===0)return a<0xc000?this.rom[a]:255;if(s===1&&this.ins)return this.ins.rd(a);return 255}
rdm(a){return this.rd(a)}
wr(a,v){const s=this.slot>>(a>>14)*2&3;if(s===3)this.mem[a]=v;else if(s===1&&this.ins)this.ins.wr(a,v);else if(s===0&&!this.protect&&a<0xc000)this.rom[a]=v}
wrm(a,v){const s=this.slot>>(a>>14)*2&3;if(s===3)this.mem[a]=v;else if(s===0&&!this.protect&&a<0xc000)this.rom[a]=v}
event(){this.next+=228;this.v.step()}
portA(){const j=this.r15&0x40?0:this.joy;let v=~j&0x3f|0x40;if(!(this.pc&0x10)){this.cass.input(this.cpu.cycles);if(this.cass.level)v|=0x80}return v}
get r15(){return this.p.r[15]}
in(p){p&=255;switch(p){case 0x98:return this.v.rd(0);case 0x99:return this.v.rd(1);case 0xa2:return this.p.rd();case 0xa8:return this.slot;case 0xa9:return~this.mx[this.pc&15]&255;case 0xaa:return this.pc;case 0x90:return 0}
if(this.own&&p>=0xe0&&p<0xf0){if(p===0xef)return this.fifo.length?255:0;const v=this.devIn(p-0xe0);if(v!==undefined)return v}return 255}
out(p,v){p&=255;switch(p){case 0x98:this.v.wr(0,v);return;case 0x99:this.v.wr(1,v);return;case 0xa0:this.p.a=v;return;case 0xa1:this.p.wr(v);return;case 0xa8:this.slot=v;return;case 0xaa:this.setC(v);return;case 0xab:if(!(v&128)){const b=1<<(v>>1&7);this.setC(v&1?this.pc|b:this.pc&~b)}return;case 0x91:this.lpt+=String.fromCharCode(v);return}
if(this.own&&p>=0xe0&&p<0xf0)this.devOut(p-0xe0,v)}
setC(v){const o=this.pc;this.pc=v;if((v^o)&0x20&&!(v&0x10))this.cass.toggle(this.cpu.cycles);if((v^o)&0x80)this.p.click=v&0x80}
reset(boot){this.boot=boot;this.disk.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.brk=false;this.releaseKeys();this.v.reset();this.p.reset();this.slot=0;this.pc=0x50;this.rom.fill(255);this.ins=null;this.own=false;
if(this.user||boot==='cart'){if(this.user)this.rom.set(this.user);else{this.rom.set(unb(ROMS.cbios.main));this.rom.set(unb(ROMS.cbios.logo),0x8000)}if(this.cart){this.ins=this.cart;this.cart.bank=new Cart(this.cart.b).bank}this.mem.fill(0)}
else{this.own=true;loadRom(this.rom,'msx')}
this.cpu.reset();this.cpu.irq=false;this.next=this.cpu.cycles+228}
ready(){return this.idle>200&&!this.queued}
draw(px){const v=this.v,W=284,F=v.fb;for(let y=0;y<212;y++){const l=y-10,b=PAL[(l>=0&&l<192?v.bd[l]:v.r[7]&15)],o=y*W;px.fill(b,o,o+W);if(l>=0&&l<192)for(let x=0;x<256;x++)px[o+14+x]=PAL[F[l*256+x]]}
const m=this.mem,S=this.sym;if(this.own&&m[S.CURON]&&performance.now()%800<480&&v.mode<2){const w=v.mode===1?6:8,x=14+(v.mode===1?8:0)+(m[S.MARG]+m[S.CX])*w,y=10+m[S.CY]*8,c=PAL[v.mode===1?v.r[7]>>4:15];for(let j=0;j<8;j++)px.fill(c,(y+j)*W+x,(y+j)*W+x+w)}}
text(){const v=this.v,w=v.mode===1?40:32,nt=(v.r[2]&15)<<10,o=[];if(v.mode>1)return'';for(let r=0;r<24;r++)o.push(Array.from(v.vram.subarray(nt+r*w,nt+r*w+w),c=>c<32||c>126?' ':String.fromCharCode(c)).join('').trimEnd());return o.join('\n')}
clear(){}
keyEvent(e,d){const id=e.code||e.key;if(this.arrows==='joy'&&JB[e.key]&&!e.ctrlKey){this.joy=d?this.joy|JB[e.key]:this.joy&~JB[e.key];if(e.key.startsWith('Arrow')||!this.own)return d}
let k=SP[e.key],sh=false;if(!k&&e.key.length===1){let c=e.key;if(/[A-Z]/.test(c))sh=true;c=c.toUpperCase();if(SH[c]){c=SH[c];sh=true}k=KM[c]}
if(d){if(k){this.down.set(id,[k,sh]);this.scan()}if(!this.own)return!!k;if(e.ctrlKey)return false;const c=KEY[e.key];if(c!==undefined){this.key(e.key==='Home'&&e.shiftKey?12:c);return true}return false}
this.down.delete(id);this.scan();return false}
scan(){this.mx.fill(0);for(const[k,s]of this.down.values()){this.mx[k[0]]|=1<<k[1];if(s)this.mx[6]|=1}}
pressChar(c){let k=c===13?[7,7]:c===27?[7,2]:c===3?[7,4]:null,s=false;if(!k){let u=String.fromCharCode(c);if(u===' ')k=[8,0];else{if(/[A-Z]/.test(u))s=true;u=u.toUpperCase();if(SH[u]){u=SH[u];s=true}k=KM[u]}}if(k){this.down.set('paste',[k,s]);this.scan()}}
releaseKeys(){this.down.clear();this.mx.fill(0);this.joy=0}
key(c){if(this.own)super.key(c);else this.fifo.push(c)}
paste(t){super.paste(enc(t))}
audio(rate){const t1=this.cpu.cycles,t0=this.sndT||t1;this.sndT=t1;const b=new Float32Array(Math.max(0,Math.min(rate/5|0,Math.round((t1-t0)/this.clock*rate))));this.p.audio(b,rate,t0);return b}}
// ===== 文字の番号 =====
const HI='をぁぃぅぇぉゃゅょっ',H1='あいうえおかきくけこさしすせそ',H2='たちつてとなにぬねのはひふへほまみむめもやゆよらりるれろわん',MAP={},BACK={};
const maps=()=>{if(MAP['¥'])return;[...'♠♥♣♦○●'].forEach((c,i)=>MAP[c]=0x80+i);[...HI].forEach((c,i)=>MAP[c]=0x86+i);[...H1].forEach((c,i)=>MAP[c]=0x91+i);[...H2].forEach((c,i)=>MAP[c]=0xe0+i);[...KATA63].forEach((c,i)=>MAP[c]=0xa1+i);MAP['¥']=0x5c;for(const k in MAP)if(k!=='¥')BACK[MAP[k]]=k};
const enc=t=>{maps();let o='';for(const c of t){if(c.charCodeAt(0)<128||MAP[c]){o+=MAP[c]?String.fromCharCode(MAP[c]):c;continue}for(const x of c.normalize('NFKC').normalize('NFD').replace(/\u3099/g,'゛').replace(/\u309a/g,'゜').replace(/\u3000/g,' ')){const v=MAP[x]||(x.charCodeAt(0)<128?x.charCodeAt(0):0);o+=String.fromCharCode(v||0x100)}}return o},dec=t=>(maps(),[...t]).map(c=>BACK[c.charCodeAt(0)]||c).join('');
const help=`<h3>MSX</h3><p>1983 年に、アスキーとマイクロソフトが決めた共通の規格で、いろいろな会社が発売したパソコンです。16 色で 256×192 の点、32 枚のスプライト、3 つの音が出せます。CPU は 3.58 MHz の Z80、RAM は 64KB です。</p>
<h3>カートリッジ</h3><p>起動の選択を「カートリッジ」にすると、「ROM」タブで入れたカートリッジが動きます。本体の ROM の代わりに C-BIOS（自由に配れる互換 BIOS）を使います。アセンブラで ORG 4000H、DB 'AB' から始まるプログラムを書くと、「アセンブルして実行」でカートリッジとして動きます（サンプル「カートリッジのゲーム」）。</p>
<h3>BASIC</h3><p>MSX-BASIC ではなく、GW-BASIC を Z80 に戻したものに、MSX の画面と音の文を足しています。</p><table>
<tr><td>SCREEN 番号,大きさ</td><td>0: 40 桁の文字　1: 32 桁の文字　2: 256×192 の絵。2 つ目はスプライトの大きさ（0 8×8、1 その 2 倍、2 16×16、3 その 2 倍）</td></tr>
<tr><td>COLOR 文字,背景,まわり</td><td>色は 0～15。SCREEN 2 では、このあと描くものに効きます（全体を塗るには CLS）</td></tr>
<tr><td>PSET(x,y),色　PRESET　LINE …,色,BF</td><td>点と線（SCREEN 2）。色は横 8 点ごとに 2 色まで</td></tr>
<tr><td>CIRCLE(x,y),半径,色</td><td>円（中心・半径・色だけ）</td></tr>
<tr><td>SPRITE$(n)="…"</td><td>スプライトの形。CHR$ で 8 文字（16×16 なら 32 文字）</td></tr>
<tr><td>PUT SPRITE 面,(x,y),色,形</td><td>スプライトを置く。面は 0～31</td></tr>
<tr><td>PLAY "CDE","EFG","G2"</td><td>曲。A～G、# + -、O1～8、&lt; &gt;、L 長さ、T 速さ、V 音量、R 休み、S と M。3 音まで。終わるまで待ちます</td></tr>
<tr><td>SOUND 番号,値　BEEP</td><td>音源に直接書く（0～13）/ ベルと、音を止める</td></tr>
<tr><td>STICK(n)　STRIG(n)</td><td>0: 矢印とスペース　1・2: ジョイスティック</td></tr>
<tr><td>VPOKE 番地,値　VPEEK(番地)</td><td>画面のメモリ（0～&H3FFF）</td></tr>
<tr><td>WIDTH　LOCATE 行,桁　CLS</td><td>桁数 / 表示する場所（1 から。MSX-BASIC とは順番が逆）</td></tr>
<tr><td>CSAVE　CLOAD</td><td>カセット</td></tr>
<tr><td>SAVE "D1:NAME"　LOAD　RUN　FILES　KILL</td><td>ディスク。D1: D2: は 140KB、H1: は 4MB。SAVE の最後に ,A を付けると文字で保存</td></tr>
<tr><td>BYE</td><td>モニターへ</td></tr></table>
<p>SCREEN 2 でも LOCATE と PRINT で字を書けます（32 桁 24 行の升に合わせて）。プログラムが終わったり INPUT になったりすると、文字の画面に戻ります。絵を残すには、最後に GOTO で止めておきます。PAINT・DRAW・ON SPRITE・ON INTERVAL・KEY・TIME・SCREEN 3・EDIT はありません。ひらがなとカタカナが使えます。</p>
<h3>画面での編集</h3><table><tr><td>矢印</td><td>カーソルを動かす。画面のどの行でも、直して Enter を押すと入力になります</td></tr><tr><td>Insert　Delete　Backspace</td><td>空白を入れる / その場所の字を消す / 左の字を消す</td></tr><tr><td>Home　Shift+Home</td><td>左上へ / 画面を消す</td></tr><tr><td>Ctrl+U</td><td>その行を消す</td></tr><tr><td>Esc　Ctrl+C</td><td>中断</td></tr><tr><td>「矢印：ジョイスティック」</td><td>矢印と Space・Z（A ボタン）、X（B ボタン）がジョイスティック 1 になります</td></tr></table>
<h3>モニター</h3>`+HELP_MON().replace(/([^0-9A-F])4000/g,'$1C000').replace(/40FF/g,'C0FF').replace('5000','D000')+`<table><tr><td>00A2H　009FH　009CH</td><td>A の文字を表示 / 1 文字待つ / 打たれているか</td></tr><tr><td>004AH　004DH</td><td>VRAM HL から A へ / A を VRAM HL へ</td></tr><tr><td>0056H　005CH　0059H</td><td>VRAM を A で埋める / メモリから VRAM へ / VRAM からメモリへ</td></tr><tr><td>005FH　0047H　0062H</td><td>画面の切り替え（0～2）/ VDP に書く / 色を変える</td></tr><tr><td>0093H　00D5H　00D8H</td><td>PSG に書く / スティック / ボタン</td></tr><tr><td>00C0H　00C3H　00C6H</td><td>ベル / 画面を消す/ カーソル移動</td></tr><tr><td>F3E9H　FC9EH　FD9FH</td><td>色 / 1/60 秒の数 / 割り込みごとに呼ばれる所</td></tr></table><p>入口の番地は実機と同じです。ここにないものはありません。</p>`;
MACHINES.msx={id:'msx',name:'MSX',clock:3579545,files:['fonts-kana.js','rom-msx.js','samples-msx.js'],screen:{w:284,h:212,cssW:820,cssH:615},sound:true,joystick:true,cart:true,enc,dec,boots:[{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'},{id:'cart',name:'カートリッジ'}],ramTop:0x10000,ramBase:0x8000,samples:()=>SAMPLES_MSX,basicSamples:()=>BASIC_MSX,
hint:'BASIC の印は「Ok」、モニターの印は「*」です。中断は Esc か Ctrl+C。矢印キーで画面のどの行でも直せます。カートリッジは「ROM」タブで入れます。',help,
romNote:'お持ちの MSX1 の本体 ROM（32KB）を 0000 に置くと、それで起動します。ROM は同梱していません。実機 ROM では、このページのディスクは使えません。実機 ROM での動作は確かめていません。',
tapeHelp:`<table><tr><td>CSAVE "A"</td><td>プログラムをテープに録音（名前は 6 文字まで）</td></tr><tr><td>CLOAD / CLOAD "A"</td><td>読み込む。先に「巻き戻し」を押してください</td></tr></table><p class="hint">信号は実機と同じ 1200 ボーですが、中身の並びは違うので、実機のテープとは入れ替えられません。</p>`,tapeNote:'信号は実機と同じ 1200 ボー（1200Hz / 2400Hz）です。',
sources:[['basic/msx.asm','画面・キー・音・BIOS の入口'],['basic/screen.asm','画面エディター'],['basic/monitor.asm','モニター'],['basic/msxb.asm','BASIC の文・曲・カセットの信号'],['basic/tape.asm','CSAVE と CLOAD'],['basic/gfx.asm','点と線'],['basic/glue.asm','BASIC の入出力'],['basic/math1.asm','計算パッケージ'],['basic/core.asm','BASIC 本体（GW-BASIC から変換）']],romBase:0,romMax:0x8000,memStart:0xf3df,asmOrg:0xc000,create:h=>new Msx(h)};
})();
