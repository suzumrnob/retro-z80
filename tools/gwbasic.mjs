// GW-BASIC（MIT）の中核を Z80 に戻し、自作の計算・入出力とまとめて 1 本のソースにする。
//   node tools/gwbasic.mjs <GW-BASIC の場所> → basic/core.asm（生成物）
import fs from 'node:fs';import {convert,parse,expr,nm,num} from './x86toz80.mjs';
const dir=process.argv[2];const rd=f=>fs.readFileSync(`${dir}/${f}`,'latin1');
// 手で書き直す所 'ファイル:行' → Z80（null は消す）。元の行番号
const DISP=t=>['PUSH HL','LD L,A','LD H,0','LD DE,'+t,'ADD HL,DE','LD E,(HL)','INC HL','LD D,(HL)','EX DE,HL','EX (SP),HL'];
const FIX={'GWMAIN:415':'POPOUT','GWMAIN:573':null,'GWMAIN:574':null,'GWMAIN:1656':['LD (CURLIN),DE'],'GWMAIN:1658':['LD A,(TRCFLG)','OR A'],'GWMAIN:1659':null,'GWMAIN:1680':['LD (SAVSTK),SP'],'GWMAIN:1703':null,'GWMAIN:1705':null,'GWMAIN:1707':DISP('STMDSP'),
'GWMAIN:3046':null,'GWMAIN:3047':null,'GWMAIN:3052':null,'GWMAIN:3054':null,'GWMAIN:3063':null,'GWMAIN:3064':null,'GWMAIN:3073':null,'GWMAIN:3098':['LD BC,9180H','LD DE,0'],
'GWEVAL:380':['CP 1','JP NZ,Q_L003'],'GWEVAL:998':['LD A,(HL)','INC HL','LD H,(HL)','LD L,A','JP (HL)'],'GWEVAL:1037':['CALL NOTHL'],'GWEVAL:1083':['CALL ORHLDE'],'GWEVAL:1088':['CALL ANDHLDE'],'GWEVAL:1093':['CALL XORHLDE'],'GWEVAL:1098':['CALL XORHLDE'],'GWEVAL:1099':['CALL NOTHL'],'GWEVAL:1103':['CALL NOTHL'],'GWEVAL:1104':['CALL ANDHLDE'],'GWEVAL:1105':['CALL NOTHL'],
'GWEVAL:1136':['LD A,D','AND E','INC A'],'GWEVAL:1137':null,'GWEVAL:1144':null,'GWEVAL:1147':null,'GWEVAL:1158':['RET'],'GWEVAL:1220':['LD DE,0'],'GWEVAL:1551':['LD B,D','LD C,E','IN A,(C)'],'GWEVAL:1562':['LD B,D','LD C,E','OUT (C),A'],'GWEVAL:1589':['LD B,D','LD C,E','IN A,(C)'],
'BIMISC:323':['LD A,(HL)','EX (SP),HL','CP (HL)','INC HL','EX (SP),HL','INC HL'],'BIMISC:324':null,'BIMISC:325':null,'BIMISC:326':null,'BIMISC:327':null,'BIMISC:328':null,'BIMISC:329':null,
'BIMISC:902':['PUSH HL','LD HL,(STKLOW)','EX DE,HL','OR A','SBC HL,DE','EX DE,HL','POP HL'],'BIMISC:909':['PUSH HL','OR A','SBC HL,DE','EX DE,HL','POP HL'],'BIMISC:910':null,'BIMISC:911':null,
'FIVEO:21':null,'FIVEO:22':null,'FIVEO:23':null,'FIVEO:153':['LD A,(HL)','INC HL','CP E','JR NZ,$+4','LD A,(HL)','CP D','DEC HL']};
const PATCH=[[/\tCALL LISEOL$/,'']];
const out=['; ============================================================','; GW-BASIC (c) Microsoft Corporation, MIT License  https://github.com/microsoft/GW-BASIC','; 8088 のソースを tools/gwbasic.mjs で Z80 に戻したもの（生成物。直接は直さない）','; ============================================================'];
const FILES='GWMAIN GWEVAL BIMISC BIPTRG BISTRS BIPRTU FIVEO GWLIST'.split(' ');let left=0;const soft=[];
// ファイルごとに ??L と重なる名前を分ける
const defs=new Map();
function section(f,text,pre){const r=convert(f,text,{fix:FIX});for(const b of r.bad){if(b.soft===1)soft.push(f+':'+b.n+' '+b.s.replace(/\s+/g,' '));if(!b.soft){left++;console.log('未対応',f,b.n,b.s,b.why||'')}}
const seen=new Set(),ren={};for(const l of r.out){const m=/^([\w$?.]+):/.exec(l);if(m){if(defs.has(m[1])&&!/^Q_L/.test(m[1]))ren[m[1]]=pre+'_'+m[1];seen.add(m[1])}}for(const n of seen)defs.set(n,1);if(Object.keys(ren).length)console.log(f,'の中だけの名前',Object.keys(ren).join(' '));
if(f==='GWMAIN')r.out=r.out.map(l=>l.replace(/\bWHLSIZ\b(?! EQU)/,'6'));
return r.out.filter(l=>!/^(OLD86|OLDBLD|KBFLEN|BUFOFS|CURNCY) EQU/.test(l)).map(l=>l.replace(/\bQ_L(\d+)\b/g,(m,n)=>pre+n).replace(/(?<![\w$?.])([A-Za-z_][\w$?.]*)/g,(m,n)=>ren[n]||m))}
FILES.forEach((f,i)=>{let t=rd(f+'.ASM');out.push('; ======== '+f,...section(f,t,'Q'+String.fromCharCode(65+i)))});
// 拡張予約語のコード（CRUNCX と LISTX）
{const t=rd('IBMRES.ASM').replace(/\r/g,'').split('\n');const a=t.findIndex(l=>/^CRUNCX:/.test(l)),b=t.findIndex(l=>/^SNERRS:/.test(l));out.push('; ======== IBMRES (CRUNCX, LISTX)',...section('IBMRES',Array(a).fill('').concat(t.slice(a,b)).join('\n'),'QX'))}
// ---- エラー文 ----
{const t=rd('GWDATA.ASM').replace(/\r/g,'').split('\n');const P=parse(t.join('\n'));let q=0,on=false;const o=[],eq=[];for(const l of P){if(l.label==='ERRTAB')on=true;if(/^CONSTR\s*=/.test(l.s))break;if(/^QQ\s*=/.test(l.s)){const v=num(l.s.split('=')[1].trim());if(v!==null)q=v;on=true;continue}
if(l.label==='OVRMSG')o.push('OVRMSG:','_OVMSG:');if(l.label==='DIVMSG')o.push('_DIV0M:');if(l.op==='DCL'&&!/^MACRO/.test(l.a[0]||'')){q++;o.push(`\tDB ${l.a.join(',').replace(/^'|'$/g,'"')},0`)}else{const m=/^([\w$]+)\s*=\s*(.*)$/.exec(l.s);if(m&&/^(ERR|NONDSK|DSKERR|DSKER1|LSTERR)/.test(m[1])){const e=m[2].trim();eq.push(`${nm(m[1])} EQU ${/^QQ/.test(e)?q+(/\+1/.test(e)?1:0):expr(e)}`)}}}
{const u=new Map(eq.map(x=>[x.split(' ')[0],x]));eq.length=0;eq.push(...u.values())}while(/MACRO/.test(o[0]))o.shift();
out.push('; ======== エラー文',...eq,'ERRTAB: DB 0',...o,'INTXT:\tDB " in ",0','BRKTXT:\tDB "Break",0');console.log('エラー文',o.filter(x=>/DB/.test(x)).length)}
// ---- 変数（RAM） ----
{const t=rd('GWDATA.ASM').replace(/\r/g,'');const P=parse(t);let seg=false,part=0;const ini=[],ram=[];
const dup=a=>{const m=/^(.*?)\s+DUP\s*\(/i.exec(a);return m?expr(m[1]):null};
let sec=null,rep=0,oct=false;for(const l of P){if(l.op==='.RADIX'){oct=/^8/.test(l.a[0]);continue}if(oct)l.a=l.a.map(a=>/^[0-7]+$/.test(a)?String(parseInt(a,8)):a);if(/^CONSTR\s*=/.test(l.s)){sec='ini';continue}if(l.op==='DSEG'){if(/SEGMENT/i.test(l.a[0])){if(sec==='ini'&&ini.length>20)sec='dup';else if(sec==='done')sec='ram'}else if(sec==='dup')sec='done';continue}if(l.op==='CSEG'){if(/ENDS/i.test(l.a[0]))break;continue}
if(sec==='ini'){let r=1;if(l.op==='REPT'){rep=num(l.a[0]);continue}if(l.op==='ENDM'){rep=0;continue}if(rep){for(let i=0;i<rep;i++)ini.push([null,'DW '+expr(l.a[0])]);continue}
if(l.op==='DB'){for(const a of l.a){const d=dup(a);ini.push([null,d?`DS ${d},0`:'DB '+expr(a)])}}else if(l.op==='DW'||l.op==='ADR')ini.push([null,'DW '+(l.op==='ADR'?/_DV/.test(l.a[0])?'0':expr(l.a[0]).replace(/OVRMSG/,'OVRMSG'):expr(l.a[0]))]);else if(l.op==='INS86')ini.push([null,'DB '+(l.a[0]==='352'?195:201)]);else if(l.op==='RET')ini.push([null,'RET']);else if(l.op==='IN')ini.push([null,'IN A,(0)']);continue}
if(sec==='ram'||sec==='dup'){const m=/^([\w$]+)\s+LABEL\s+WORD/i.exec(l.s);const tgt=sec==='ram'?ram:(ram.dup=ram.dup||[]);if(m){tgt.push(nm(m[1])+':');continue}const q=/^([\w$]+)\s*=\s*(.*)$/.exec(l.s);if(q){if(sec==='ram')tgt.push(`${nm(q[1])} EQU ${expr(q[2])}`);continue}
if(l.op==='DB'||l.op==='DW'){for(const a of l.a){const d=dup(a);tgt.push(`\tDS ${l.op==='DW'?`2*(${d||1})`:d?`(${d})`:1}`)}}else if(l.op==='ADR')tgt.push('\tDS 2');else if(l.op==='INS86'||l.op==='RET')tgt.push('\tDS 1');else if(l.op==='IN')tgt.push('\tDS 2');else if(l.op==='REPT')tgt.rep=num(l.a[0])}}
// USRTAB の REPT 10
const D=ram.dup;const u=D.indexOf('USRTAB:');D.splice(u+1,1,'\tDS 20');
fs.writeFileSync(new URL('../basic/ramini.asm',import.meta.url),['; BASIC の変数の初期値（GWDATA より。生成物）','CONSTR:',...ini.map(x=>'\t'+x[1]),'ENDCNS:'].join('\n')+'\n');
const W=parse(rd('GWRAM.ASM').replace(/\r/g,''));const g=[];for(const l of W){if((l.op==='R'||l.op==='RINIT'||l.op==='R1')&&l.a[1]&&!/^NAME$/i.test(l.a[0]))g.push(l.a[0])}
const NEED={FREFLG:1,INITFG:1,ESCFLG:1,SEMFLG:1,F_EDIT:1,LINLEN:1,CRTWID:1,TRPTBL:3,ONGSBF:1,SOFTKY:1,FILOPT:1,SAVLEN:2,MSWSIZ:2,CSWSIZ:2,KEYSW:1};
fs.writeFileSync(new URL('../basic/ram.asm',import.meta.url),['; BASIC の変数（GWDATA・GWRAM より。生成物）','RAMLOW:',...D,'RAMINE:',...ram,...Object.entries(NEED).flatMap(([k,v])=>[k+':','\tDS '+v])].join('\n')+'\n');console.log('変数の行',D.length,ram.length)}
{const v={PC8A:0,CLMWID:14,NUMLEV:50},keep=[];for(let i=0;i<out.length;i++){const m=/^([\w$?.]+) EQU (.*)$/.exec(out[i]);if(m&&!/^ERR|^NONDSK|^DSK|^LSTERR/.test(m[1])){let e=m[2].replace(/[A-Z_][\w$]*/g,w=>w in v?v[w]:w);let ok=true;try{v[m[1]]=Math.trunc(eval(e))}catch(x){ok=false}if(ok)out[i]='';else keep.push(m[1])}
if(/LD A,LOW\(255\)$/.test(out[i])&&/CALL OUTDO$/.test(out[i+1]||'')){out[i]=out[i+1]=''}}
delete v.PC8A;delete v.BUFOFS;delete v.CURNCY;delete v.CLMWID;delete v.NUMLEV;for(let i=0;i<out.length;i++)for(const[a,b]of PATCH)out[i]=out[i].replace(a,b);console.log('定数',JSON.stringify(v),'式のまま',keep.join(' '));out.splice(4,0,...Object.entries(v).map(([k,x])=>`${k} EQU ${x}`))}
fs.writeFileSync(new URL('../basic/core.asm',import.meta.url),out.join('\n')+'\n');console.log('未対応',left,' 行',out.length);console.log('確認',soft.join(' | '))
