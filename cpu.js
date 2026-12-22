// Zilog Z80 CPU。機種に依存しない共通部品
// bus.rd(番地) bus.wr(番地,値) bus.in(ポート) bus.out(ポート,値)。未定義命令とフラグの 3・5 ビット、WZ も実装
(function(G){
const SZ=new Uint8Array(256),SZP=new Uint8Array(256);
for(let i=0;i<256;i++){let p=i;p^=p>>4;p^=p>>2;p^=p>>1;SZ[i]=(i&0xa8)|(i?0:0x40);SZP[i]=SZ[i]|(p&1?0:4)}
class CPUZ80{
constructor(bus){this.bus=bus;this.a=this.b=this.c=this.d=this.e=this.h=this.l=0xff;this.f=0xff;this.a_=this.f_=this.b_=this.c_=this.d_=this.e_=this.h_=this.l_=0;this.ix=this.iy=0xffff;this.sp=0xffff;this.pc=0;this.i=this.r=0;this.iff1=this.iff2=0;this.im=0;this.wz=0;this.q=0;this.pq=0;this.halted=false;this.cycles=0;this.irq=false;this.nmiReq=false;this.ei=false}
get af(){return this.a<<8|this.f}set af(v){this.a=v>>8;this.f=v&255}
get bc(){return this.b<<8|this.c}set bc(v){this.b=v>>8;this.c=v&255}
get de(){return this.d<<8|this.e}set de(v){this.d=v>>8;this.e=v&255}
get hl(){return this.h<<8|this.l}set hl(v){this.h=v>>8;this.l=v&255}
rd(a){return this.bus.rd(a)}wr(a,v){this.bus.wr(a,v)}
rd16(a){return this.bus.rd(a)|this.bus.rd((a+1)&0xffff)<<8}
wr16(a,v){this.bus.wr(a,v&255);this.bus.wr((a+1)&0xffff,v>>8)}
n(){const v=this.bus.rd(this.pc);this.pc=(this.pc+1)&0xffff;return v}
nn(){const l=this.n();return l|this.n()<<8}
push(v){this.sp=(this.sp-1)&0xffff;this.bus.wr(this.sp,v>>8);this.sp=(this.sp-1)&0xffff;this.bus.wr(this.sp,v&255)}
pop(){const v=this.rd16(this.sp);this.sp=(this.sp+2)&0xffff;return v}
incR(){this.r=(this.r&0x80)|((this.r+1)&0x7f)}
setf(v){this.f=v;this.q=v}
reset(){this.pc=0;this.i=this.r=0;this.iff1=this.iff2=0;this.im=0;this.sp=0xffff;this.af=0xffff;this.halted=false;this.nmiReq=false;this.cycles+=3}
nmi(){this.nmiReq=true}
step(){
if(this.nmiReq){this.nmiReq=false;this.halted=false;this.iff1=0;this.incR();this.push(this.pc);this.pc=this.wz=0x66;this.cycles+=11;return}
if(this.irq&&this.iff1&&!this.ei){this.halted=false;this.iff1=this.iff2=0;this.incR();this.push(this.pc);if(this.im===2){this.pc=this.rd16(this.i<<8|0xff);this.cycles+=19}else{this.pc=0x38;this.cycles+=13}this.wz=this.pc;return}
this.ei=false;if(this.halted){this.incR();this.cycles+=4;return}
this.pq=this.q;this.q=0;this.incR();MAIN[this.n()](this)}
// ---- 演算 ----
add8(v,cy){const r=this.a+v+cy;this.setf(SZ[r&255]|(r>>8&1)|((this.a^v^r)&0x10)|((~(this.a^v)&(this.a^r)&0x80)>>5));this.a=r&255}
sub8(v,cy){const r=this.a-v-cy;this.setf(SZ[r&255]|(r>>8&1)|2|((this.a^v^r)&0x10)|(((this.a^v)&(this.a^r)&0x80)>>5));this.a=r&255}
cp8(v){const r=this.a-v;this.setf((SZ[r&255]&0xd7)|(v&0x28)|(r>>8&1)|2|((this.a^v^r)&0x10)|(((this.a^v)&(this.a^r)&0x80)>>5))}
inc8(v){const r=(v+1)&255;this.setf((this.f&1)|SZ[r]|((v^r)&0x10)|(r===0x80?4:0));return r}
dec8(v){const r=(v-1)&255;this.setf((this.f&1)|2|SZ[r]|((v^r)&0x10)|(r===0x7f?4:0));return r}
add16(x,y){const r=x+y;this.wz=(x+1)&0xffff;this.setf((this.f&0xc4)|(r>>16&1)|((x^y^r)>>8&0x10)|(r>>8&0x28));return r&0xffff}
adc16(y){const x=this.hl,r=x+y+(this.f&1);this.wz=(x+1)&0xffff;this.setf((r>>8&0xa8)|((r&0xffff)?0:0x40)|(r>>16&1)|((x^y^r)>>8&0x10)|((~(x^y)&(x^r)&0x8000)>>13));this.hl=r&0xffff}
sbc16(y){const x=this.hl,r=x-y-(this.f&1);this.wz=(x+1)&0xffff;this.setf((r>>8&0xa8)|((r&0xffff)?0:0x40)|(r>>16&1)|2|((x^y^r)>>8&0x10)|(((x^y)&(x^r)&0x8000)>>13));this.hl=r&0xffff}
rot(y,v){let r,c;switch(y){case 0:c=v>>7;r=(v<<1|c)&255;break;case 1:c=v&1;r=v>>1|c<<7;break;case 2:c=v>>7;r=(v<<1|this.f&1)&255;break;case 3:c=v&1;r=v>>1|(this.f&1)<<7;break;case 4:c=v>>7;r=v<<1&255;break;case 5:c=v&1;r=v>>1|v&0x80;break;case 6:c=v>>7;r=(v<<1|1)&255;break;default:c=v&1;r=v>>1}this.setf(SZP[r]|c);return r}
bit(y,v,xy){const t=v&(1<<y);this.setf((this.f&1)|0x10|(xy&0x28)|(t?t&0x80:0x44))}
jr(d){this.pc=this.wz=(this.pc+(d<128?d:d-256))&0xffff}}
// ---- 命令表 ----
const RN=['b','c','d','e','h','l','','a'];
const COND=[c=>!(c.f&0x40),c=>c.f&0x40,c=>!(c.f&1),c=>c.f&1,c=>!(c.f&4),c=>c.f&4,c=>!(c.f&0x80),c=>c.f&0x80];
const ALU=[(c,v)=>c.add8(v,0),(c,v)=>c.add8(v,c.f&1),(c,v)=>c.sub8(v,0),(c,v)=>c.sub8(v,c.f&1),(c,v)=>{c.a&=v;c.setf(SZP[c.a]|0x10)},(c,v)=>{c.a^=v;c.setf(SZP[c.a])},(c,v)=>{c.a|=v;c.setf(SZP[c.a])},(c,v)=>c.cp8(v)];
function table(xy){// xy: null か 'ix' 'iy'
const hl=xy||'hl';const get=i=>xy&&(i===4||i===5)?(i===4?c=>c[xy]>>8:c=>c[xy]&255):(n=>c=>c[n])(RN[i]);
const set=i=>xy&&(i===4||i===5)?(i===4?(c,v)=>{c[xy]=c[xy]&255|v<<8}:(c,v)=>{c[xy]=c[xy]&0xff00|v}):(n=>(c,v)=>{c[n]=v})(RN[i]);
const ea=xy?c=>{const d=c.n();return c.wz=(c[xy]+(d<128?d:d-256))&0xffff}:c=>c.hl,X=xy?8:0;
const RP=['bc','de',hl,'sp'],RP2=['bc','de',hl,'af'];const t=[];
for(let op=0;op<256;op++){const x=op>>6,y=op>>3&7,z=op&7,p=y>>1,q=y&1;let f;
if(x===1){if(op===0x76)f=c=>{c.halted=true;c.cycles+=4};else if(z===6){const s=(n=>(c,v)=>{c[n]=v})(RN[y]);f=c=>{s(c,c.rd(ea(c)));c.cycles+=7+X}}else if(y===6){const n=RN[z];f=c=>{c.wr(ea(c),c[n]);c.cycles+=7+X}}else{const g=get(z),s=set(y);f=c=>{s(c,g(c));c.cycles+=4}}}
else if(x===2){const o=ALU[y];if(z===6)f=c=>{o(c,c.rd(ea(c)));c.cycles+=7+X};else{const g=get(z);f=c=>{o(c,g(c));c.cycles+=4}}}
else if(x===0)switch(z){
case 0:if(y===0)f=c=>{c.cycles+=4};else if(y===1)f=c=>{let v=c.a;c.a=c.a_;c.a_=v;v=c.f;c.f=c.f_;c.f_=v;c.cycles+=4};
else if(y===2)f=c=>{const d=c.n();c.b=(c.b-1)&255;if(c.b){c.jr(d);c.cycles+=13}else c.cycles+=8};else if(y===3)f=c=>{c.jr(c.n());c.cycles+=12};
else{const k=COND[y-4];f=c=>{const d=c.n();if(k(c)){c.jr(d);c.cycles+=12}else c.cycles+=7}}break;
case 1:{const r=RP[p];if(q)f=c=>{c[hl]=c.add16(c[hl],c[r]);c.cycles+=11};else f=c=>{c[r]=c.nn();c.cycles+=10};break}
case 2:f=[c=>{c.wr(c.bc,c.a);c.wz=c.a<<8|((c.c+1)&255);c.cycles+=7},c=>{c.a=c.rd(c.bc);c.wz=(c.bc+1)&0xffff;c.cycles+=7},c=>{c.wr(c.de,c.a);c.wz=c.a<<8|((c.e+1)&255);c.cycles+=7},c=>{c.a=c.rd(c.de);c.wz=(c.de+1)&0xffff;c.cycles+=7},
c=>{const a=c.nn();c.wr16(a,c[hl]);c.wz=(a+1)&0xffff;c.cycles+=16},c=>{const a=c.nn();c[hl]=c.rd16(a);c.wz=(a+1)&0xffff;c.cycles+=16},c=>{const a=c.nn();c.wr(a,c.a);c.wz=c.a<<8|((a+1)&255);c.cycles+=13},c=>{const a=c.nn();c.a=c.rd(a);c.wz=(a+1)&0xffff;c.cycles+=13}][y];break;
case 3:{const r=RP[p];f=q?c=>{c[r]=(c[r]-1)&0xffff;c.cycles+=6}:c=>{c[r]=(c[r]+1)&0xffff;c.cycles+=6};break}
case 4:case 5:{const o=z===4?'inc8':'dec8';if(y===6)f=c=>{const a=ea(c);c.wr(a,c[o](c.rd(a)));c.cycles+=11+X};else{const g=get(y),s=set(y);f=c=>{s(c,c[o](g(c)));c.cycles+=4}}break}
case 6:if(y===6)f=c=>{const a=ea(c);c.wr(a,c.n());c.cycles+=xy?15:10};else{const s=set(y);f=c=>{s(c,c.n());c.cycles+=7}}break;
case 7:f=[c=>{const v=c.a>>7;c.a=(c.a<<1|v)&255;c.setf((c.f&0xc4)|(c.a&0x28)|v)},c=>{const v=c.a&1;c.a=c.a>>1|v<<7;c.setf((c.f&0xc4)|(c.a&0x28)|v)},c=>{const v=c.a>>7;c.a=(c.a<<1|c.f&1)&255;c.setf((c.f&0xc4)|(c.a&0x28)|v)},c=>{const v=c.a&1;c.a=c.a>>1|(c.f&1)<<7;c.setf((c.f&0xc4)|(c.a&0x28)|v)},
c=>{let k=0,cy=c.f&1;if(c.f&0x10||(c.a&15)>9)k=6;if(cy||c.a>0x99){k|=0x60;cy=1}const r=c.f&2?c.a-k:c.a+k;const v=r&255;c.setf(SZP[v]|cy|(c.f&2)|((c.a^v)&0x10));c.a=v},
c=>{c.a^=255;c.setf((c.f&0xc5)|0x12|(c.a&0x28))},c=>{c.setf((c.f&0xc4)|1|(((c.pq^c.f)|c.a)&0x28))},c=>{c.setf((c.f&0xc4)|((c.f&1)?0x10:1)|(((c.pq^c.f)|c.a)&0x28))}].map(g=>c=>{g(c);c.cycles+=4})[y]}
else switch(z){
case 0:{const k=COND[y];f=c=>{if(k(c)){c.pc=c.wz=c.pop();c.cycles+=11}else c.cycles+=5};break}
case 1:if(!q){const r=RP2[p];f=c=>{c[r]=c.pop();c.cycles+=10}}else f=[c=>{c.pc=c.wz=c.pop();c.cycles+=10},c=>{for(const r of'bcdehl'){const v=c[r];c[r]=c[r+'_'];c[r+'_']=v}c.cycles+=4},c=>{c.pc=c[hl];c.cycles+=4},c=>{c.sp=c[hl];c.cycles+=6}][p];break;
case 2:{const k=COND[y];f=c=>{const a=c.wz=c.nn();if(k(c))c.pc=a;c.cycles+=10};break}
case 3:f=[c=>{c.pc=c.wz=c.nn();c.cycles+=10},xy?c=>{const a=ea(c),op=c.n();CBX(c,a,op)}:c=>{c.incR();CB[c.n()](c)},c=>{const n=c.n();c.wz=c.a<<8|((n+1)&255);c.bus.out(n,c.a);c.cycles+=11},c=>{const n=c.n();const p=c.a<<8|n;c.a=c.bus.in(n,p)&255;c.wz=(p+1)&0xffff;c.cycles+=11},
c=>{const v=c.rd16(c.sp);c.wr16(c.sp,c[hl]);c[hl]=c.wz=v;c.cycles+=19},c=>{let v=c.d;c.d=c.h;c.h=v;v=c.e;c.e=c.l;c.l=v;c.cycles+=4},c=>{c.iff1=c.iff2=0;c.cycles+=4},c=>{c.iff1=c.iff2=1;c.ei=true;c.cycles+=4}][y];break;
case 4:{const k=COND[y];f=c=>{const a=c.wz=c.nn();if(k(c)){c.push(c.pc);c.pc=a;c.cycles+=17}else c.cycles+=10};break}
case 5:if(!q){const r=RP2[p];f=c=>{c.push(c[r]);c.cycles+=11}}else if(p===0)f=c=>{const a=c.wz=c.nn();c.push(c.pc);c.pc=a;c.cycles+=17};else if(p===2)f=c=>{c.incR();ED[c.n()](c)};else{const k=p===1?'ix':'iy';f=c=>{c.incR();c.pq=0;c.cycles+=4;IDX[k][c.n()](c)}}break;
case 6:{const o=ALU[y];f=c=>{o(c,c.n());c.cycles+=7};break}
case 7:f=c=>{c.push(c.pc);c.pc=c.wz=y*8;c.cycles+=11}}
t.push(f)}return t}
const CB=[];for(let op=0;op<256;op++){const x=op>>6,y=op>>3&7,z=op&7,n=RN[z];const g=x===0?(c,v)=>c.rot(y,v):x===2?(c,v)=>v&~(1<<y):(c,v)=>v|1<<y;
if(x===1)CB.push(z===6?c=>{c.bit(y,c.rd(c.hl),c.wz>>8);c.cycles+=12}:c=>{c.bit(y,c[n],c[n]);c.cycles+=8});else CB.push(z===6?c=>{const a=c.hl;c.wr(a,g(c,c.rd(a)));c.cycles+=15}:c=>{c[n]=g(c,c[n]);c.cycles+=8})}
function CBX(c,a,op){const x=op>>6,y=op>>3&7,z=op&7;let v=c.rd(a);if(x===1){c.bit(y,v,a>>8);c.cycles+=16;return}v=x===0?c.rot(y,v):x===2?v&~(1<<y):v|1<<y;c.wr(a,v);if(z!==6)c[RN[z]]=v;c.cycles+=19}
const ED=Array(256).fill(c=>{c.cycles+=8});const RP=['bc','de','hl','sp'];
for(let y=0;y<8;y++){const p=y>>1,q=y&1,r=RN[y],rp=RP[p];
ED[0x40|y<<3]=c=>{const v=c.bus.in(c.c,c.bc)&255;c.wz=(c.bc+1)&0xffff;if(y!==6)c[r]=v;c.setf((c.f&1)|SZP[v]);c.cycles+=12};
ED[0x41|y<<3]=c=>{c.bus.out(c.c,y===6?0:c[r]);c.wz=(c.bc+1)&0xffff;c.cycles+=12};
ED[0x42|y<<3]=q?c=>{c.adc16(c[rp]);c.cycles+=15}:c=>{c.sbc16(c[rp]);c.cycles+=15};
ED[0x43|y<<3]=q?c=>{const a=c.nn();c[rp]=c.rd16(a);c.wz=(a+1)&0xffff;c.cycles+=20}:c=>{const a=c.nn();c.wr16(a,c[rp]);c.wz=(a+1)&0xffff;c.cycles+=20};
ED[0x44|y<<3]=c=>{const v=c.a;c.a=0;c.sub8(v,0);c.cycles+=8};
ED[0x45|y<<3]=c=>{c.pc=c.wz=c.pop();c.iff1=c.iff2;c.cycles+=14};
ED[0x46|y<<3]=c=>{c.im=[0,0,1,2][y&3];c.cycles+=8}}
ED[0x47]=c=>{c.i=c.a;c.cycles+=9};ED[0x4f]=c=>{c.r=c.a;c.cycles+=9};
ED[0x57]=c=>{c.a=c.i;c.setf((c.f&1)|SZ[c.a]|(c.iff2?4:0));c.cycles+=9};ED[0x5f]=c=>{c.a=c.r;c.setf((c.f&1)|SZ[c.a]|(c.iff2?4:0));c.cycles+=9};
ED[0x67]=c=>{const v=c.rd(c.hl);c.wr(c.hl,(c.a&15)<<4|v>>4);c.a=c.a&0xf0|v&15;c.wz=(c.hl+1)&0xffff;c.setf((c.f&1)|SZP[c.a]);c.cycles+=18};
ED[0x6f]=c=>{const v=c.rd(c.hl);c.wr(c.hl,(v&15)<<4|c.a&15);c.a=c.a&0xf0|v>>4;c.wz=(c.hl+1)&0xffff;c.setf((c.f&1)|SZP[c.a]);c.cycles+=18};
const rep=c=>{c.pc=(c.pc-2)&0xffff;c.cycles+=5};
const xypc=c=>{c.setf((c.f&0xd7)|(c.pc>>8&0x28))};
const iorep=(c)=>{// INIR/OTIR などが続くときのフラグ
let f=(c.f&0xd7)|(c.pc>>8&0x28);if(f&1){if(f&2){f=f&~0x10|((c.b&15)===0?0x10:0);f^=(SZP[(c.b-1)&7]^4)&4}else{f=f&~0x10|((c.b&15)===15?0x10:0);f^=(SZP[(c.b+1)&7]^4)&4}}else f^=(SZP[c.b&7]^4)&4;c.setf(f)};
for(const[op,d,r]of[[0xa0,1,0],[0xa8,-1,0],[0xb0,1,1],[0xb8,-1,1]]){
ED[op]=c=>{const v=c.rd(c.hl);c.wr(c.de,v);c.hl=(c.hl+d)&0xffff;c.de=(c.de+d)&0xffff;c.bc=(c.bc-1)&0xffff;const n=(v+c.a)&255;c.setf((c.f&0xc1)|(n&8)|((n&2)<<4)|(c.bc?4:0));c.cycles+=16;if(r&&c.bc){rep(c);c.wz=(c.pc+1)&0xffff;xypc(c)}};
ED[op+1]=c=>{const v=c.rd(c.hl),t=(c.a-v)&255,h=(c.a^v^t)&0x10;c.hl=(c.hl+d)&0xffff;c.bc=(c.bc-1)&0xffff;c.wz=(c.wz+d)&0xffff;const n=(t-(h>>4))&255;c.setf((c.f&1)|2|(SZ[t]&0xd7)|h|(n&8)|((n&2)<<4)|(c.bc?4:0));c.cycles+=16;if(r&&c.bc&&t){rep(c);c.wz=(c.pc+1)&0xffff;xypc(c)}};
ED[op+2]=c=>{const v=c.bus.in(c.c,c.bc)&255;c.wz=(c.bc+d)&0xffff;c.b=(c.b-1)&255;c.wr(c.hl,v);c.hl=(c.hl+d)&0xffff;const k=v+((c.c+d)&255);c.setf(SZ[c.b]|(v>>6&2)|(k>255?0x11:0)|(SZP[(k&7)^c.b]&4));c.cycles+=16;if(r&&c.b){rep(c);c.wz=(c.pc+1)&0xffff;iorep(c)}};
ED[op+3]=c=>{const v=c.rd(c.hl);c.b=(c.b-1)&255;c.bus.out(c.c,v);c.wz=(c.bc+d)&0xffff;c.hl=(c.hl+d)&0xffff;const k=v+c.l;c.setf(SZ[c.b]|(v>>6&2)|(k>255?0x11:0)|(SZP[(k&7)^c.b]&4));c.cycles+=16;if(r&&c.b){rep(c);c.wz=(c.pc+1)&0xffff;iorep(c)}}}
const MAIN=table(null),IDX={ix:table('ix'),iy:table('iy')};
G.CPUZ80=CPUZ80;
})(typeof window!=='undefined'?window:globalThis);
