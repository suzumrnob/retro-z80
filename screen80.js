// 80 桁 25 行・8 色・160x100 点の画面（PC-8001 と同じ見え方）。CP/M の端末と PC-8001 で使う
// 1 文字ごとに ch=文字の番号、at=属性: 0～2 色  3 反転  4 下線  7 点（ch の 8 ビットが 2x4 の点: 左の列が下位 4 ビット、上から）
class Screen80{
constructor(){this.w=640;this.h=200;this.ch=new Uint8Array(2000).fill(32);this.at=new Uint8Array(2000).fill(7);this.rows=25;this.lh=8;this.pal=[[0,0,0],[40,80,255],[255,48,48],[255,64,255],[32,232,64],[32,232,255],[255,240,48],[240,240,240]].map(c=>rgb(...c));this.off=rgb(4,6,10);this.font=FONT80}
// cur=カーソルの場所 (-1 なら出さない)。w40 なら 40 桁
draw(px,cur=-1,w40=false){const F=this.font,s=w40?2:1;const L=this.lh;for(let r=0;r<this.rows;r++)for(let c=0;c<80;c+=s){const i=r*80+c,ch=this.ch[i],a=this.at[i],on=this.pal[a&7],g=a&0x80,o0=r*L*640+c*8;let rv=(a&8?255:0)^(cur===i?255:0);
for(let y=0;y<L;y++){let b;if(g){const k=y*4/L|0;b=(ch>>k&1?0xf0:0)|(ch>>k+4&1?0x0f:0)}else b=y<8?F[ch*8+y]:0;if(a&16&&y===L-1||a&32&&!y)b=255;b^=rv;const o=o0+y*640;for(let x=0;x<8*s;x++)px[o+x]=b>>7-(x>>s-1)&1?on:this.off}}}
dot(x,y,col){const i=(y>>2)*80+(x>>1),b=1<<(y&3)+(x&1)*4;if(!(this.at[i]&0x80)){if(col>7)return;this.ch[i]=0;this.at[i]=0x80}if(col>7){this.ch[i]&=~b;if(!this.ch[i]){this.ch[i]=32;this.at[i]=7}}else{this.ch[i]|=b;this.at[i]=0x80|col}}
dotAt(x,y){const i=(y>>2)*80+(x>>1);return this.at[i]&0x80&&this.ch[i]>>(y&3)+(x&1)*4&1?this.at[i]&7:0}
text(){const o=[];for(let r=0;r<25;r++)o.push(Array.from(this.ch.subarray(r*80,r*80+80),(c,i)=>this.at[r*80+i]&0x80?'#':c<32||c>126?' ':String.fromCharCode(c)).join('').trimEnd());return o.join('\n')}}
// 256 文字の形。ASCII は font8x8。ほかの文字は使う機種が足す
const FONT80=(()=>{const f=new Uint8Array(2048);f.set(FONT8.subarray(0,96*8),256);f.fill(0,127*8,128*8);return f})();
// 端末: ADM-3A / TeleVideo と ANSI (VT100) の両方の書き方が分かる
class Terminal extends Screen80{
constructor(){super();this.reset()}
reset(){this.x=this.y=0;this.fg=7;this.fl=0;this.st=0;this.p='';this.sv=[0,0];this.top=0;this.bot=24;this.cur=true;this.ans=0;this.fillAll()}
get attr(){return this.fg|this.fl}
fill(a,b){this.ch.fill(32,a,b);this.at.fill(this.fg,a,b)}fillAll(){this.fill(0,2000)}
clear(){this.fillAll();this.x=this.y=0}
up(t=this.top){const a=t*80,e=this.bot*80;this.ch.copyWithin(a,a+80,e+80);this.at.copyWithin(a,a+80,e+80);this.fill(e,e+80)}
down(t=this.top){const a=t*80,e=this.bot*80;this.ch.copyWithin(a+80,a,e);this.at.copyWithin(a+80,a,e);this.fill(a,a+80)}
lf(){if(this.y===this.bot)this.up();else if(this.y<24)this.y++}
put(c){const o=this.y*80;if(this.st){this.esc(c);return}
if(c>=32&&c!==127){if(this.x>79){this.x=0;this.lf()}const i=this.y*80+this.x++;this.ch[i]=c;this.at[i]=this.attr;return}
switch(c){case 7:this.bell=true;break;case 8:if(this.x>79)this.x=79;if(this.x)this.x--;break;case 9:this.x=Math.min(79,(this.x|7)+1);break;case 10:this.lf();break;case 11:if(this.y)this.y--;break;case 12:if(this.x<79)this.x++;break;case 13:this.x=0;break;case 26:this.clear();break;case 27:this.st=1;this.p=[];break;case 30:this.x=this.y=0}}
esc(c){const o=this.y*80,s=String.fromCharCode(c),P=this.p;if(this.st===1){this.st=0;const need={'=':2,P:3,Q:2,G:1,'.':1,'(':0,')':0}[s];
if(s==='['){this.st=3;this.p='';return}if(need){this.k=s;this.n=need;this.st=2;return}
switch(s){case'T':case't':this.fill(o+Math.min(79,this.x),o+80);break;case'Y':case'y':this.fill(o+Math.min(79,this.x),2000);break;case'*':case'+':case':':case';':this.clear();break;case'E':this.down(this.y);break;case'R':this.up(this.y);break;
case'7':this.sv=[this.x,this.y];break;case'8':[this.x,this.y]=this.sv;break;case'D':this.lf();break;case'M':if(this.y===this.top)this.down();else if(this.y)this.y--;break;case'c':this.reset();break;case'(':case')':break}return}
if(this.st===2){P.push(c);if(P.length<this.n)return;this.st=0;const[a,b,d]=P;
if(this.k==='='){this.y=Math.min(24,Math.max(0,a-32));this.x=Math.min(79,Math.max(0,b-32))}else if(this.k==='G')this.fl=(a&4?8:0)|(a&8?16:0);
else if(this.k==='P'){if(b-32<160&&d-32<100&&b>31&&d>31)this.dot(b-32,d-32,a-32)}else if(this.k==='Q')this.ans=a>31&&a<192&&b>31&&b<132?this.dotAt(a-32,b-32):0;return}
if(c<0x40){this.p+=s;if(this.p.length>30)this.st=0;return}
this.st=0;const q=this.p[0]==='?',v=this.p.replace(/^\?/,'').split(';').map(x=>parseInt(x)||0),n=Math.max(1,v[0]);
switch(s){case'H':case'f':this.y=Math.min(24,Math.max(1,v[0])-1);this.x=Math.min(79,Math.max(1,v[1]||1)-1);break;case'A':this.y=Math.max(0,this.y-n);break;case'B':this.y=Math.min(24,this.y+n);break;case'C':this.x=Math.min(79,this.x+n);break;case'D':this.x=Math.max(0,Math.min(79,this.x)-n);break;
case'J':if(v[0]===2){this.fillAll()}else if(v[0]===1)this.fill(0,o+this.x+1);else this.fill(o+Math.min(79,this.x),2000);break;
case'K':if(v[0]===2)this.fill(o,o+80);else if(v[0]===1)this.fill(o,o+Math.min(79,this.x)+1);else this.fill(o+Math.min(79,this.x),o+80);break;
case'L':for(let i=0;i<Math.min(n,25);i++)this.down(this.y);break;case'M':for(let i=0;i<Math.min(n,25);i++)this.up(this.y);break;
case'r':this.top=Math.min(24,Math.max(1,v[0])-1);this.bot=Math.min(24,(v[1]||25)-1);if(this.bot<=this.top){this.top=0;this.bot=24}this.x=this.y=0;break;
case's':this.sv=[this.x,this.y];break;case'u':[this.x,this.y]=this.sv;break;case'h':if(q&&v[0]===25)this.cur=true;break;case'l':if(q&&v[0]===25)this.cur=false;break;
case'm':for(const k of v){if(!k){this.fl=0;this.fg=7}else if(k===7)this.fl|=8;else if(k===27)this.fl&=~8;else if(k===4)this.fl|=16;else if(k===24)this.fl&=~16;else if(k>=30&&k<38)this.fg=[0,2,4,6,1,3,5,7][k-30];else if(k===39)this.fg=7}}}}
