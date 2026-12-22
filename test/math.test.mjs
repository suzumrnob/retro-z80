// 計算パッケージの検証：node test/math.test.mjs
import fs from 'node:fs';import '../cpu.js';import '../asm.js';import {expand} from '../tools/mbf.mjs';
const D=new URL('../basic/',import.meta.url),stub=`
 ORG 100H
CURNCY EQU 36
FBUFFR EQU 8100H
ARYTA2 EQU 8060H
NAMCNT EQU 8062H
NAMBUF EQU 8063H
FLGOVC EQU 8090H
_RNDX EQU 8091H
VALTYP EQU 8010H
DFACLO EQU 8021H
FACLO EQU DFACLO+4
FAC EQU DFACLO+7
ARGLO EQU 8031H
ARG EQU ARGLO+7
STREND EQU 8040H
REASON: RET
FINOVC: RET
_CLROV: RET
_OHCNS:
NOTFNS:
NOTFDD:
ARYEXT:
OUTDO:
STROUI: HALT
INTXT: DB 0
FRQINT: LD HL,(FACLO)
 RET
CHRGTR: INC HL
 LD A,(HL)
 CP ':'
 RET NC
 CP 32
 JR Z,CHRGTR
 CP '0'
 CCF
 INC A
 DEC A
 RET
MINPLS: DEC D
 CP '-'
 RET Z
 INC D
 CP '+'
 RET Z
 DEC HL
 RET
FCERR: LD A,6
 JR ER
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
const rd=f=>fs.readFileSync(new URL(f,D),'utf8');const r=AsmZ80.assemble(expand(stub+['math1.asm','math2.asm','math3.asm','math4.asm'].map(rd).join('\n')+'\n ORG 8200H\n'+rd('mathram.asm')));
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
// ---- 数字の読み書き ----
const cs=a=>{let t='';while(m[a])t+=String.fromCharCode(m[a++]);return t};const VT=S('VALTYP');
const fin=t=>{for(let i=0;i<=t.length;i++)m[0x7001+i]=t.charCodeAt(i)||0;c.hl=0x7001;call('FIN');return m[VT]===2?s16(m[F]|m[F+1]<<8):m[VT]===4?gF():gD()};
const out=(x,t)=>{m[VT]=t;if(t===2){m[F]=x&255;m[F+1]=x>>8&255}else m.set(enc(x,t),t===4?F:DF);call('FOUT');return cs(c.hl)};
const eq=(g,w,t)=>ok(g===w,`${t}: [${g}] 正しくは [${w}]`);
for(const[x,t,w]of[[0,2,' 0'],[123,2,' 123'],[-32768,2,'-32768'],[32767,2,' 32767'],[10,2,' 10'],[0,4,' 0'],[.5,4,' .5'],[-1.5,4,'-1.5'],[1234567,4,' 1234567'],[1e7,4,' 1E+07'],[.01,4,' .01'],[.001,4,' .001'],[1/3,4,' .3333333'],[1/3000,4,' 3.333333E-04'],[1e38,4,' 1E+38'],[1e-7,4,' .0000001'],[1e-38,4,' 1E-38'],[100000,4,' 100000'],[.1,4,' .1'],[3.141593,4,' 3.141593'],[1/3,8,' .3333333333333333'],[1e16,8,' 1D+16'],[123456789012,8,' 123456789012'],[.1,8,' .1'],[1234567890123456,8,' 1234567890123456'],[1e-20,8,' 1D-20'],[9999999,4,' 9999999'],[99999999,4,' 1E+08']])eq(out(x,t),w,'FOUT '+x);
for(const[s,w,t]of[['0',0,2],['123',123,2],['32767',32767,2],['32768',32768,4],['-32768',-32768,2],['1.5',1.5,4],['-.25',-.25,4],['1E3',1000,4],['1.5e-3',null,4],['9999999',9999999,4],['12345678',12345678,8],['1D3',1000,8],['1#',1,8],['2!',2,4],['1234567890123456',1234567890123456,8],['1E38',null,4],['.1',null,4],['3.14159265358979',3.14159265358979,8]]){const g=fin(s);ok((w===null?Math.abs(g-+s)<=Math.abs(+s)*2**-23.5:Math.abs(g-w)<=Math.abs(w)*3e-16)&&m[VT]===t,`FIN ${s} = ${g} 型${m[VT]}`)}
for(let i=0;i<4000;i++){const x=sg();const o=out(x,4);const v=+o.replace(/ /g,'');ok(Math.abs(v-x)<=Math.abs(x)*1.0e-6,`FOUT ${x} → ${o}`);const g=fin(o.trim());ok(Math.abs(g-v)<=Math.abs(v)*3e-7,`FIN ${o} → ${g}`);const d=db(),q=out(d,8),u=+q.replace('D','E');ok(Math.abs(u-d)<=Math.abs(d)*8e-16,`FOUTD ${d} → ${q}`)}
const us=(a,b,cc,x,w,ty=4)=>{m[VT]=ty;if(ty===2){m[F]=x&255;m[F+1]=x>>8&255}else m.set(enc(x,ty),ty===4?F:DF);c.a=a|128;c.b=b;c.c=cc;call('PUFOUT');eq(cs(c.hl),w,`USING ${a} ${b}.${cc} ${x}`)};
us(0,2,3,.78,' 0.78');us(0,3,3,987.654,'987.65');us(0,2,3,10.2,'10.20');us(0,2,3,.234,' 0.23');us(8,3,3,-68.95,'-68.95');us(8,3,3,2.4,' +2.40');us(8,3,3,-.9,' -0.90');us(4,2,3,-68.95,'68.95-');us(4,2,3,22.449,'22.45 ');us(4,2,3,-7.01,' 7.01-');us(32,3,2,12.39,'*12.4');us(32,3,2,-.9,'*-0.9');us(32,3,2,765.1,'765.1');us(16,5,3,456.78,' $456.78');us(48,5,3,2.34,'***$2.34');us(64,5,3,1234.5,'1,234.50');us(1,2,3,234.56,' 2.35E+02');us(5,0,5,888888,'.8889E+06 ');us(9,1,3,123,'+.12E+03');us(0,2,3,111.22,'%111.22');us(0,0,3,.999,'%1.00');us(0,3,0,5,'  5',2);us(0,3,0,-12,'-12',2);us(0,3,0,1234,'%1234',2);us(0,1,3,-.5,'-.50');us(64,9,0,1234567,'1,234,567');us(0,4,3,0,'   0.00');us(0,5,0,99999.6,'%100000');us(0,3,3,1234567.891,'%1234567.89',8);
// ---- 関数 ----
const fn=(nm,x)=>{m[VT]=4;m.set(enc(x,4),F);const e=call(nm);return e?NaN:gF()},ft={};let mxe={};
for(let i=0;i<6000;i++){for(const[nm,f,x,abs]of[['SQR',Math.sqrt,Math.abs(sg())],['LOG',Math.log,Math.abs(sg())],['EXP',Math.exp,Math.random()*160-80],['SIN',Math.sin,Math.random()*40-20,1],['COS',Math.cos,Math.random()*40-20,1],['ATN',Math.atan,sg()],['TAN',Math.tan,Math.random()*2.8-1.4]]){const X=dec(enc(x,4));if(!X)continue;const w=f(X),g=fn(nm,X);if(Math.abs(w)<3e-39||Math.abs(w)>1.7e38)continue;ft[nm]=(ft[nm]||0)+cyc;const e=abs?Math.abs(g-w):Math.abs(g-w)/Math.max(Math.abs(w),nm==='LOG'?.5:0);mxe[nm]=Math.max(mxe[nm]||0,e);ok(e<=(nm==='EXP'?8e-6:nm==='SIN'||nm==='COS'?2.5e-6:nm==='TAN'?3e-6:3e-7),`${nm}(${X}) = ${w} : ${g}`)}}
for(let i=1;i<=1000;i++)ok(fn('SQR',i*i)===i,'SQR '+i*i);
const pw=(x,y)=>{setR(x);const b=enc(x,4);m.set(enc(y,4),F);m[VT]=4;const e=call('FPWR');return e?'E'+e:gF()};for(const[x,y,w]of[[2,3,8],[2,10,1024],[10,6,1e6],[-2,3,-8],[2,-1,.5],[0,0,1],[0,2,0],[9,.5,3],[1.5,2,2.25],[2,.5,Math.SQRT2],[7,7,823543],[2,120,2**120]]){const g=pw(x,y);ok(Math.abs(g-w)<=Math.abs(w)*1e-6,`${x}^${y} = ${g}`)}ok(pw(-2,.5)==='E6','負の数のべき');ok(pw(0,-1)==='E5','0^-1');
m.set([0x52,0xc7,0x4f],S('_RNDX'));const rn=[];for(let i=0;i<5;i++){m[VT]=4;m.set(enc(1,4),F);call('RND');rn.push(+gF().toFixed(7))}ok(Math.abs(rn[0]-.1213501)<1e-6&&Math.abs(rn[1]-.651861)<1e-6,'RND '+rn);
console.log('最大誤差',Object.entries(mxe).map(([k,v])=>k+' '+v.toExponential(1)).join('  '),' サイクル',Object.entries(ft).map(([k,v])=>k+':'+Math.round(v/6000)).join(' '));
console.log(n+' 件',bad?'失敗 '+bad:'すべて成功',' 大きさ',r.bytes.size,'バイト  平均サイクル',Object.entries(st).map(([k,v])=>k+':'+Math.round(v/(k[0]==='F'?20000:6000))).join(' '));process.exitCode=bad?1:0;
