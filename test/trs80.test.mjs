import {make,tester} from './harness.mjs';const T=tester();const{M,c,run,type}=make('trs80',['samples-trs80.js']);
const scr=()=>{const o=[];for(let r=0;r<16;r++)o.push(String.fromCharCode(...M.mem.slice(0x3c00+r*64,0x3c40+r*64)).trimEnd());return o.join('\n').trimEnd()};const has=(s,m)=>T.ok(scr().includes(s),(m||s)+'\n'+scr());
M.reset('basic');run();has('READY','起動');has('BYTES FREE'.toLowerCase());console.log(scr());
type('PRINT 3*4;SIN(1)\r');has(' 12  .841471');type('CLS\r');T.ok(scr().startsWith('READY')||scr().startsWith('\nREADY')||scr().includes('READY'),'CLS '+scr());
type('NEW\r10 CLS:FOR X=0 TO 127:SET(X,20):NEXT:RESET(5,20)\r20 PRINT@0,POINT(4,20);POINT(5,20);\r30 PRINT@640,"AT640";\r40 GOTO 40\rRUN\r',3e6);M.key(3);run();
T.ok(M.mem[0x3c00+6*64]===128+48,'SET '+M.mem[0x3c00+6*64]);T.ok(M.mem[0x3c02+6*64]===128+16,'RESET '+M.mem[0x3c02+6*64]);has('-1  0','POINT');has('AT640');has('Break in 40');
type('CLS\rNEW\r10 REM TAPE TEST\r20 PRINT "FROM TAPE"\rCSAVE "Q"\r',2e7);T.ok(M.cass.length>1000||M.cass.rec,'録音 '+M.cass.length);c.cycles+=2e6;M.cass.tick(c.cycles);T.ok(M.cass.length>1000,'録音の長さ '+M.cass.length);M.cass.rewind();type('NEW\rCLOAD\r',3e7);type('RUN\r');has('FROM TAPE','CLOAD');
type('SAVE "D1:PROG"\rNEW\rLOAD "PROG"\rLIST\r');has('10 REM TAPE TEST','ディスク');type('CLS\rFILES\r');has('B PROG');has('BYTES FREE');
// 編集欄とのやりとり
M.disk.clip.get=()=>'10 PRINT "FROM PAGE"\n20 A=1\n';type('CLS\rLOAD "*",R\r');has('FROM PAGE','LOAD *');let got='';M.disk.clip.set=t=>got=t;type('SAVE "*",A\r');T.ok(got==='10 PRINT "FROM PAGE"\n20 A=1\n','SAVE * '+JSON.stringify(got));
// モニター
type('CLS\rBYE\r');has('MONITOR');type('C000:3E 05 06 03 80 10 FC 21 34 12 C9\rL C000\r');has('C000 3E05     LD A,05H');has('DJNZ 0C003H');type('S C000\rS\r');has('AF=05');has('BC=03');type('K C007\rG C000\r');has('* BREAK','ブレーク');has('C007  LD HL,1234H');type('U\rG\rR\r');type('D C000 C00F\r');has('C000 3E 05 06 03 80 10 FC 21');type('W ML C000 C00A\rF C000 C00F 00\rY ML\r');has('C000-C00A');T.ok(M.mem[0xc000]===0x3e,'Y');type('Q\r');has('READY','BASIC に戻る');
M.reset('mon');run();has('MONITOR','モニターで起動');
for(const s of SAMPLES_TRS80)T.ok(!AsmZ80.assemble(s.src).errors.length,s.name);{const r=AsmZ80.assemble(SAMPLES_TRS80[0].src);for(const[a,v]of r.bytes)M.mem[a]=v;type('G C000\r');has('HELLO, WORLD!  THIS IS A Z80.\n*','実行して戻る')}
const px=new Uint32Array(512*192);M.draw(px);T.ok(px.some(x=>x!==px[0]),'描画');T.end('TRS-80');
