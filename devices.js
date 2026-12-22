// 機種に依存しない周辺装置：カセットと仮想ディスク
(function(G){
// ===== カセット =====
// テープの中身は「信号が反転するまでの長さ（CPU サイクル）」の並び
class Cassette{
constructor(clock){this.clock=clock;this.data=new Uint16Array(0);this.pos=0;this.rec=null;this.lastOut=-1;this.playing=false;this.level=0;this.segT=0;this.lastRd=-1e12;this.onchange=()=>{};this.rev=0}
get length(){return this.data.length}
// 出力の反転（録音）
toggle(t){const d=t-this.lastOut;
if(this.rec&&d<this.clock*.3)this.rec.push(Math.min(65535,d));else{this.flush();this.rec=[]}
this.lastOut=t;this.playing=false}
// 一定時間 反転がなければ録音を終えてテープに足す
tick(t){if(this.rec&&t-this.lastOut>this.clock*.3)this.flush();if(this.playing&&t-this.lastRd>this.clock*.5)this.playing=false}
flush(){const r=this.rec;this.rec=null;if(!r||r.length<200)return;
const gap=this.data.length?[65535,65535,65535,65535,65535]:[];// 記録の間の無音
const n=new Uint16Array(this.data.length+gap.length+r.length);n.set(this.data);n.set(gap,this.data.length);n.set(r,this.data.length+gap.length);
this.data=n;this.pos=n.length;this.rev++;this.onchange()}
// 入力を見る（再生）。見始めると自動で再生し、見なくなると止まる
input(t){if(this.rec)this.flush();
if(!this.playing||t-this.lastRd>this.clock*.5){if(this.pos>=this.data.length)this.pos=0;this.playing=this.data.length>0;this.segT=t}
this.lastRd=t;
while(this.playing&&t-this.segT>=this.data[this.pos]){this.segT+=this.data[this.pos];this.level^=1;if(++this.pos>=this.data.length){this.playing=false;this.ended=true;this.segT=Infinity}}
if(!this.playing&&this.data.length){this.playing=true;this.segT=Infinity;this.endT=t}
// 終わりまで来ても読み続けているなら、2 秒後に先頭から
if(this.segT===Infinity&&this.playing&&t-this.endT>this.clock*2){this.pos=0;this.segT=t}
return this.level}
set(d){this.data=d;this.pos=0;this.playing=false;this.rec=null;this.rev++;this.onchange()}
rewind(){this.pos=0;this.playing=false}
seconds(n){let s=0;for(let i=0;i<n;i++)s+=this.data[i];return s/this.clock}
// 録音と再生の状態
state(t){return this.rec&&t-this.lastOut<this.clock*.3&&this.rec.length>50?'録音中':t-this.lastRd<this.clock*.5?(this.data.length?(this.pos<this.data.length?'再生中':'テープの終わり'):'テープが空です'):'停止'}
toWav(rate=44100){let tot=0;for(const d of this.data)tot+=d;const n=Math.ceil((tot/this.clock+.2)*rate),b=new Uint8Array(44+n),v=new DataView(b.buffer);
const w=(o,s)=>{for(let i=0;i<s.length;i++)b[o+i]=s.charCodeAt(i)};w(0,'RIFF');v.setUint32(4,36+n,true);w(8,'WAVEfmt ');v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,rate,true);v.setUint32(28,rate,true);v.setUint16(32,1,true);v.setUint16(34,8,true);w(36,'data');v.setUint32(40,n,true);
let i=0,t=0,l=0;for(const d of this.data){t+=d;const e=Math.min(n,Math.round(t/this.clock*rate));b.fill(l?208:48,44+i,44+e);i=e;l^=1}b.fill(128,44+i);return b}
// 音の波形（-1～1）から。小さな揺れは無視する
static fromSamples(s,rate,clock){let pk=0;for(const x of s)pk=Math.max(pk,Math.abs(x));if(pk<.02)return new Uint16Array(0);const th=pk*.15,out=[];let l=0,last=-1;
for(let i=1;i<s.length;i++){const x=s[i];const nl=x>th?1:x<-th?-1:0;if(nl&&nl!==l){const f=i-1+Math.min(1,Math.max(0,(nl*th-s[i-1])/((x-s[i-1])||1)));if(last>=0){let d=Math.round((f-last)*clock/rate);while(d>65535){out.push(65535,65535);d-=131070}if(d>0)out.push(d)}last=f;l=nl}}
return Uint16Array.from(out)}}
// ===== 仮想ディスク =====
// 1 セクタ 256 バイト。0:見出し  次に FAT（2 バイト/セクタ）  次に一覧（32 バイト/ファイル）  残りがデータ
const SEC=256,DE=32;
class Volume{
constructor(img){this.img=img;this.dv=new DataView(img.buffer,img.byteOffset,img.length);this.n=img.length/SEC}
static size(sectors){return new Uint8Array(sectors*SEC)}
get ok(){return String.fromCharCode(...this.img.subarray(0,6))==='RZ80F1'&&this.dv.getUint16(8,true)===(this.n&0xffff)}
format(dirSec){const n=this.n,fs=Math.ceil(n*2/SEC);this.img.fill(0);[...'RZ80F1'].forEach((c,i)=>this.img[i]=c.charCodeAt(0));
[n&0xffff,1,fs,1+fs,dirSec,1+fs+dirSec].forEach((v,i)=>this.dv.setUint16(8+i*2,v,true));for(let i=0;i<1+fs+dirSec;i++)this.fat(i,0xffff)}
h(i){return this.dv.getUint16(8+i*2,true)}
fat(i,v){const o=this.h(1)*SEC+i*2;if(v===undefined)return this.dv.getUint16(o,true);this.dv.setUint16(o,v,true)}
free(){let c=0;for(let i=this.h(5);i<this.n;i++)if(!this.fat(i))c++;return c*SEC}
*slots(){const b=this.h(3)*SEC,n=this.h(4)*SEC/DE;for(let i=0;i<n;i++)yield b+i*DE}
ent(o){const d=this.dv;return{o,type:String.fromCharCode(this.img[o]),name:String.fromCharCode(...this.img.subarray(o+1,o+17)).trimEnd(),addr:d.getUint16(o+17,true),len:d.getUint16(o+19,true)|this.img[o+21]<<16,first:d.getUint16(o+22,true),time:d.getUint32(o+24,true)*1000}}
list(){const r=[];for(const o of this.slots())if(this.img[o])r.push(this.ent(o));return r.sort((a,b)=>a.name<b.name?-1:1)}
find(name){for(const o of this.slots())if(this.img[o]){const e=this.ent(o);if(e.name===name)return e}return null}
read(name){const e=this.find(name);if(!e)return null;const b=new Uint8Array(e.len);let s=e.first;for(let p=0;p<e.len&&s&&s<this.n;p+=SEC){b.set(this.img.subarray(s*SEC,s*SEC+Math.min(SEC,e.len-p)),p);s=this.fat(s)}return{...e,data:b}}
del(name){const e=this.find(name);if(!e)return false;let s=e.first;while(s&&s<this.n&&s!==0xffff){const x=this.fat(s);this.fat(s,0);s=x}this.img[e.o]=0;return true}
// 0=成功、それ以外は ERR の番号。書けないと分かったら元のファイルは消さない
write(name,type,addr,data){const old=this.find(name),need=Math.ceil(data.length/SEC);let avail=this.free()/SEC;if(old)avail+=Math.ceil(old.len/SEC);if(need>avail)return 2;
let o=old?old.o:-1;if(!old){for(const x of this.slots())if(!this.img[x]){o=x;break}if(o<0)return 7}
if(old)this.del(name);let prev=0,first=0,s=this.h(5);for(let p=0;p<data.length;p+=SEC){while(this.fat(s))s++;this.fat(s,0xffff);if(prev)this.fat(prev,s);else first=s;this.img.fill(0,s*SEC,s*SEC+SEC);this.img.set(data.subarray(p,p+SEC),s*SEC);prev=s}
this.img.fill(0,o,o+DE);this.img[o]=type.charCodeAt(0);for(let i=0;i<16;i++)this.img[o+1+i]=(name.charCodeAt(i)||32);
this.dv.setUint16(o+17,addr,true);this.dv.setUint16(o+19,data.length&0xffff,true);this.img[o+21]=data.length>>16;this.dv.setUint16(o+22,first,true);this.dv.setUint32(o+24,Date.now()/1000,true);return 0}}
const DRIVES={'D1':{sec:560,dir:8,label:'D1:  仮想 FDD（140KB）'},'D2':{sec:560,dir:8,label:'D2:  仮想 FDD（140KB）'},'H1':{sec:16384,dir:64,label:'H1:  仮想 HDD（4MB）'}};
const ERR=['OK','FILE NOT FOUND','DISK FULL','BAD FILE NAME','NO SUCH DRIVE','WRONG FILE TYPE','FILE TOO BIG','DIRECTORY FULL'];
const ERRJ=['成功','ファイルがありません','ディスクがいっぱいです','ファイル名が正しくありません（英数字と . _ - で 16 文字まで）','そのドライブはありません','ファイルの種類が違います','ファイルが大きすぎます','ファイルの数が上限です'];
// 出力のエラー番号（BASIC の DKTAB と同じ順）: 1 なし 2 いっぱい 3 名前 4 ドライブ 5 種類 6 大きすぎ 7 数の上限
// 通り道つきのディスク装置。ポート: +0 命令/結果  +1 名前(書)・数(読)  +2 データ  +3 通り道(書)・終わり(読, 80H)  +6 向き(1 読 2 書)
class DiskController{
constructor(){this.vol={};for(const d in DRIVES){const v=new Volume(Volume.size(DRIVES[d].sec));v.format(DRIVES[d].dir);this.vol[d]=v}
this.onchange=()=>{};this.clip={get:()=>'',set(){}};this.reset()}
reset(){this.ch=[];this.x=0;this.st=0;this.par='';this.q=[]}
parse(s){s=s.trim().toUpperCase();const m=/^(?:([A-Z]\d*):)?(.*)$/.exec(s),d=m[1]||'D1';if(!this.vol[d])return{e:4};return{d,name:m[2],e:m[2]&&!/^[A-Z0-9][A-Z0-9._-]{0,15}$/.test(m[2])?3:0}}
in(r){const c=this.ch[this.x],rd=c&&c.r&&c.i<c.d.length;switch(r){case 0:return this.st;case 1:return this.q.shift()||0;case 2:return rd?c.d[c.i++]:0;case 3:return rd?0:0x80;case 6:return c?(c.r?1:2):0}return 0xff}
out(r,v){if(r===0)this.cmd(v);else if(r===1)this.par+=String.fromCharCode(v);else if(r===3)this.x=v&7;else if(r===2){const c=this.ch[this.x];if(c&&!c.r){if(c.d.length<0x100000)c.d.push(v);else this.st=6}}}
text(s){return Uint8Array.from(s,c=>c==='\n'?13:c.charCodeAt(0)&255)}
// 今のページの編集欄とやりとりする特別な名前「*」
cmd(c){this.st=0;const x=this.x;if(c===0){this.par='';return}if(c===8){this.st=this.ch[x]?0:5;return}
if(c===13){const k=this.ch[x];if(k&&k.i)k.i--;return}
if(c===11||c===12){const k=this.ch[x],n=k?(c===11?k.i||0:k.d.length):0;this.q=[n&255,n>>8&255];return}
if(c===3){const k=this.ch[x];this.ch[x]=null;if(!k||k.r)return;let t='T',a=0,b=Uint8Array.from(k.d);if(x===0){t=String.fromCharCode(b[0]);a=b[1]|b[2]<<8;b=b.subarray(3)}
if(k.star){this.clip.set(String.fromCharCode(...b).replace(/\r/g,'\n'));return}this.st=this.vol[k.p.d].write(k.p.name,t,a,b);this.onchange(k.p.d);return}
if(c===10){const[a,b]=this.par.split('\t'),p=this.parse(a),q=this.parse(b||'');this.st=p.e||q.e||(!p.name||!q.name?3:0);if(this.st)return;const v=this.vol[p.d],f=v.read(p.name);if(!f){this.st=1;return}if(v.find(q.name)){this.st=9;return}this.st=v.write(q.name,f.type,f.addr,f.data);if(!this.st)v.del(p.name);this.onchange(p.d);return}
if(this.par.trim()==='*'&&(c===4||c===5)){this.ch[x]=c===4?{star:1,d:[]}:{r:1,i:0,d:(()=>{const t=this.text(this.clip.get().replace(/\r/g,'')),h=new Uint8Array(t.length+5);h.set([84,0,0,t.length&255,t.length>>8]);h.set(t,5);return h})()};return}
const p=this.parse(this.par);this.st=p.e;if(p.e)return;const v=this.vol[p.d];
if(c===6){const l=v.list();this.ch[x]={r:1,i:0,d:this.text('DRIVE '+p.d+':\n'+l.map(e=>`${e.type} ${e.name.padEnd(16)} ${String(e.len).padStart(6)}\n`).join('')+`${l.length} FILES ${v.free()} BYTES FREE\n`)};return}
if(!p.name){this.st=3;return}
if(c===1||c===5){const f=v.read(p.name);if(!f){this.st=1;return}if(c===5&&f.len>65535){this.st=6;return}if(c===5){const h=new Uint8Array(f.len+5);h.set([f.type.charCodeAt(0),f.addr&255,f.addr>>8,f.len&255,f.len>>8]);h.set(f.data,5);this.ch[x]={r:1,i:0,d:h}}else this.ch[x]={r:1,i:0,d:f.data}}
else if(c===2||c===4||c===7){const f=c===7&&v.read(p.name);this.ch[x]={p,d:f?[...f.data]:[]}}
else if(c===9){if(v.del(p.name))this.onchange(p.d);else this.st=1}}}
// ===== モニター装置 =====
// 機種の ROM は 1 行を打たせてここへ送り、返ってきた文字を画面に出すだけ。逆アセンブルや 1 命令実行はここで行う
// ポート: +0 書:文字(13 で実行) 読:返事の文字(0 で終わり)  +1 読:次にすること(0 続ける 1 実行する 2 BASIC へ)  書:RST 30H で止まったとき
class MonDevice{
constructor(m,hx){this.m=m;this.H=AsmZ80.hex;this.l='';this.o='';this.act=0;this.bp=new Map();this.last=0;this.dump=0;this.u=null;this.stepped=false}
in(r){if(r===1)return this.act;if(!this.o)return 0;const c=this.o.charCodeAt(0);this.o=this.o.slice(1);return c}
out(r,v){if(r===1){this.stop(v);return}if(v!==13){this.l+=String.fromCharCode(v);return}const l=this.l;this.l='';this.act=0;try{this.o=this.run(l.trim().toUpperCase())}catch(e){if(typeof e!=='string')throw e;this.o=e+'\r'}}
get regs(){return this.u||(this.u={af:0,bc:0,de:0,hl:0,ix:0,iy:0,sp:this.sp0,pc:this.last})}
line(){const u=this.regs,H=this.H,d=AsmZ80.dis(a=>this.m.rdm(a),u.pc);return`AF=${H(u.af,4)} BC=${H(u.bc,4)} DE=${H(u.de,4)} HL=${H(u.hl,4)}\rIX=${H(u.ix,4)} IY=${H(u.iy,4)} SP=${H(u.sp,4)} ${this.fl(u.af)}\r${H(u.pc,4)}  ${d.t}\r`}
fl(f){return[...'SZ5H3PNC'].map((c,i)=>i===2||i===4?'':f>>7-i&1?c:'-').join('')}
load(c){const u=this.regs;for(const k of['af','bc','de','hl','ix','iy','sp','pc'])c[k]=u[k]}
save(c){const u=this.regs;for(const k of['af','bc','de','hl','ix','iy','sp','pc'])u[k]=c[k]}
// ブレークポイントは RST 30H (F7) を埋め込む
arm(on){for(const[a,o]of this.bp)if(on){this.bp.set(a,this.m.rdm(a));this.m.wrm(a,0xf7)}else if(o!==null)this.m.wrm(a,o)}
stop(){// ROM は「OUT」の直前に戻り番地だけを積んだ状態で呼ぶ
this.act=0;const c=this.m.cpu,sp=c.sp,pc=(this.m.rdm(sp)|this.m.rdm(sp+1)<<8)-1&0xffff;this.regs;this.save(c);this.u.sp=(sp+2)&0xffff;this.u.pc=pc;if(this.armed)this.arm(false);this.armed=false;if(!this.bp.has(pc))this.u.pc=(pc+1)&0xffff;this.o='\r* BREAK\r'+this.line()}
go(){const c=this.m.cpu;this.arm(false);this.stepUser();this.arm(true);this.armed=true;this.act=1}
stepUser(){const c=this.m.cpu,s={};for(const k of['af','bc','de','hl','ix','iy','sp','pc'])s[k]=c[k];const h=c.halted,i1=c.iff1;this.load(c);c.iff1=0;const irq=c.irq;c.irq=false;let n=0;do c.step();while(++n<3&&c.ei);this.save(c);c.irq=irq;for(const k in s)c[k]=s[k];c.halted=h;c.iff1=i1}
run(l){const H=this.H,m=this.m;let x;const hx=s=>{const v=parseInt(s,16);if(isNaN(v)||v>0xffff)throw'?';return v};if(!l)return'';
if(x=/^([0-9A-F]{1,4})\s*:\s*(.*)$/.exec(l)||(/^:/.test(l)&&[0,H(this.wp||0,4),l.slice(1)])){let a=hx(x[1]);for(const b of x[2].trim().split(/\s+/).filter(Boolean)){if(!/^[0-9A-F]{1,2}$/.test(b))throw'?';m.wrm(a,parseInt(b,16));a=a+1&0xffff}this.wp=a;return''}
const c=l[0],a=l.slice(1).trim().split(/[\s,]+/).filter(Boolean);
switch(c){case'D':{let s=a[0]?hx(a[0]):this.dump,e=a[1]?hx(a[1]):s+0x3f,o='';const w=m.monWidth||8;for(;s<=e;){let h='',t='';const n=Math.min(w,e-s+1);for(let i=0;i<n;i++){const v=m.rdm(s+i&0xffff);h+=H(v,2)+' ';t+=v>=32&&v<127?String.fromCharCode(v):'.'}o+=H(s&0xffff,4)+' '+h.padEnd(w*3)+t+'\r';s+=n;if(o.length>8000)break}this.dump=s&0xffff;return o}
case'L':{let s=a[0]?hx(a[0]):this.last,o='';for(let i=0;i<12;i++){const d=AsmZ80.dis(k=>m.rdm(k&0xffff),s),b=Array.from({length:d.n},(_,k)=>H(m.rdm(s+k&0xffff),2)).join('');o+=`${H(s,4)} ${b.padEnd(9)}${d.t}\r`;s=s+d.n&0xffff}this.last=s;return o}
case'R':if(a.length){if(!/^(AF|BC|DE|HL|IX|IY|SP|PC)$/.test(a[0])||!a[1])throw'?';this.regs[a[0].toLowerCase()]=hx(a[1])}return this.line();
case'S':if(a[0])this.regs.pc=hx(a[0]);this.stepUser();return this.line();
case'G':this.regs;if(a[0]){this.u.pc=hx(a[0]);this.u.sp=(this.sp0-2)&0xffff;m.wrm(this.u.sp,this.monRet&255);m.wrm(this.u.sp+1,this.monRet>>8)}this.go();return'';
case'K':if(a[0]){if(this.bp.size>=8)throw'?';this.bp.set(hx(a[0]),null)}return[...this.bp.keys()].map(v=>H(v,4)).join(' ')+'\r';
case'U':a[0]?this.bp.delete(hx(a[0])):this.bp.clear();return[...this.bp.keys()].map(v=>H(v,4)).join(' ')+'\r';
case'M':{if(a.length<3)throw'?';const s=hx(a[0]),e=hx(a[1]),d=hx(a[2]),b=[];for(let i=s;i<=e;i++)b.push(m.rdm(i));b.forEach((v,i)=>m.wrm(d+i&0xffff,v));return''}
case'F':{if(a.length<3)throw'?';for(let i=hx(a[0]);i<=hx(a[1]);i++)m.wrm(i,hx(a[2])&255);return''}
case'C':{const k=m.disk,p=k.parse(a[0]||'');if(p.e)throw'?';k.par=a[0]||'';const x0=k.x;k.x=0;k.cmd(6);const t=String.fromCharCode(...k.ch[0].d);k.ch[0]=null;k.x=x0;return t}
case'W':{if(a.length<3)throw'?';const p=m.disk.parse(a[0]),s=hx(a[1]),e=hx(a[2]);const b=new Uint8Array(e-s+1);for(let i=s;i<=e;i++)b[i-s]=m.rdm(i);const r=p.e||(p.name?m.disk.vol[p.d].write(p.name,'P',s,b):3);m.disk.onchange(p.d);return r?ERR[r]+'\r':''}
case'Y':case'X':{const p=m.disk.parse(a[0]||''),f=!p.e&&p.name&&m.disk.vol[p.d].read(p.name);if(!f)return ERR[p.e||1]+'\r';const s=a[1]?hx(a[1]):f.addr;f.data.forEach((v,i)=>m.wrm(s+i&0xffff,v));if(c==='X'){this.regs;this.u.pc=s;this.u.sp=(this.sp0-2)&0xffff;m.wrm(this.u.sp,this.monRet&255);m.wrm(this.u.sp+1,this.monRet>>8);this.go();return''}return`${H(s,4)}-${H(s+f.len-1&0xffff,4)}\r`}
case'Q':this.act=2;return'';
case'?':return'D 4000 40FF  DUMP\r4000:3E 41    WRITE\rL 4000       LIST (DISASM)\rG 4000 / G   GO / CONTINUE\rS 4000 / S   STEP\rK 4000 / K   BREAKPOINT\rU 4000 / U   REMOVE\rR / R HL 12  REGISTERS\rM FROM TO DEST  F FROM TO BYTE\rC D1:  FILES  W NAME FROM TO\rY NAME LOAD   X NAME RUN   Q BASIC\r'}throw'?'}}
G.MonDevice=MonDevice;
G.Cassette=Cassette;G.Volume=Volume;G.DiskController=DiskController;G.DRIVES=DRIVES;G.DISKERR=ERRJ;
})(typeof window!=='undefined'?window:globalThis);
