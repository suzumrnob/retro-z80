// CP/M 2.2 のディスク：装置（ポート E0H～E7H）、ファイルの出し入れ、内蔵 PL/M-80 コンパイラーの呼び出し
// intellec-8080 の CP/M と同じ形なので、A: B: D: E: のイメージはそのまま入れ替えられる
// 画面の文字 → CP/M の文字のファイル（改行は CR LF、終わりは 1AH）
const cpmText=t=>{t=t.replace(/\r?\n/g,'\r\n').replace(/[^\x00-\x7e]+/g,'?')+'\x1a';return Uint8Array.from(t,c=>c.charCodeAt(0))};
const cpmUntext=b=>{const i=b.indexOf(26);return String.fromCharCode(...(i<0?b:b.subarray(0,i))).replace(/\r\n?/g,'\n')};
const CPM_DRV=[
{name:'A',img:'A',off:0,tracks:64,bls:2048,dsm:511,drm:255,dirBlk:4,sys:0,label:'A:  1MB'},
{name:'B',img:'B',off:0,tracks:64,bls:2048,dsm:511,drm:255,dirBlk:4,sys:0,label:'B:  1MB'},
{name:'C',img:'H',off:0,tracks:512,bls:4096,dsm:2039,drm:1023,dirBlk:8,sys:2,label:'C:  8MB（起動用。標準のファイル入り）'},
{name:'D',img:'H',off:512,tracks:512,bls:4096,dsm:2047,drm:1023,dirBlk:8,sys:0,label:'D:  8MB'},
{name:'E',img:'H',off:1024,tracks:256,bls:4096,dsm:1023,drm:1023,dirBlk:8,sys:0,label:'E:  4MB'}];
for(const d of CPM_DRV){d.exm=d.bls/1024/2-1;d.rpb=d.bls/128}// どのドライブもブロック番号は 2 バイト
class CpmDisk{
constructor(m){this.m=m;this.trk=new Map();this.onchange=()=>{};this.r={drv:0,trk:0,sec:0,dma:0x80,st:0};this.std=null;this.par='';this.ch=[];this.x=0;this.clip={};
this.vol={};CPM_DRV.forEach((D,d)=>{const t=this;this.vol[D.name]={list:()=>t.list(d).filter(f=>!f.user).map(f=>{const b=t.head(d,f.name);return{type:t.type(f.name,b),name:f.name,addr:/\.COM$/.test(f.name)?0x100:0,len:f.recs*128}}),
read(n){const b=t.read(d,0,n);return b&&{type:t.type(n,b),name:n,addr:0x100,len:b.length,data:b}},write:(n,ty,a,b)=>t.write(d,0,n,b),del:n=>t.del(d,0,n),free:()=>t.freeKB(d)*1024,total:(D.dsm+1-D.dirBlk)*D.bls,
format:()=>t.format(d),get img(){return t.exportImg(d)},setImg:b=>t.importImg(d,b)}})}
reset(){this.tp=null;this.r={drv:0,trk:0,sec:0,dma:0x80,st:0}}
type(n,b){if(/\.(COM|CRL|CCC|REL|OVL|OVR|SYS)$/.test(n))return'P';if(b[0]===0xff&&/\.BAS$/.test(n))return'B';for(let i=0;i<128&&i<b.length;i++){const c=b[i];if(c===26)break;if(c>126||c<32&&c!==9&&c!==10&&c!==13&&c!==12)return'D'}return'T'}
// ----- トラックとレコード。書いていないトラックは E5H で埋まっているものとして扱う -----
track(D,t,mk){const k=D.img+':'+(D.off+t);let a=this.trk.get(k);if(!a&&mk){a=new Uint8Array(16384).fill(0xe5);this.trk.set(k,a)}return a}
rec(d,t,s){const a=this.track(CPM_DRV[d],t);return a?a.slice(s*128,s*128+128):new Uint8Array(128).fill(0xe5)}
put(d,t,s,b){const D=CPM_DRV[d];this.track(D,t,true).set(b.subarray(0,128),s*128);this.onchange('t:'+D.img+':'+(D.off+t),D.name)}
in(p){const r=this.r;return p===0?r.drv:p===3?r.sec:p===7?r.st:255}
out(p,v){const r=this.r,m=this.m;switch(p){case 0:r.drv=v;break;case 1:r.trk=r.trk&0xff00|v;break;case 2:r.trk=r.trk&255|v<<8;break;case 3:r.sec=v;break;case 4:if(v===1)this.plm80();else this.turbo(v);break;case 5:r.dma=r.dma&0xff00|v;break;case 6:r.dma=r.dma&255|v<<8;break;
case 7:{const D=CPM_DRV[r.drv];r.st=1;if(!D||r.trk>=D.tracks||r.sec>127)break;if(v===1){this.rec(r.drv,r.trk,r.sec).forEach((x,i)=>m.wr(r.dma+i&0xffff,x));r.st=0}else if(v===2){const b=new Uint8Array(128);for(let i=0;i<128;i++)b[i]=m.rdm(r.dma+i&0xffff);this.put(r.drv,r.trk,r.sec,b);r.st=0}}}}
// ----- ファイル -----
at(D,b,i){const r=b*D.rpb+i;return[D.sys+(r>>7),r&127]}
dir(d){const D=CPM_DRV[d],o=[];for(let r=0;r<(D.drm+1)/4;r++){const b=this.rec(d,...this.at(D,0,r));for(let k=0;k<128;k+=32)o.push(b.slice(k,k+32))}return o}
setDir(d,i,e){const a=this.at(CPM_DRV[d],0,i>>2),b=this.rec(d,...a);b.set(e,(i&3)*32);this.put(d,...a,b)}
ptrs(e){const p=[];for(let i=16;i<32;i+=2){const v=e[i]|e[i+1]<<8;if(v)p.push(v)}return p}
ename(e){const s=String.fromCharCode(...e.slice(1,12).map(c=>c&127)),x=s.slice(8).trim();return s.slice(0,8).trim()+(x?'.'+x:'')}
ext(D,e){const n=(e[14]&63)*32+(e[12]&31);return{base:(n&~D.exm)*128,recs:(n&D.exm)*128+e[15]}}
list(d){const D=CPM_DRV[d],m=new Map();for(const e of this.dir(d)){if(e[0]>15)continue;const n=this.ename(e),k=e[0]+':'+n,x=this.ext(D,e),f=m.get(k)||{user:e[0],name:n,recs:0};f.recs=Math.max(f.recs,x.base+x.recs);m.set(k,f)}return[...m.values()].sort((a,b)=>a.name<b.name?-1:1)}
norm(s){const m=/^([A-Z0-9$#&@!%()\-_{}~^]{1,8})(?:\.([A-Z0-9$#&@!%()\-_{}~^]{0,3}))?$/.exec(s.toUpperCase());return m?m[1].padEnd(8)+(m[2]||'').padEnd(3):null}
ents(d,u,n){const w=this.norm(n);return w?this.dir(d).map((e,i)=>[i,e]).filter(([,e])=>e[0]===u&&String.fromCharCode(...e.slice(1,12).map(c=>c&127))===w):[]}
head(d,n){const D=CPM_DRV[d],e=this.ents(d,0,n).find(([,e])=>this.ext(D,e).base===0),p=e&&this.ptrs(e[1]);return p&&p.length?this.rec(d,...this.at(D,p[0],0)):new Uint8Array(0)}
read(d,u,n){const D=CPM_DRV[d],es=this.ents(d,u,n);if(!es.length)return null;let len=0;for(const[,e]of es){const x=this.ext(D,e);len=Math.max(len,x.base+x.recs)}const o=new Uint8Array(len*128);
for(const[,e]of es){const x=this.ext(D,e),p=this.ptrs(e);for(let i=0;i<x.recs;i++){const b=p[i/D.rpb|0];if(b)o.set(this.rec(d,...this.at(D,b,i%D.rpb)),(x.base+i)*128)}}return o}
del(d,u,n){const es=this.ents(d,u,n);for(const[i,e]of es){const x=e.slice();x[0]=0xe5;this.setDir(d,i,x)}return es.length>0}
used(d){const D=CPM_DRV[d],u=new Uint8Array(D.dsm+1);u.fill(1,0,D.dirBlk);for(const e of this.dir(d))if(e[0]<16)for(const b of this.ptrs(e))if(b<=D.dsm)u[b]=1;return u}
freeKB(d){return this.used(d).reduce((n,x)=>n+(x?0:1),0)*CPM_DRV[d].bls/1024}
// 0=成功、それ以外は DISKERR の番号。入らないと分かったら元のファイルは消さない
write(d,u,n,data){const D=CPM_DRV[d],w=this.norm(n);if(!w)return 3;const old=this.ents(d,u,n),us=this.used(d);for(const[,e]of old)for(const b of this.ptrs(e))us[b]=0;for(let i=0;i<D.dirBlk;i++)us[i]=1;
// 動いているプログラムが使っているかもしれないブロックは避ける
const live=this.live(d);if(live)for(let b=0;b<=D.dsm;b++)if(live[b]&&!old.some(([,e])=>this.ptrs(e).includes(b)))us[b]=1;
const free=[];for(let b=0;b<=D.dsm;b++)if(!us[b])free.push(b);const eb=8*D.bls,ne=Math.max(1,Math.ceil(data.length/eb));if(free.length<Math.ceil(data.length/D.bls))return 2;
const slots=this.dir(d).map((e,i)=>e[0]===0xe5?i:-1).filter(i=>i>=0).concat(old.map(x=>x[0])).sort((a,b)=>a-b);if(slots.length<ne)return 7;this.del(d,u,n);
let fb=0;for(let k=0;k<ne;k++){const c=data.subarray(k*eb,(k+1)*eb),rs=Math.ceil(c.length/128),e=new Uint8Array(32);e[0]=u;for(let i=0;i<11;i++)e[1+i]=w.charCodeAt(i);const x=k*(D.exm+1)+(rs?rs-1>>7:0);e[12]=x&31;e[14]=x>>5;e[15]=rs?(rs-1&127)+1:0;
for(let i=0;i*D.bls<c.length;i++){const b=free[fb++];e[16+i*2]=b&255;e[17+i*2]=b>>8;for(let r=0;r<D.rpb;r++){const q=new Uint8Array(128).fill(26),o=i*D.bls+r*128;if(o>=c.length)break;q.set(c.subarray(o,o+128));this.put(d,...this.at(D,b,r),q)}}
this.setDir(d,slots[k],e)}this.sync(d);return 0}
// ----- 動いている BDOS の表を合わせる（空きの表と、一覧の最後の番号） -----
live(d){const m=this.m,S=ROMS.cpm.sym;if(!m.cpmUp())return null;const u=new Uint8Array(CPM_DRV[d].dsm+1);for(let b=0;b<u.length;b++)u[b]=m.rdm(S.ALV[d]+(b>>3))>>7-(b&7)&1;return u}
sync(d){const m=this.m,S=ROMS.cpm.sym;if(!m.cpmUp())return;this.used(d).forEach((x,b)=>{if(x){const a=S.ALV[d]+(b>>3);m.wrm(a,m.rdm(a)|128>>(b&7))}});const e=this.dir(d);let n=e.length;while(n&&e[n-1][0]===0xe5)n--;const p=S.DPBASE+d*16+2,o=m.rdm(p)|m.rdm(p+1)<<8;if(n>o){m.wrm(p,n&255);m.wrm(p+1,n>>8)}}
format(d){const D=CPM_DRV[d];for(let t=D.sys;t<D.tracks;t++){const k=D.img+':'+(D.off+t);if(this.trk.delete(k))this.onchange('t:'+k,D.name)}}
exportImg(d){const D=CPM_DRV[d],o=new Uint8Array(D.tracks*16384).fill(0xe5);for(let t=0;t<D.tracks;t++){const a=this.track(D,t);if(a)o.set(a,t*16384)}return o}
importImg(d,b){const D=CPM_DRV[d];if(b.length!==D.tracks*16384)return false;for(let t=0;t<D.tracks;t++){const k=D.img+':'+(D.off+t),s=b.subarray(t*16384,(t+1)*16384);if(s.every(x=>x===0xe5)){if(!this.trk.delete(k))continue}else this.trk.set(k,s.slice());this.onchange('t:'+k,D.name)}if(D.sys)this.writeSys();return true}
// ----- 保存と標準のファイル -----
blob(k){return this.trk.get(k.slice(2))}// undefined なら保存から消す
restore(k,v){if(v instanceof Uint8Array&&v.length===16384)this.trk.set(k.slice(2),v)}
async load(){if(this.std)return;const s=atob(ROMS.cpm.files),u=Uint8Array.from(s,c=>c.charCodeAt(0)),raw=new Uint8Array(await new Response(new Blob([u]).stream().pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer()),dv=new DataView(raw.buffer);this.std=new Map();
for(let p=0;p<raw.length;){const n=raw[p++],k=String.fromCharCode(...raw.subarray(p,p+n));p+=n;const l=dv.getUint32(p,true);p+=4;this.std.set(k,raw.slice(p,p+l));p+=l}}
writeSys(){const b=this.std.get('*SYSTEM');for(let i=0;i<b.length;i+=128)this.put(2,0,i/128,b.subarray(i,i+128))}
update(){this.writeSys();for(const[k,b]of this.std)if(k[0]!=='*')this.write(2,0,k,b)}
seed(){this.update();for(const x of[...BASIC_CPM,...SAMPLES_CPM,...PLM_CPM,...C_CPM,...PAS_CPM])this.write(2,0,x.file,cpmText(x.src))}
// CCP に打ち込む行を A:$$$.SUB に用意する（SUBMIT と同じ仕組み）
submit(cmds){const b=new Uint8Array(128*cmds.length);cmds.slice().reverse().forEach((c,i)=>{b[i*128]=c.length;for(let j=0;j<c.length;j++)b[i*128+1+j]=c.charCodeAt(j)});return this.write(0,0,'$$$.SUB',b)}
// ----- モニターの C W Y X 命令用 -----
parse(s){const m=/^(?:([A-Z]\d*):)?(.*)$/.exec(s.trim().toUpperCase()),d=m[1]||'C';if(!this.vol[d])return{e:4};return{d,name:m[2],e:m[2]&&!this.norm(m[2])?3:0}}
cmd(){const p=this.parse(this.par),l=this.vol[p.d].list();let o='DRIVE '+p.d+':\r';l.forEach((e,i)=>o+=e.name.padEnd(12)+String(e.len>>10||1).padStart(4)+'K'+(i%4===3?'\r':'   '));this.ch[0]={d:[...o+(l.length%4?'\r':'')+`${l.length} FILES  ${this.vol[p.d].free()>>10}K FREE\r`].map(c=>c.charCodeAt(0))}}
// ----- PLM80.COM が OUT 0E4H で呼ぶ、エミュレータ内蔵の PL/M-80 コンパイラー -----
plm80(){const m=this.m,mem=m.mem,say=s=>{const b=(s.replace(/\$/g,'S').replace(/\r?\n/g,'\r\n')+'\r\n$').slice(-0x800);for(let i=0;i<b.length;i++)mem[0x400+i]=b.charCodeAt(i)&127},f=(a,b)=>String.fromCharCode(...mem.subarray(a,b)).trimEnd();
const u=mem[4]>>4,d=mem[0x5c]?mem[0x5c]-1:mem[4]&15,n=f(0x5d,0x65),x=f(0x65,0x68)||'PLM';if(!n)return say('USAGE: PLM80 [D:]FILE[.PLM]');if(!CPM_DRV[d])return say('NO SUCH DRIVE');const dn=CPM_DRV[d].name+':',b=this.read(d,u,n+'.'+x);if(!b)return say('NO FILE '+dn+n+'.'+x);
const i=b.indexOf(26),r=compilePlm(String.fromCharCode(...(i<0?b:b.subarray(0,i)).map(c=>c&127)));if(r.errors.length)return say(r.errors.slice(0,20).map(e=>'LINE '+e.line+': '+e.msg).join('\n')+'\n'+r.errors.length+' ERROR(S), NO .COM FILE WRITTEN');
if(r.bin.length+0x100>=(mem[6]|mem[7]<<8)-16)return say('PROGRAM TOO LARGE');const e=this.write(d,u,n+'.COM',r.bin);if(e)return say('CAN NOT WRITE '+n+'.COM');say('PL/M-80 COMPILER (BUILT IN TO THE EMULATOR)\nNO ERRORS\n'+dn+n+'.COM  '+r.bin.length+' BYTES')}
// ----- TURBO.COM が OUT 0E4H で呼ぶ、内蔵の Pascal コンパイラー: 2 コンパイル 3 実行 4 実行の終わり。引数の表は DMA の番地にある -----
// 表: 0 文の番地 2 長さ 4 出力 6 名前(15) 21 引数(81) 102 誤りの番号 103 行 105 場所 107 命令 109 データ 111 空き 113 説明(81) 194 ファイル(15)
tpFile(n){const m=this.m.mem,p=this.parse(n),i=/^[A-E]:/i.test(n)?CPM_DRV.findIndex(d=>d.name===p.d):m[4]&15;return p.e||!p.name?null:{d:i,n:p.name}}
tpRead(n){const f=this.tpFile(n),b=f&&(this.read(f.d,this.m.mem[4]>>4,f.n)||this.read(f.d,0,f.n));return b?cpmLatin(b):null}
turbo(v){const M=this.m,m=M.mem,T=this.tp||(this.tp={});if(v===4){this.tpEnd();return}const a=this.r.dma,w=(o,x)=>{m[a+o]=x&255;m[a+o+1]=x>>8&255},g=o=>m[a+o]|m[a+o+1]<<8,gs=o=>String.fromCharCode(...m.subarray(a+o+1,a+o+1+m[a+o])),ps=(o,s,n)=>{s=s.slice(0,n);m[a+o]=s.length;for(let i=0;i<s.length;i++)m[a+o+1+i]=s.charCodeAt(i)&127},err=e=>{m[a+102]=e?e.n:0;w(103,e?e.line:0);w(105,e?e.pos:0);ps(113,e?e.msg:'',80);ps(194,e&&e.file||'',14)};
if(v===2){const n=gs(6),len=g(2),mode=m[a+4],src=len===0xffff?this.tpRead(n):Array.from(m.subarray(g(0),g(0)+len),c=>String.fromCharCode(c)).join('');T.bin=null;if(src===null)return err({n:90,line:0,pos:0,msg:'File not found: '+n});const r=TP.compile(src,{file:n,include:f=>this.tpRead(f),top:(m[6]|m[7]<<8)&0xff00,mode:mode?'com':'run',keepvars:mode===2});if(r.errs.length)return err(r.errs[0]);
if(mode){const f=this.tpFile(n);if(!f||this.write(f.d,m[4]>>4,f.n.replace(/\..*$/,'')+(mode===2?'.CHN':'.COM'),r.bin))return err({n:200,line:0,pos:0,msg:'Can not write the program file'})}else T.bin=r.bin;T.r=r;T.name=n;err(null);w(103,src.split(/\r\n?|\n/).length);w(107,r.code);w(109,r.data);w(111,r.free);return}
if(v===3&&T.bin){const c=M.cpu;T.a=a;T.err=err;T.mem=m.slice(0,0xe000);T.cpu=Object.fromEntries(Object.entries(c).filter(([k,x])=>k!=='cycles'&&(typeof x==='number'||typeof x==='boolean')));T.wb=[m[0xee04],m[0xee05]];const p=gs(21).trim(),s=p?' '+p:'';m.fill(0,0x5c,0x100);m.fill(32,0x5d,0x68);m[0x80]=s.length;for(let i=0;i<s.length;i++)m[0x81+i]=s.charCodeAt(i)&127;m.set([0x3e,4,0xd3,0xe4],0x48);m[0xee04]=0x48;m[0xee05]=0;m.set(T.bin,0x100);T.on=true;this.r.dma=0x80;c.sp=0x100;c.pc=0x100}}
// 動かしたプログラムが終わった: TURBO をメモリに戻して、続きから
tpEnd(){const T=this.tp,M=this.m,m=M.mem;if(!T||!T.on)return;T.on=false;const c=M.cpu,stop=c.pc<0x100,S=T.r.sym,e=stop?0:m[S.ERA],pc=m[S.ERP]|m[S.ERP+1]<<8;const keep=m.slice(3,5);m.set(T.mem);m.set(keep,3);[m[0xee04],m[0xee05]]=T.wb;Object.assign(c,T.cpu);this.r.dma=0x80;M.t.put(27);M.t.put(91);M.t.put(109);const q=e&&e!==0xfe?T.r.where(pc):null;T.err(q?{...q,n:e,msg:'Run-time error'}:null)}}
const cpmLatin=b=>{const i=b.indexOf(26);let s='';for(const c of i<0?b:b.subarray(0,i))s+=String.fromCharCode(c);return s};
// Pascal → .COM
function compilePas(src,name,read){return TP.compile(src,{file:name,include:read})}
// PL/M-80 → 0100H から動く .COM の中身
function compilePlm(src){const r=PLM80.compile(src.replace(/\r/g,''),{org:0x100,cpm:true});if(r.errors.length)return r;const a=Asm8080.assemble(r.asm);if(a.errors.length)return{errors:a.errors.slice(0,5).map(e=>({line:e.line,msg:'INTERNAL: '+e.msg}))};
const hi=Math.max(...a.bytes.keys()),bin=new Uint8Array(hi-0x100+128&~127);for(const[k,v]of a.bytes)if(k>=0x100)bin[k-0x100]=v;return{errors:[],bin,a}}
