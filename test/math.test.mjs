// 計算パッケージの検証：node test/math.test.mjs
import fs from 'node:fs';import '../cpu.js';import '../asm.js';
const D=new URL('../basic/',import.meta.url),stub=`
 ORG 100H
FACS EQU 8000H
MSGN EQU 8000H
MSUB EQU 8001H
MTM EQU 8002H
MEXSV EQU 8003H
MDTMP EQU 8004H
VALTYP EQU 8010H
DFACLO EQU 8021H
FACLO EQU DFACLO+4
FAC EQU DFACLO+7
ARGLO EQU 8031H
ARG EQU ARGLO+7
STREND EQU 8040H
REASON: RET
BSERR: LD A,1
 JR ER
TMERR: LD A,2
 JR ER
OVERR: LD A,3
ER: LD (8050H),A
 HALT
MOVERR: LD A,4
 LD (8050H),A
 RET
MDV0: LD A,5
 LD (8050H),A
 RET
`;
const r=AsmZ80.assemble(stub+['math1.asm','math2.asm'].map(f=>fs.readFileSync(new URL(f,D),'utf8')).join('\n'));
if(r.errors.length){console.log(r.errors.slice(0,20).map(e=>e.line+' '+e.msg+' | '+r.lines[e.line-1]).join('\n'));process.exit(1)}
const m=new Uint8Array(65536);for(const[a,v]of r.bytes)m[a]=v;const c=new CPUZ80({rd:a=>m[a],wr:(a,v)=>{m[a]=v},in:()=>255,out(){}});const S=n=>r.sym.get(n);
export const enc=(x,n)=>{const b=new Uint8Array(n);if(!x)return b;const s=x<0;x=Math.abs(x);let e=Math.floor(Math.log2(x))+1;if(x/2**e>=1)e++;if(x/2**e<.5)e--;let q=BigInt(Math.round(x/2**e*2**(n===4?24:53)))<<(n===4?0n:3n);const w=(n-1)*8;if(q===1n<<BigInt(w)){q>>=1n;e++}for(let i=0;i<n-1;i++){b[i]=Number(q&255n);q>>=8n}b[n-2]=b[n-2]&127|(s?128:0);b[n-1]=e+128;return b};
export const dec=b=>{const n=b.length;if(!b[n-1])return 0;let q=0n;for(let i=n-2;i>=0;i--)q=q<<8n|BigInt(i===n-2?b[i]|128:b[i]);return Number(q)/2**((n-1)*8)*2**(b[n-1]-128)*(b[n-2]&128?-1:1)};
let cyc=0;const call=n=>{const a=S(n);if(a===undefined)throw n;c.sp=0x9000;m[0x8ffe]=0;m[0x8fff]=0;c.sp=0x8ffe;c.pc=a;c.halted=false;m[0x8050]=0;const t=c.cycles;let k=0;while(c.pc!==0&&!c.halted){c.step();if(++k>2e6)throw'無限ループ '+n}cyc=c.cycles-t;return m[0x8050]};
let n=0,bad=0;const ok=(x,t)=>{n++;if(!x&&bad++<25)console.log('NG',t)};const F=S('FACLO'),DF=S('DFACLO'),AG=S('ARGLO');
const rnd=(w)=>{const e=w?Math.random()*60-30:Math.random()*240-120;return(Math.random()<.5?-1:1)*2**e};const sg=()=>dec(enc(Math.random()<.2?Math.round(Math.random()*2000-1000):rnd(Math.random()<.8),4)),db=()=>dec(enc(Math.random()<.2?Math.round(Math.random()*1e6-5e5):rnd(Math.random()<.8)*(1+Math.random()),8));
const setR=x=>{const b=enc(x,4);c.e=b[0];c.d=b[1];c.c=b[2];c.b=b[3]},gF=()=>dec(m.slice(F,F+4)),gD=()=>dec(m.slice(DF,DF+8));const s16=v=>v<<16>>16;const st={};
for(let i=0;i<20000;i++){const a=sg(),b=sg();for(const[nm,f]of[['FADD',a+b],['FSUB',a-b],['FMULT',a*b],['FDIV',a/b]]){m[S('VALTYP')]=4;setR(a);m.set(enc(b,4),F);const er=call(nm),g=gF();st[nm]=(st[nm]||0)+cyc;if(!isFinite(f)||Math.abs(f)>1.70141173e38)ok(er===4||er===5,`${nm} ${a} ${b} あふれ ${er}`);else if(Math.abs(f)<2.9387359e-39)ok(Math.abs(g)<3e-39,`${nm} ${a} ${b} 小さい ${g}`);else if(er===4&&Math.abs(f)>8.5e37&&nm!=='FADD'&&nm!=='FSUB')n++;else ok(er===0&&Math.abs(g-f)<=Math.abs(f)*2**-23.9,`${nm} ${a} ${b} = ${f} : ${g} (${er})`)}
setR(a);m.set(enc(b,4),F);call('FCOMP');ok((c.a<<24>>24)===Math.sign(b-a)&&(c.f&1)===(b<a?1:0),`FCOMP ${a} ${b} ${c.a} ${c.f&1}`);
m[S('VALTYP')]=4;m.set(enc(a,4),F);call('VINT');ok(gF()===Math.floor(a)||(Math.abs(a)<1e-30),`INT ${a} ${gF()}`);
m[S('VALTYP')]=4;m.set(enc(a,4),F);const e=call('FRCINT'),w=Math.sign(a)*Math.round(Math.abs(a));if(w>32767||w<-32768)ok(e===3,`CINT ${a} ${e}`);else ok(e===0&&s16(c.hl)===w,`CINT ${a} ${s16(c.hl)} (${e})`)}
for(let i=0;i<6000;i++){const a=db(),b=db();for(const[nm,f]of[['DADD',a+b],['DSUB',a-b],['DMULT',a*b],['DDIV',a/b]]){m[S('VALTYP')]=8;m.set(enc(a,8),DF);m.set(enc(b,8),AG);const er=call(nm),g=gD();st[nm]=(st[nm]||0)+cyc;if(!isFinite(f)||Math.abs(f)>1.7014118e38)ok(er===4||er===5,`${nm} ${a} ${b} あふれ ${er}`);else if(Math.abs(f)<2.9387359e-39)ok(Math.abs(g)<3e-39,`${nm} 小さい ${g}`);else if(er===4&&Math.abs(f)>8.5e37)n++;else ok(er===0&&Math.abs(g-f)<=Math.abs(f)*2**-51.5+Math.max(Math.abs(a),Math.abs(b))*(nm[1]==='A'||nm[1]==='S'?2**-54:0),`${nm} ${a} ${b} = ${f} : ${g} (${er})`)}
m[S('VALTYP')]=8;m.set(enc(a,8),DF);m.set(enc(b,8),AG);call('DCOMP');ok((c.a<<24>>24)===Math.sign(b-a)&&(c.f&1)===(b<a?1:0),`DCOMP ${a} ${b} ${c.a}`);m.set(enc(a,8),DF);call('VINT');ok(gD()===Math.floor(a)||Math.abs(a)<1e-30,`DINT ${a} ${gD()}`);
m[S('VALTYP')]=8;m.set(enc(a,8),DF);call('FRCSNG');ok(Math.abs(gF()-a)<=Math.abs(a)*2**-23.99&&m[S('VALTYP')]===4,`CSNG ${a} ${gF()}`);call('FRCDBL');ok(gD()===gF()&&m[S('VALTYP')]===8,'CDBL')}
const iv=()=>Math.random()<.15?[-32768,32767,0,1,-1,2,-2][Math.random()*7|0]:Math.random()<.5?(Math.random()*400-200)|0:(Math.random()*65536-32768)|0;const T={DE:0};
for(let i=0;i<30000;i++){const a=iv(),b=iv();for(const[nm,f]of[['IADD',a+b],['ISUB',a-b],['IMULT',a*b],['IDIV',b?Math.trunc(a/b):null],['IMOD',b?a%b:null]]){m[S('VALTYP')]=2;c.de=a&65535;c.hl=b&65535;const er=call(nm);if(f===null){ok(er===5,nm+' 0 で割る '+er);continue}const g=m[S('VALTYP')]===2?s16(m[F]|m[F+1]<<8):gF();ok(er===0&&Math.abs(g-f)<=Math.abs(f)*2**-24&&(m[S('VALTYP')]===2)===(f>=-32768&&f<=32767)||(nm==='IADD'||nm==='ISUB')&&g===f,`${nm} ${a} ${b} = ${f} : ${g} t${m[S('VALTYP')]}`)}
c.de=a&65535;c.hl=b&65535;call('ICOMP');ok((c.a<<24>>24)===Math.sign(b-a)&&(c.f&1)===(b<a?1:0),`ICOMP ${a} ${b} ${c.a}`)}
console.log(n+' 件',bad?'失敗 '+bad:'すべて成功',' 大きさ',r.bytes.size,'バイト  平均サイクル',Object.entries(st).map(([k,v])=>k+':'+Math.round(v/(k[0]==='F'?20000:6000))).join(' '));process.exitCode=bad?1:0;
