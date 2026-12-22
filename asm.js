// Z80 アセンブラ／逆アセンブラ（Zilog 標準表記）。命令表は 1 つで、両方がそれを使う
(function(G){
const hex=(v,n)=>(v>>>0).toString(16).toUpperCase().padStart(n,'0');
const hx=(v,n)=>{const s=hex(v,n);return(s[0]>'9'?'0':'')+s+'H'};
// ===== 命令表 ===== %n=1バイト %w=2バイト %e=相対 %d=変位
const R=['B','C','D','E','H','L','(HL)','A'],CC=['NZ','Z','NC','C','PO','PE','P','M'],ALU=['ADD A,','ADC A,','SUB ','SBC A,','AND ','XOR ','OR ','CP '],ROT=['RLC','RRC','RL','RR','SLA','SRA','SLL','SRL'];
function main(op){const x=op>>6,y=op>>3&7,z=op&7,p=y>>1,q=y&1,RP=['BC','DE','HL','SP'][p],RQ=['BC','DE','HL','AF'][p];
if(x===1)return op===0x76?'HALT':`LD ${R[y]},${R[z]}`;if(x===2)return ALU[y]+R[z];
if(x===0)switch(z){case 0:return y<4?['NOP',"EX AF,AF'",'DJNZ %e','JR %e'][y]:`JR ${CC[y-4]},%e`;case 1:return q?`ADD HL,${RP}`:`LD ${RP},%w`;
case 2:return['LD (BC),A','LD A,(BC)','LD (DE),A','LD A,(DE)','LD (%w),HL','LD HL,(%w)','LD (%w),A','LD A,(%w)'][y];case 3:return(q?'DEC ':'INC ')+RP;case 4:return'INC '+R[y];case 5:return'DEC '+R[y];case 6:return`LD ${R[y]},%n`;
default:return['RLCA','RRCA','RLA','RRA','DAA','CPL','SCF','CCF'][y]}
switch(z){case 0:return'RET '+CC[y];case 1:return q?['RET','EXX','JP (HL)','LD SP,HL'][p]:'POP '+RQ;case 2:return`JP ${CC[y]},%w`;case 3:return['JP %w',null,'OUT (%n),A','IN A,(%n)','EX (SP),HL','EX DE,HL','DI','EI'][y];
case 4:return`CALL ${CC[y]},%w`;case 5:return q?(p?null:'CALL %w'):'PUSH '+RQ;case 6:return ALU[y]+'%n';default:return'RST '+hx(y*8,2)}}
const cb=op=>{const x=op>>6,y=op>>3&7,r=R[op&7];return x?`${['','BIT','RES','SET'][x]} ${y},${r}`:`${ROT[y]} ${r}`};
function ed(op){const x=op>>6,y=op>>3&7,z=op&7,p=y>>1,q=y&1,RP=['BC','DE','HL','SP'][p];
if(x===2)return y>3&&z<4?['LD','CP','IN','OT'][z].replace('OT',y>5?'OT':'OUT')+['I','D','IR','DR'][y-4]:null;if(x!==1)return null;
switch(z){case 0:return y===6?'IN F,(C)':`IN ${R[y]},(C)`;case 1:return y===6?'OUT (C),0':`OUT (C),${R[y]}`;case 2:return(q?'ADC':'SBC')+' HL,'+RP;case 3:return q?`LD ${RP},(%w)`:`LD (%w),${RP}`;case 4:return y?null:'NEG';case 5:return y===0?'RETN':y===1?'RETI':null;
case 6:return y===0?'IM 0':y===2?'IM 1':y===3?'IM 2':null;default:return['LD I,A','LD R,A','LD A,I','LD A,R','RRD','RLD',null,null][y]}}
function xy(op,X){const t=main(op);if(!t||t==='EX DE,HL')return null;if(t==='JP (HL)')return`JP (${X})`;
if(t.includes('(HL)'))return t.replace('(HL)',`(${X}+%d)`);if(/\bHL\b/.test(t))return t.replace(/\bHL\b/,X);
const u=t.replace(/([ ,])([HL])(?=,|$)/g,(m,a,b)=>a+X+b);return u===t?null:u}
const xycb=(op,X)=>{const t=cb(op&0xf8|6).replace('(HL)',`(${X}+%d)`);return(op&7)===6||op>>6===1?t:t+','+R[op&7]};
const T={};const build=(n,f)=>T[n]=Array.from({length:256},(_,i)=>f(i));
build('',main);build('cb',cb);build('ed',ed);build('dd',o=>xy(o,'IX'));build('fd',o=>xy(o,'IY'));build('ddcb',o=>xycb(o,'IX'));build('fdcb',o=>xycb(o,'IY'));
// ===== 逆アセンブル ===== rd(番地)→値, 戻り値 {n:バイト数, t:文字列, call:呼び出し命令か}
function dis(rd,a){let p=a;const g=()=>{const v=rd(p&0xffff);p++;return v};let op=g(),k='',d;
if(op===0xcb){k='cb';op=g()}else if(op===0xed){k='ed';op=g()}else if(op===0xdd||op===0xfd){k=op===0xdd?'dd':'fd';op=g();if(op===0xcb){k+='cb';d=g();op=g()}}
let t=T[k][op];if(!t)return k==='ed'?{n:2,t:`DB 0EDH,${hx(op,2)}`}:{n:1,t:'DB '+hx(rd(a),2)};
t=t.replace(/\+?%[dnwe]/g,m=>{if(m==='+%d'){const v=d===undefined?g():d;return v<128?'+'+hx(v,2):'-'+hx(256-v,2)}if(m==='%n')return hx(g(),2);if(m==='%w'){const l=g();return hx(l|g()<<8,4)}const e=g();return hx((p+(e<128?e:e-256))&0xffff,4)});
return{n:p-a,t,call:/^(CALL|RST|DJNZ|LDIR|LDDR|CPIR|CPDR|INIR|INDR|OTIR|OTDR|HALT)/.test(t)}}
// ===== 符号化の表 ===== 「LD A,(%w)」→ バイト列
const ENC=new Map(),OPS=new Set();
for(const k in T)T[k].forEach((t,op)=>{if(!t)return;const pre=k?k.match(/../g).map(x=>parseInt(x,16)):[];const o=[...pre];if(k.length===4)o.push('%d',op);else{o.push(op);for(const m of t.match(/%[dnwe]/g)||[])o.push(m)}if(!ENC.has(t)||(k.length===4&&(op&7)===6))ENC.set(t,o);OPS.add(t.split(' ')[0])});
const FIXED=new Set();for(const t of ENC.keys())for(const a of(t.split(' ').slice(1).join(' ')).split(','))if(!/%|^\d/.test(a))FIXED.add(a);
const REG=/^(A|B|C|D|E|H|L|I|R|F|AF|BC|DE|HL|SP|IX|IY|IXH|IXL|IYH|IYL|AF')$/;
const DIRS=new Set(['ORG','DB','DEFB','DM','DEFM','DW','DEFW','DS','DEFS','EQU','END','IF','ELSE','ENDIF','TITLE','PAGE']);
const WOP={MOD:1,AND:1,OR:1,XOR:1,NOT:1,SHL:1,SHR:1,HIGH:1,LOW:1,EQ:1,NE:1,LT:1,GT:1};
// ===== 式 =====
function lex(s){const t=[];let i=0;while(i<s.length){const ch=s[i];if(ch===' '||ch==='\t'){i++;continue}const r=s.slice(i);let m;
if(ch==="'"||ch==='"'){let j=i+1,v='';for(;j<s.length;j++){if(s[j]===ch){if(s[j+1]===ch){v+=ch;j++;continue}break}v+=s[j]}if(j>=s.length)throw'引用符が閉じていません';if(v.length<1||v.length>2)throw'文字は 1 つか 2 つにします: '+r;const c=[...v].map(x=>x.charCodeAt(0));if(c.some(x=>x>255))throw'全角文字は使えません';t.push({k:'n',v:c.length===1?c[0]:c[0]<<8|c[1]});i=j+1;continue}
if(m=/^0x([0-9a-f]+)/i.exec(r)||/^[$#]([0-9a-f]+)/i.exec(r))t.push({k:'n',v:parseInt(m[1],16)});
else if(m=/^%([01]+)/.exec(r))t.push({k:'n',v:parseInt(m[1],2)});
else if(m=/^[0-9][0-9A-Za-z]*/.exec(r)){const w=m[0].toUpperCase();let v;if(/^[0-9A-F]+H$/.test(w))v=parseInt(w.slice(0,-1),16);else if(/^[01]+B$/.test(w))v=parseInt(w.slice(0,-1),2);else if(/^[0-7]+[OQ]$/.test(w))v=parseInt(w.slice(0,-1),8);else if(/^[0-9]+D?$/.test(w))v=parseInt(w,10);else throw'数値が読めません（16 進は 0FFH のように書きます）: '+m[0];t.push({k:'n',v})}
else if(m=/^[A-Za-z_.?@][\w.?@$]*/.exec(r)){const w=m[0].toUpperCase();t.push(WOP[w]?{k:'o',v:w}:{k:'s',v:w})}
else if(ch==='$'){t.push({k:'pc'});i++;continue}
else if(m=/^(<<|>>|<>|<=|>=|[-+*\/&|^~()=<>])/.exec(r))t.push({k:'o',v:m[1]});else throw'不正な文字です: '+ch;i+=m[0].length}return t}
const ALT={AND:'&',OR:'|',XOR:'^',SHL:'<<',SHR:'>>',EQ:'=',NE:'<>',LT:'<',GT:'>'};
const LV=[['|','^'],['&'],['=','<>','<','>','<=','>='],['<<','>>'],['+','-'],['*','/','MOD']];
const cache=new Map();
function evalExpr(str,ctx){let t=cache.get(str);if(!t){t=lex(str).map(x=>x.k==='o'&&ALT[x.v]?{k:'o',v:ALT[x.v]}:x);cache.set(str,t)}let p=0;
const prim=()=>{const x=t[p++];if(!x)throw'式がありません';if(x.k==='n')return x.v;if(x.k==='pc')return ctx.pc;
if(x.k==='s'){const v=ctx.sym.get(x.v);if(v===undefined){if(REG.test(x.v))throw'ここにレジスタは書けません: '+str.trim();if(ctx.strict)throw'未定義のシンボルです: '+x.v;ctx.undef=true;return 0}return v}
switch(x.v){case'(':{const v=lev(0);if(!t[p]||t[p].v!==')')throw'括弧が閉じていません';p++;return v}case'-':return-prim();case'+':return prim();case'~':case'NOT':return~prim();case'HIGH':return prim()>>8&255;case'LOW':return prim()&255}throw'式が読めません: '+str.trim()};
const lev=n=>{if(n===LV.length)return prim();let v=lev(n+1);for(;;){const x=t[p];if(!x||x.k!=='o'||!LV[n].includes(x.v))return v;p++;const w=lev(n+1);switch(x.v){case'|':v|=w;break;case'^':v^=w;break;case'&':v&=w;break;case'=':v=v===w?-1:0;break;case'<>':v=v!==w?-1:0;break;case'<':v=v<w?-1:0;break;case'>':v=v>w?-1:0;break;case'<=':v=v<=w?-1:0;break;case'>=':v=v>=w?-1:0;break;case'<<':v<<=w;break;case'>>':v=(v&0xffff)>>w;break;case'+':v+=w;break;case'-':v-=w;break;case'*':v*=w;break;default:if(!w){if(ctx.undef)v=0;else throw'0 で割りました'}else v=x.v==='/'?Math.trunc(v/w):v%w}}};
const v=lev(0);if(p<t.length)throw'式の後に余分な文字があります: '+str.trim();return v}
// ===== 行の分解 =====
// 引用符の中を飛ばして調べる。AF' の ' は引用符ではない
function scan(s,fn){let q='';for(let i=0;i<s.length;i++){const c=s[i];if(q){if(c===q)q='';continue}if(c==='"'||(c==="'"&&!/\bAF$/i.test(s.slice(0,i)))){q=c;continue}if(fn(c,i)===false)return i}return s.length}
const strip=s=>s.slice(0,scan(s,c=>c===';'?false:undefined));
function split(s){const o=[];let st=0,d=0;scan(s,(c,i)=>{if(c==='(')d++;else if(c===')')d--;else if(c===','&&!d){o.push(s.slice(st,i).trim());st=i+1}});o.push(s.slice(st).trim());return o.length===1&&!o[0]?[]:o}
function parseLine(raw){let r=strip(raw).trimEnd(),label=null,m;if(!r.trim())return{};
if(m=/^\s*([A-Za-z_.?@$][\w.?@$]*)\s*:?\s*(?:=|\bEQU\b)\s*(.*)$/i.exec(r))return{label:m[1].toUpperCase(),op:'EQU',args:[m[2]]};
if(m=/^\s*([A-Za-z_.?@$][\w.?@$]*)(::?)/.exec(r)){label=m[1].toUpperCase();r=r.slice(m[0].length)}
else if(m=/^([A-Za-z_.?@$][\w.?@$]*)(?=\s|$)/.exec(r)){const w=m[1].toUpperCase();if(!OPS.has(w)&&!DIRS.has(w)){label=w;r=r.slice(m[0].length)}}
r=r.trim();if(!r)return{label};m=/^\.?([A-Za-z]+)\s*(.*)$/.exec(r);if(!m)throw'命令が読めません: '+r;const op=m[1].toUpperCase();if(!OPS.has(op)&&!DIRS.has(op))throw'知らない命令です: '+op;return{label,op,args:split(m[2]),raw:m[2]}}
const whole=s=>{let d=0;return s[0]==='('&&s.endsWith(')')&&scan(s,(c,i)=>{if(c==='(')d++;else if(c===')'&&--d===0)return i===s.length-1?undefined:false})===s.length};
// オペランド → [表の形, 式] の候補
function forms(a){const u=a.toUpperCase().replace(/\s+/g,'');const o=[];if(FIXED.has(u))o.push([u]);if(u==='(IX)'||u==='(IY)'){o.push([u.slice(0,3)+'+%d)','0']);return o}if(o.length)return o;
if(whole(a)){const m=/^\(\s*(IX|IY)\s*([-+].*)\)$/i.exec(a);if(m)return[[`(${m[1].toUpperCase()}+%d)`,m[2]]];const e=a.slice(1,-1);return[['(%w)',e],['(%n)',e]]}
return[['%n',a],['%w',a],['%e',a],['#',a]]}
function match(op,args){let a=args;if(/^(ADD|ADC|SBC)$/.test(op)&&a.length===1)a=['A',a[0]];if(/^(SUB|AND|XOR|OR|CP)$/.test(op)&&a.length===2&&/^A$/i.test(a[0]))a=[a[1]];
if(op==='JP'&&a.length===1&&/^(HL|IX|IY)$/i.test(a[0]))a=[`(${a[0]})`];if(op==='IN'&&a.length===1&&/^\(C\)$/i.test(a[0]))a=['F','(C)'];
if(!a.length){const e=ENC.get(op);return e?{e,x:[]}:null}
let list=[['',[]]];for(const s of a){const f=forms(s);const n=[];for(const[t,x]of list)for(const[k,e]of f)n.push([t+(t?',':'')+k,e===undefined?x:[...x,e]]);list=n}
for(const[t,x]of list){const e=ENC.get(op+' '+t);if(e)return{e,x}}
for(const[t,x]of list)if(t.includes('#'))return{lit:t,x};return null}
function str(a){const q=a[0];if((q==="'"||q==='"')&&a.length>=2&&a.endsWith(q)){const b=a.slice(1,-1);if(b.split(q+q).join('').includes(q))return null;return[...b.split(q+q).join(q)].map(c=>{const v=c.charCodeAt(0);if(v>255)throw'全角文字は使えません: '+c;return v})}return null}
function assemble(src,opt={}){const lines=src.split(/\r?\n/),sym=new Map(Object.entries(opt.sym||{})),pre=new Set(sym.keys()),bytes=new Map(),errors=[],list=[];let start=null;const seen=new Set();
const err=(i,e)=>{if(typeof e!=='string')throw e;if(!seen.has(i)){seen.add(i);errors.push({line:i+1,msg:e})}};
const parsed=lines.map((l,i)=>{try{return parseLine(l)}catch(e){return{bad:e}}}),en=[];
for(let pass=1;pass<=2;pass++){let pc=0;const cond=[];const strict=pass===2;if(strict){for(let n=0;n<8;n++){let ch=false;for(const q of en){const c={sym,pc:q.pc};try{const v=evalExpr(q.a,c);if(!c.undef&&sym.get(q.l)!==v){sym.set(q.l,v);ch=true}}catch(e){}}if(!ch)break}}
for(let i=0;i<parsed.length;i++){const L=parsed[i],off=cond.some(c=>!c);const at=pc;let out=null;
try{const ev=(s,must)=>{const c={sym,pc,strict:strict||must};const v=evalExpr(s,c);ev.undef=!!c.undef;return v};
if(L.op==='IF'){cond.push(off?false:!!ev(L.raw,true));continue}if(L.op==='ELSE'){if(!cond.length)throw'IF がありません';if(!cond.slice(0,-1).some(c=>!c))cond[cond.length-1]=!cond[cond.length-1];continue}if(L.op==='ENDIF'){if(!cond.length)throw'IF がありません';cond.pop();continue}
if(off)continue;if(L.bad)throw L.bad;
if(L.label&&pass===1){if(REG.test(L.label))throw'レジスタ名は名前に使えません: '+L.label;if(sym.has(L.label)&&!pre.has(L.label))throw'名前が二重に定義されています: '+L.label;if(L.op!=='EQU'&&L.op!=='ORG')sym.set(L.label,pc)}
if(L.op==='EQU'){if(pass===1){if(pre.has(L.label))continue;const v=ev(L.args[0]);if(ev.undef)en.push({l:L.label,a:L.args[0],pc});else sym.set(L.label,v)}else{ev(L.args[0]);list[i]={eq:sym.get(L.label)}}continue}
if(!L.op){if(strict&&L.label)list[i]={a:pc,b:[]};continue}
switch(L.op){case'ORG':pc=ev(L.raw,true)&0xffff;if(pass===1&&L.label)sym.set(L.label,pc);if(strict)list[i]={a:pc,b:[]};continue;case'TITLE':case'PAGE':continue;
case'DS':case'DEFS':{const n=ev(L.args[0],true);if(n<0||n>65536)throw'大きさが正しくありません';if(L.args[1]!==undefined)out=Array(n).fill(ev(L.args[1])&255);else{if(strict)list[i]={a:pc,b:[]};pc=(pc+n)&0xffff;continue}break}
case'DB':case'DEFB':case'DM':case'DEFM':out=[];for(const a of L.args){const s=str(a);if(s)out.push(...s);else{const v=ev(a);if(strict&&(v<-256||v>255))throw'1 バイトに入りません: '+a;out.push(v&255)}}break;
case'DW':case'DEFW':out=[];for(const a of L.args){const v=ev(a);out.push(v&255,v>>8&255)}break;
case'END':if(strict&&L.raw)start=ev(L.raw)&0xffff;i=parsed.length;continue;
default:{let m=L.m||(L.m=match(L.op,L.args));if(!m)throw`${L.op} ではこの書き方は使えません: ${L.raw||'(オペランドなし)'}`;
if(m.lit){let k=0;let ok=null;const parts=m.lit.split(',');const x=[];const t=[];for(const q of parts){if(q==='#'){const v=ev(m.x[k++],true);t.push(L.op==='RST'?hx(v,2):String(v))}else{t.push(q);if(q.includes('%'))x.push(m.x[k++])}}ok=ENC.get(L.op+' '+t.join(','));if(!ok)throw`${L.op} ではこの書き方は使えません: ${L.raw}`;m=L.m={e:ok,x}}
out=[];let k=0;const n=m.e.reduce((s,b)=>s+(b==='%w'?2:1),0);
// 変位と即値の順は書いた順と同じ
for(const b of m.e){if(typeof b==='number'){out.push(b);continue}const s=m.x[k++],v=ev(s);if(b==='%w'){if(strict&&(v<-65536||v>65535))throw'2 バイトに入りません: '+s;out.push(v&255,v>>8&255)}else if(b==='%n'){if(strict&&(v<-256||v>255))throw'1 バイトに入りません: '+s;out.push(v&255)}else if(b==='%d'){if(strict&&(v<-128||v>127))throw'変位は -128～127 です: '+s;out.push(v&255)}else{const e=v-(pc+n);if(strict&&(e<-128||e>127))throw`飛び先が遠すぎます（${e} バイト。-128～127 まで）。JP を使います`;out.push(e&255)}}}}
if(strict){list[i]={a:at,b:out};for(let k=0;k<out.length;k++){const a=(at+k)&0xffff;if(bytes.has(a)&&!errors.length)err(i,`番地 ${hx(a,4)} に二重に書いています`);bytes.set(a,out[k])}}
pc=(pc+out.length)&0xffff}catch(e){if(strict||!/未定義/.test(e))err(i,e);if(!out&&L.op&&OPS.has(L.op))pc=(pc+2)&0xffff}}
if(cond.length)err(lines.length-1,'ENDIF がありません')}
errors.sort((a,b)=>a.line-b.line);return{errors,bytes,start,sym,lines,list}}
function listingText(r){const em=new Map(r.errors.map(e=>[e.line,e.msg]));return r.lines.map((l,i)=>{const e=r.list[i];let h='';if(e&&e.eq!==undefined)h='       ='+hex(e.eq&0xffff,4);else if(e)h=hex(e.a,4)+'  '+e.b.slice(0,4).map(b=>hex(b,2)).join(' ')+(e.b.length>4?'+':'');return(em.has(i+1)?'*** '+em.get(i+1)+'\n':'')+h.padEnd(20)+l}).join('\n')}
G.AsmZ80={assemble,dis,hex,hx,listingText,evalExpr};
})(typeof window!=='undefined'?window:globalThis);
