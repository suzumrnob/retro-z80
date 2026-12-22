// GW-BASIC（MIT）の 8088 ソースを Z80 に戻す変換器。
// 元が 8080 から機械変換されたものなので、AL=A BX=HL CX=BC DX=DE、SI/DI は一時用として読み替える
import fs from 'node:fs';
const R8={AL:'A',CH:'B',CL:'C',DH:'D',DL:'E',BH:'H',BL:'L'},R16={BX:'HL',CX:'BC',DX:'DE',SP:'SP',AX:'AF'};
const J={JZ:'Z',JE:'Z',JNZ:'NZ',JNE:'NZ',JB:'C',JNAE:'C',JC:'C',JAE:'NC',JNB:'NC',JNC:'NC',JS:'M',JNS:'P'};
export const num=s=>{let m;s=s.trim();if(m=/^([0-7]+)[OQ]$/i.exec(s))return parseInt(m[1],8);if(m=/^([0-9A-F]+)H$/i.exec(s))return parseInt(m[1],16);if(m=/^([01]+)B$/i.exec(s))return parseInt(m[1],2);if(m=/^(\d+)D?$/i.exec(s))return parseInt(m[1],10);return null};
// 記号名に使えない文字を直す
export const nm=s=>s.replace(/^\?\?/,'Q_').replace(/^\$(?=[A-Za-z0-9])/,'_');
export function expr(e){let o='',i=0;e=e.trim();while(i<e.length){const r=e.slice(i);let m;
if(m=/^"([^"]*)"/.exec(r)||/^'([^']*)'/.exec(r)){o+=[...m[1]].length===1?m[1].charCodeAt(0):'"'+m[1]+'"'}
else if(m=/^(\d[0-9A-Fa-f]*[OQHoqh]|\d+[Dd]?)(?![\w$])/.exec(r))o+=num(m[1]);
else if(m=/^\$(?![\w$?])/.exec(r))o+='$';
else if(m=/^[A-Za-z_$?.@][\w$?.@]*/.exec(r)){const u=m[0].toUpperCase();if(u==='OFFSET'||u==='LOW'||u==='SHORT'||u==='NEAR'||u==='PTR'||u==='BYTE'||u==='WORD'){}else o+=['AND','OR','XOR','NOT','MOD','SHL','SHR','HIGH'].includes(u)?' '+u+' ':nm(m[0])}
else{m=[r[0]];if(r[0]!==' '&&r[0]!=='\t')o+=r[0]}i+=m[0].length}return o.trim()}
export function parse(text){return text.replace(/\r/g,'').replace(/\x1a/g,'').split('\n').map((raw,i)=>{let s=raw,q='';for(let k=0;k<s.length;k++){const c=s[k];if(q){if(c===q)q=''}else if(c==='"'||c==="'")q=c;else if(c===';'){s=s.slice(0,k);break}}
let label=null,m;const com=raw.slice(s.length);if(m=/^\s*([A-Za-z_$?.@][\w$?.@]*):/.exec(s)){label=nm(m[1]);s=s.slice(m[0].length)}
s=s.trim().replace(/^DB(?=["'])/i,'DB ');if(m=/^(\S+)\s*(.*)$/.exec(s)){const op=m[1].toUpperCase();const args=[];let d=0,st=0,q='';const a=m[2];for(let k=0;k<=a.length;k++){const c=a[k];if(q){if(c===q)q='';continue}if(c==='"'||c==="'"){q=c;continue}if(c===undefined||(c===','&&!d)){args.push(a.slice(st,k).trim());st=k+1}else if(c==='('||c==='[')d++;else if(c===')'||c===']')d--}
return{n:i+1,label,op,a:m[2]?args:[],s,com}}return{n:i+1,label,op:'',a:[],s,com}})}
const opnd=o=>{const u=o.toUpperCase().replace(/\s+/g,' ').trim();if(R8[u])return{t:'r8',v:R8[u]};if(R16[u])return{t:'r16',v:R16[u]};if(/^(SI|DI|BP|AH|CS|DS|ES|SS)$/.test(u))return{t:'x',v:u};
let m;if(m=/^(BYTE PTR |WORD PTR )?\[BX\]$/.exec(u))return{t:'mhl',w:m[1]};if(m=/^(BYTE PTR |WORD PTR )?\[(SI|DI)\]$/.exec(u))return{t:'mx',v:m[2],w:m[1]};if(/^(LOW|OFFSET)\b|^["']/.test(u))return{t:'imm',v:expr(o)};if(u.includes('['))return{t:'?',v:o};
if(/^BYTE PTR /.test(u))return{t:'mem',b:1,v:expr(o)};if(/^WORD PTR /.test(u))return{t:'mem',v:expr(o)};
if(/^(LOW|OFFSET|HIGH)\b/.test(u)||/^["'\d(-]/.test(u))return{t:'imm',v:expr(o)};return{t:'sym',v:expr(o)}};
// 即値になる記号（EQU や = で決めたもの）
export function convert(name,text,{consts=new Set(),dseg,fix={}}={}){const L=parse(text),out=[],bad=[];let data=false,i=0,lab=0,comment=false;
const at=k=>{let j=i+k;return L[j]||{op:'',a:[]}};
const is=(k,s)=>{const l=at(k);return!(k&&l.label)&&(l.op+' '+l.a.join(',').toUpperCase().replace(/\s+/g,'')).trim()===s};
// 空行と EXTRN・PUBLIC を取り除いた並びにする
const M=[];for(const l of L){if(comment){if(l.s.includes(comment)||(l.label&&false))comment=false;continue}if(l.op==='COMMENT'){comment=l.a.join(',')[0]||l.s.split(/\s+/)[1][0];continue}
if(['EXTRN','PUBLIC','PAGE','SUBTTL','TITLE','ASSUME','.RADIX','INCLUDE','.XLIST','.LIST','END','SEGMENT','ENDS','.SALL','.XCREF','.CREF','NAME','CSEG'].includes(l.op)){if(l.label)M.push({...l,op:'',a:[]});if(l.op==='END'&&!l.a.length)break;continue}
if(l.op==='DSEG'){data=/SEGMENT/i.test(l.a[0]||'');continue}
if(data){(dseg||(dseg=[])).push(l);continue}
if(!l.op&&!l.label)continue;if(!l.op){M.push(l);continue}M.push(l)}
L.length=0;for(const l of M){const p=L[L.length-1];if(p&&!p.op&&p.label&&l.op&&!l.label){p.op=l.op;p.a=l.a;p.s=l.s;p.n=l.n;p.com=l.com}else L.push({...l})}
const e=(s,...r)=>{for(const x of[s,...r])out.push('\t'+x)};const ng=(l,why)=>{bad.push({f:name,n:l.n,s:l.s,why});out.push(`\t;!!! ${name}:${l.n} ${l.s}`)};
for(;i<L.length;i++){const l=L[i],[a,b]=l.a;if(l.label)out.push(l.label+':');const op=l.op;if(!op)continue;const fx=fix[name+':'+l.n];if(fx!==undefined){if(fx==='POPOUT')out.pop();else if(fx)e(...fx);continue}const next=k=>{for(let q=1;q<k;q++)if(at(q).label)return false;return true};
// 代入
if(l.a[0]!==undefined&&/^=/.test(l.a[0])||/^[A-Z$?][\w$?]*=/i.test(l.s)){const m=/^([\w$?]+)\s*=\s*(.*)$/.exec(l.s);out.push(`${nm(m[1])} EQU ${expr(m[2])}`);continue}
// よく出る組
if(op==='POP'&&/^SI$/i.test(a)&&is(1,'XCHG SI,BX')&&is(2,'PUSH SI')){e('EX (SP),HL');i+=2;continue}
if(op==='LAHF'){
 if(is(1,'PUSH AX')){e('PUSH AF');i++;continue}
 if(is(1,'XCHG AL,AH')&&is(2,'PUSH AX')){e('PUSH AF');i+=2;if(is(1,'XCHG AL,AH'))i++;continue}
 // フラグを守る印。Z80 の 16 ビット加減と INC/DEC はもともとフラグを壊さない
 let k=1;while(k<6&&!['SAHF'].includes(at(k).op)&&!at(k).label)k++;
 if(at(k).op==='SAHF'){for(let q=1;q<k;q++){const w=at(q);w.keep=true}at(k).skip=true;continue}ng(l,'LAHF');continue}
if(l.skip)continue;
if(op==='POP'&&/^AX$/i.test(a)&&is(1,'SAHF')&&!at(1).skip){e('POP AF');i++;continue}
if(op==='POP'&&/^AX$/i.test(a)&&is(1,'XCHG AL,AH')&&is(2,'SAHF')){e('POP AF');i+=2;continue}
if(op==='MOV'&&/^[SD]I$/i.test(a)&&/^(CX|DX)$/i.test(b)){const r=R16[b.toUpperCase()];const w=at(1);if(!w.label){if(is(1,'STOSB')){e(`LD (${r}),A`);i++;continue}if(/^MOV$/.test(w.op)&&/^AL$/i.test(w.a[0])&&/\[SI\]/i.test(w.a[1])){e(`LD A,(${r})`);i++;continue}}ng(l,'SI/DI');continue}
if(op==='RCR'&&/^SI$/i.test(a)||op==='RCL'&&/^SI$/i.test(a)){continue}
// 「POP AX」はフラグを変えない。後でフラグが使われるなら A だけ戻す
if(op==='POP'&&/^AX$/i.test(a)){let k=1,keepf=true;for(;k<12;k++){const w=at(k);if(!w.op)continue;if(/^(OR|AND|ADD|SUB|CMP|XOR|NEG|TEST)$/.test(w.op)&&!/^(BX|CX|DX)$/i.test((w.a[0]||'').trim())){keepf=false;break}if(/^(INC|DEC)$/.test(w.op)&&opnd(w.a[0]).t!=='r16'){keepf=true;break}if(/^(J|RET|CALL|ADC|SBB|RC|PUSHF|LAHF)/.test(w.op))break}e(keepf?'CALL POPACC':'POP AF');continue}
const A=a!==undefined?opnd(a):null,B=b!==undefined?opnd(b):null;
const wide=o=>o.t==='r16';
switch(op){
case'MOV':{const im=x=>x.t==='imm'||(x.t==='sym'&&consts.has(x.v));
if(A.t==='r8'){if(B.t==='r8')e(`LD ${A.v},${B.v}`);else if(B.t==='mhl')e(`LD ${A.v},(HL)`);else if(im(B))e(`LD ${A.v},LOW(${B.v})`);else if((B.t==='mem'||B.t==='sym')&&A.v==='A')e(`LD A,(${B.v})`);else ng(l);break}
if(A.t==='r16'){if(B.t==='r16'){if(A.v==='SP'&&B.v==='HL')e('LD SP,HL');else if(B.v==='SP')e(`LD ${A.v},0`,`ADD ${A.v},SP`);else if(A.v==='AF'||B.v==='AF')ng(l);else e(`LD ${A.v[0]},${B.v[0]}`,`LD ${A.v[1]},${B.v[1]}`)}
else if(B.t==='mhl'){if(A.v==='HL')e('CALL LDHLHL');else e(`LD ${A.v[1]},(HL)`,'INC HL',`LD ${A.v[0]},(HL)`,'DEC HL')}else if(im(B))e(`LD ${A.v},${B.v}`);else if(B.t==='sym'||(B.t==='mem'&&!B.b))e(`LD ${A.v},(${B.v})`);else ng(l);if(A.v==='AF')ng(l);break}
if(A.t==='mhl'){if(B.t==='r8')e(`LD (HL),${B.v}`);else if(im(B)&&(A.w||'').startsWith('BYTE'))e(`LD (HL),LOW(${B.v})`);else if(B.t==='r16'&&/^(BC|DE)$/.test(B.v))e(`LD (HL),${B.v[1]}`,'INC HL',`LD (HL),${B.v[0]}`,'DEC HL');else ng(l);break}
if(A.t==='mem'||A.t==='sym'){if(B.t==='r8'&&B.v==='A')e(`LD (${A.v}),A`);else if(B.t==='r16'&&B.v!=='AF')e(`LD (${A.v}),${B.v}`);else ng(l);break}ng(l);break}
case'XCHG':if(A.v&&B.v&&[A.v,B.v].sort().join()==='DE,HL')e('EX DE,HL');else ng(l);break;
case'PUSH':case'POP':if(A.t==='r16'&&A.v!=='SP')e(`${op} ${A.v}`);else ng(l);break;
case'INC':case'DEC':if(A.t==='r8'||(A.t==='r16'&&A.v!=='AF'))e(`${op} ${A.v}`);else if(A.t==='mhl'&&A.w)e(`${op} (HL)`);else ng(l);if(A.t==='r16'&&!l.keep){const w=at(1);if(/^J(?!MP)/.test(w.op)&&!w.label)bad.push({f:name,n:l.n,s:l.s+' → '+w.s,why:'16 ビット INC/DEC の後の分岐',soft:1})}break;
case'ADD':case'ADC':case'SUB':case'SBB':case'AND':case'OR':case'XOR':case'CMP':{const z={SBB:'SBC',CMP:'CP'}[op]||op;
if(A.t==='r8'&&A.v==='A'){const p=/^(ADD|ADC|SBC)$/.test(z)?z+' A,':z+' ';if(B.t==='r8')e(p+B.v);else if(B.t==='mhl')e(p+'(HL)');else if(B.t==='imm'||(B.t==='sym'&&consts.has(B.v)))e(p+`LOW(${B.v})`);else ng(l);break}
if(A.t==='r16'&&B.t==='r16'&&A.v==='HL'){if(op==='ADD'){e(`ADD HL,${B.v}`);const w=at(1);if(/^J(N?[ZSE])/.test(w.op)&&!l.keep)bad.push({f:name,n:l.n,s:l.s+' → '+w.s,why:'16 ビット加算の後の分岐',soft:1});break}if(op==='CMP'){e(B.v==='DE'?'CALL CPHLDE':`CALL CPHL${B.v}`);break}if(op==='SUB'){e('OR A',`SBC HL,${B.v}`);break}}
if(op==='OR'&&A.t==='r16'&&B.t==='r16'&&A.v===B.v){e(`CALL TST${A.v}`);break}
if(A.t==='r16'&&B.t==='r16'&&op==='CMP'&&A.v==='DE'){e('EX DE,HL','CALL CPHLDE','EX DE,HL');if(B.v!=='HL')ng(l);break}
ng(l);break}
case'INS86':{const t=l.a.join(',').replace(/\s+/g,'');if(t==='56')break;if(t==='213,362,56,254'){const w=at(1);e('LD A,(DE)');break}if(/^377,66,/.test(t)){e('PUSH HL',`LD HL,(${expr(l.a[2])})`,'EX (SP),HL');break}if(/^71,36,FRETOP/.test(t)){e('CALL CPFTHL');break}ng(l,'INS86');break}
case'ACRLF':e('DB 13,10');break;
case'DERMAK':out.push(`DER${a}:\tLD E,LOW(ERR${a})`,'\tDB 1');break;
case'POPR':e('POP BC','POP DE');break;case'DO_EXT':break;case'JP':e(`JP PE,${expr(a)}`);bad.push({f:name,n:l.n,s:l.s,why:'パリティ',soft:1});break;
case'NOT':A.v==='A'?e('CPL'):ng(l);break;case'CMC':e('CCF');break;case'STC':e('SCF');break;case'CLC':e('OR A');bad.push({f:name,n:l.n,s:l.s,why:'CLC',soft:1});break;case'CLI':e('DI');break;case'STI':e('EI');break;case'NOP':e('NOP');break;
case'RCR':case'RCL':case'ROR':case'ROL':case'SHL':case'SHR':{const z={RCR:'RR',RCL:'RL',ROR:'RRC',ROL:'RLC',SHL:'SLA',SHR:'SRL'}[op];if(A.t==='r8'&&/^1D?$/.test(b))e(A.v==='A'&&op[0]==='R'?z+'A':`${z} ${A.v}`);else ng(l);break}
case'PUSHF':e('PUSH AF');break;case'POPF':e('CALL POPFLG');break;
case'JMP':if(/^(BX|\[BX\])$/i.test(a))e('JP (HL)');else e(`JP ${expr(a)}`);break;
case'CALL':e(`CALL ${expr(a)}`);break;case'RET':e('RET');break;
case'JA':e(`JR Z,$+5`,`JP NC,${expr(a)}`);break;case'JBE':e(`JP C,${expr(a)}`,`JP Z,${expr(a)}`);break;
case'DW':for(const x of l.a)e('DW '+expr(x));break;
case'DB':{if(l.a[0]==='276O'){e('DB 0FEH');break}if(l.a[0]==='270O'){e('DB 3EH');break}const v=l.a.length===1?num(a):null;const nx=at(1);const code=v!==null&&!(l.prevdb)?{0o271:0x01,0o272:0x11,0o273:0x21,0o260:0x3e,0o261:0x0e,0o262:0x1e,0o263:0x2e,0o264:null,0o265:0x06,0o266:0x16,0o267:0x26,0o15:0xf6}[v]:undefined;
if(code!==undefined&&/SKIP|LXI|MVI|"|OVER|NEXT|INST|GET/i.test(l.com)||(code!==undefined&&nx.op!=='DB'&&nx.op)){if(code===null){ng(l);break}e(`DB ${code}\t;${l.com.replace(/^;\s*/,'')}`);bad.push({f:name,n:l.n,s:l.s+l.com,why:'読み飛ばし',soft:2});break}
const vs=[];for(const x of l.a){const m=/^(\d+)D?\s+DUP\s*\((.*)\)$/i.exec(x);if(m){for(let q=0;q<+m[1];q++)vs.push(m[2]==='?'?'0':expr(m[2]))}else vs.push(/^".*"$|^'.*'$/.test(x)&&x.length>3?'"'+x.slice(1,-1)+'"':x===''?'0':expr(x))}e('DB '+vs.join(','));break}
default:if(J[op]){const c=J[op],t=(b||a).toUpperCase().replace(/SHORT\s+/,'').trim();
 if(/^\$\+3$/.test(t)&&at(1).op==='RET'&&!at(1).label){e('RET '+{Z:'NZ',NZ:'Z',C:'NC',NC:'C',M:'P',P:'M'}[c]);i++;break}
 if(/^\$/.test(t)){ng(l,'$ 相対');break}e(`JP ${c},${expr(a)}`);break}ng(l,'未対応')}}
return{out,bad,dseg:dseg||[]}}
if(process.argv[1].endsWith('x86toz80.mjs')){const dir=process.argv[2],files=process.argv.slice(3);let tot=0;for(const f of files){const r=convert(f,fs.readFileSync(`${dir}/${f}.ASM`,'latin1'));const h=r.bad.filter(b=>!b.soft);tot+=h.length;console.log(`== ${f}: ${r.out.length} 行, 未対応 ${h.length}, 確認 ${r.bad.length-h.length}`);for(const b of h.slice(0,45))console.log(`  ${b.n}: ${b.s.replace(/\s+/g,' ')} ${b.why||''}`);const s=r.bad.filter(b=>b.soft===1);if(s.length)console.log('  確認:',s.map(b=>b.n+' '+b.s.replace(/\s+/g,' ')).slice(0,14).join(' | '))}console.log('未対応 合計',tot)}
