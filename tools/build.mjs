// 機種ごとの rom-*.js を作る。node tools/build.mjs [機種...]
import fs from 'node:fs';import {buildBasic,romJs} from './buildbasic.mjs';
const rd=f=>fs.readFileSync(new URL('../basic/'+f,import.meta.url),'utf8');
export const TARGETS={
trs80:{limit:0x37e0,syms:['MONRET','MCHGET','TXTTAB','VARTAB','CURPTR','CURON','WIDE','BASIC','MON'],o:{org:0,core:'4300H',ram:'$',width:64,ok:'READY',head:'RETRO-Z80 BASIC FOR TRS-80\\n(C) MICROSOFT, MIT LICENSE',machine:rd('trs80.asm'),basicAsm:rd('trs80b.asm'),ram2:'TSUM: DS 1\nTWANT: DS 1',words:{drop:['COLOR','SCREEN'],ext:['SET:SETP','RESET:RESETP','CSAVE','CLOAD']}}}};
if(process.argv[1].endsWith('tools/build.mjs')||process.argv[1].endsWith('build.mjs')&&!process.argv[1].includes('tmp'))for(const n of process.argv.length>2?process.argv.slice(2):Object.keys(TARGETS)){const T=TARGETS[n],{r}=buildBasic(T.o);if(r.errors.length){console.log(n,'エラー',r.errors.length);for(const e of r.errors.slice(0,25))console.log(' ',e.line,e.msg,'|',r.lines[e.line-1].trim());process.exitCode=1;continue}
const g=k=>r.sym.get(k),H=v=>v.toString(16).toUpperCase();if(T.limit&&g('LOWEND')>T.limit){console.log(n,'ROM が大きすぎます',H(g('LOWEND')),'>',H(T.limit));process.exitCode=1}
fs.writeFileSync(new URL(`../rom-${n}.js`,import.meta.url),romJs(n,r,T.syms));console.log(n,'下',H(g('LOWEND')),' 本体の終わり',H(g('ROMEND')),' プログラムの場所',H(g('TXTBEG')))}
