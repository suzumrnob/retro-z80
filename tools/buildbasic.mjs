// 機種ごとの BASIC を組み立てる
import fs from 'node:fs';import '../asm.js';import {expand} from './mbf.mjs';import {wordsAsm} from './words.mjs';
const rd=f=>fs.readFileSync(new URL('../basic/'+f,import.meta.url),'utf8');
// ディスク装置のポートの代わりに、機種側の関数を呼ぶ形にする (CP/M)
const dk=t=>t.replace(/OUT \(DK([CPDX])\),A/g,'CALL DKO$1').replace(/IN A,\(DKD\+4\)/g,'CALL DKIM').replace(/IN A,\(DK([CPDX])\)/g,'CALL DKI$1');
export function buildBasic({org,ram,txt,equ='',machine,words={},head='RETRO-Z80 BASIC\\n(c) Microsoft Corp. MIT License',ok='Ok',width=80,ram2='',core='',basicAsm='',dkcall=false,ram1='',fix=x=>x}){
const src=[equ,`SCRWID EQU ${width}`,'LINLN EQU 80','LPTLEN EQU 132','CLMWID EQU 14','BUFLEN EQU 255','NAMLEN EQU 40','NUMLEV EQU 110','STRSIZ EQU 3','NUMTMP EQU 10','NUMTRP EQU 1','LNCMPS EQU 112','NCMPOS EQU 56','CPMWRM EQU 0','GW EQU 1','CONTO EQU 15','BUFOFS EQU 2','KBFLEN EQU 318','CURNCY EQU 36','FNAML EQU 33',
` ORG ${org}`,machine,dkcall?dk(rd('glue.asm')):rd('glue.asm'),`HEDING: DB "${head.replace(/\\n/g,'",13,10,"')}",13,10,0`,`REDDY: DB "${ok}",13,10,0`,wordsAsm(words),expand(['math1.asm','math2.asm','math3.asm','math4.asm'].map(rd).join('\n')),rd('ramini.asm'),basicAsm,'LOWEND:',core?` ORG ${core}`:'',fix(rd('core.asm')),'ROMEND:',` ORG ${ram}`,ram1,rd('ram.asm'),rd('mathram.asm'),rd('glueram.asm'),ram2,'RAMEND:',txt?`TXTBEG EQU ${txt}`:'TXTBEG EQU RAMEND'].join('\n');
return{src,r:AsmZ80.assemble(src)}}

// 組み立てた結果を、ページで読む JS にする。続いた番地ごとに分けて base64 にする
export function romJs(name,r,syms){const a=[...r.bytes.keys()].sort((x,y)=>x-y),parts=[];let i=0;while(i<a.length){const s=a[i];let e=s;while(i+1<a.length&&a[i+1]-e<=16){i++;e=a[i]}i++;const b=Buffer.alloc(e-s+1);for(let k=s;k<=e;k++)b[k-s]=r.bytes.get(k)||0;parts.push([s,b.toString('base64')])}
const S={};for(const n of syms){if(!r.sym.has(n))throw Error('記号がありません '+n);S[n]=r.sym.get(n)}return`// ${name} のファームウェアと BASIC（tools/build.mjs の生成物。直接は直さない）\n// BASIC: Copyright (c) Microsoft Corporation, MIT License (LICENSES/GW-BASIC.txt)\n(globalThis.ROMS=globalThis.ROMS||{})[${JSON.stringify(name)}]=${JSON.stringify({parts,sym:S})};\n`}
