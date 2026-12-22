// GW-BASIC の中核を Z80 のソース 1 本にまとめる。node tools/gwbasic.mjs <GW-BASIC の場所> [出力]
import fs from 'node:fs';import {convert,parse,expr,nm,num} from './x86toz80.mjs';import '../asm.js';
const dir=process.argv[2],outf=process.argv[3];const rd=f=>fs.readFileSync(`${dir}/${f}`,'latin1');
const out=[];const consts=new Set();
// ---- 予約語表（IBMRES）----
export function words(text){const P=parse(text),tok={},disp={cmd:[],fn:[],x:[]},res=[];let QQ=0,cur=null,cat='cmd',on=true;const eq=[];
for(const l of P){const n=l.a.join(',');
if(/^QQ\s*=/.test(l.s)){const e=l.s.split('=')[1].trim();QQ=/^QQ/.test(e)?QQ+Number(num(e.replace(/^QQ\s*\+/,''))||0):num(e);continue}
const m=/^(\$?[\w$]+)\s*=\s*(.*)$/.exec(l.s);if(m){eq.push([m[1],m[2],QQ]);continue}
if(l.label==='FUNDSP')cat='fn';if(l.label==='STMDSX')cat='x';if(l.label==='STMDSP')cat='cmd';if(/^[A-Z]TAB$/.test(l.label||'')){cur=l.label;res.push({t:cur})}
if(l.op==='R'||l.op==='R2'){const[w,d]=l.a;disp[cat].push(d||w);QQ++;tok[w]=QQ}else if(l.op==='T'){QQ++;tok[n]=QQ}
else if((l.op==='Q'||l.op==='QF')&&cur){res.push({w:n,f:l.op==='QF'})}else if(l.op==='DB'&&cur&&l.a.length)res.push({db:n,l:l.label})
}return{tok,disp,res,eq,QQ}}
if(process.argv[1].endsWith('gwbasic.mjs')){
const W=words(rd('IBMRES.ASM'));console.log('語',Object.keys(W.tok).length,'文',W.disp.cmd.length,'関数',W.disp.fn.length,'拡張',W.disp.x.length,JSON.stringify(W.tok).slice(0,1500));console.log('定数',W.eq.map(x=>x.join('|')).join('  ').slice(0,1500));
const FILES='GWMAIN GWEVAL BIMISC BIPTRG BISTRS BIPRTU FIVEO GWLIST'.split(' ');let bad=0;const all=[];for(const f of FILES){const r=convert(f,rd(f+'.ASM'),{consts});all.push('; ======== '+f,...r.out);bad+=r.bad.filter(b=>!b.soft).length}
const src=all.join('\n');if(outf)fs.writeFileSync(outf,src);
const defs=new Set(),refs=new Map();const KW=new Set('A B C D E H L AF BC DE HL SP NZ Z NC PO PE P M LOW HIGH AND OR XOR NOT MOD SHL SHR'.split(' '));
for(const ln of all){const s=ln.replace(/;.*$/,'').replace(/"[^"]*"/g,'""');const m=/^([\w.?$@]+)(:| EQU)/.exec(s);if(m)defs.add(m[1].toUpperCase())}
for(const ln of all){const s=ln.replace(/;.*$/,'').replace(/"[^"]*"/g,'""').replace(/^[\w.?$@]+(:| EQU)/,'');const m=/^\s+\w+\s+(.*)$/.exec(s);for(const w of((m?m[1]:'').match(/[A-Za-z_?][\w?$@]*/g)||[])){const u=w.toUpperCase();if(!KW.has(u)&&!defs.has(u))refs.set(u,(refs.get(u)||0)+1)}}
const gd=rd('GWDATA.ASM')+rd('GWRAM.ASM');const ram=[],math=[],other=[];const mt=rd('MATH1.ASM')+rd('MATH2.ASM')+rd('NEXT86.ASM');const has=(t,w)=>new RegExp('^'+w.replace(/^_(?=\w)/,'$').replace(/[$?]/g,'\\$&')+'(:|\\s+LABEL|\\s*=)|(R|RINIT)\\s+'+w.replace(/[$?]/g,'\\$&')+',','m').test(t.replace(/\r/g,''));
for(const w of refs.keys())(has(gd,w)?ram:has(mt,w)?math:other).push(w);
console.log('未対応',bad,'定義',defs.size,'\nRAM・文',ram.length,'\n計算',math.length,math.join(' '),'\nその他',other.length,other.map(w=>w+(refs.get(w)>1?'*'+refs.get(w):'')).join(' '))}
