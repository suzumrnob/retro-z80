import {load,tester} from './harness.mjs';import fs from 'node:fs';const T=tester();
load(['devices.js','fonts.js','machines.js']);load(['rom-cpm.js','screen80.js','asm8080.js','plm.js','turbo.js','turbo-rt.js','cpmfs.js','samples-cpm.js','machine-cpm.js']);
const X=MACHINES.cpm,M=X.create({}),c=new CPUZ80(M);M.cpu=c;M.loadRoms();await X.prepare(M);M.disk.seed();
const run=(max=6e7)=>{let n=0;M.idle=0;while(n++<max){c.step();if(M.idle>300&&!M.queued)break}M.frame(c.cycles);if(n>=max)console.log('時間切れ PC=',c.pc.toString(16));return n<max},type=(t,max)=>{M.paste(t);return run(max)};
const scr=()=>M.text().trimEnd(),has=(s,m)=>T.ok(scr().includes(s),(m||'')+' ['+s+']\n'+scr()),cmd=(t,s)=>{M.t.clear();type(t+'\r');for(const x of[].concat(s||[]))has(x,t)};
M.reset('cpm');run();has('61K CP/M 2.2');has('C>');
cmd('DIR',['HELLO    ASM','BASIC    COM','CC       COM']);cmd('STAT','C: R/W, Space:');cmd('A:','A>');cmd('DIR','NO FILE');cmd('C:PIP A:=C:HELLO.ASM[V]','A>');cmd('DIR','HELLO    ASM');cmd('C:','C>');
cmd('ASM HELLO','END OF ASSEMBLY');cmd('LOAD HELLO','BYTES READ');cmd('HELLO','HELLO FROM CP/M 2.2!');cmd('DUMP HELLO.COM','0000 0E 09 11');cmd('DDT HELLO.COM','NEXT  PC');cmd('L100,104',['MVI  C,09','LXI  D']);cmd('G0','C>');
// PL/M・BDS C・SUBMIT
cmd('PLM80 PHELLO','NO ERRORS');cmd('PHELLO','HELLO FROM PL/M-80');cmd('PLM80 PRIMES','NO ERRORS');cmd('PRIMES',['997','COUNT =   168']);cmd('PLM80 WCOUNT','NO ERRORS');cmd('WCOUNT HELLO.ASM','LINES');
for(const[n,w]of[['HELLO','HELLO, WORLD FROM BDS C'],['HANOI',''],['SORT',''],['FIB',''],['SIEVE','']]){cmd('CC '+n,'C>');T.ok(!/error|undefined/i.test(scr()),'CC '+scr());cmd('CLINK '+n,'C>');cmd(n,w);T.ok(!scr().includes('?'),n+scr());console.log(n,JSON.stringify(scr().slice(0,160)))}
M.disk.write(2,0,'T.C',cpmText('#include <stdio.h>\nmain()\n{ printf("SUBMITTED %d\\n",6*7); }\n'));M.disk.submit(['CC T','CLINK T','T']);M.reset('cpm');run();has('SUBMITTED 42','SUBMIT');T.ok(!M.disk.read(0,0,'$$$.SUB'),'$$$.SUB が残る');
M.disk.write(2,0,'T.C',cpmText('main() { x=1; }\n'));M.disk.submit(['CC T','CLINK T','T']);M.reset('cpm');run();has('C>');console.log(scr().slice(-300));
// 動いている間にページから足したファイル
M.disk.write(0,0,'NEW.TXT',cpmText('ADDED BY THE PAGE\n'));cmd('TYPE A:NEW.TXT','ADDED BY THE PAGE');cmd('A:','A>');cmd('C:PIP COPY.TXT=NEW.TXT','A>');T.ok(M.disk.read(0,0,'COPY.TXT')&&cpmUntext(M.disk.read(0,0,'NEW.TXT'))==='ADDED BY THE PAGE\n','上書きされていない');cmd('ERA *.*','(Y/N)?');type('Y\r');cmd('C:','C>');
// 大きいファイル
{const b=new Uint8Array(100000).map((x,i)=>i*7>>3);T.ok(M.disk.write(2,0,'BIG.DAT',b)===0,'BIG');cmd('PIP A:=BIG.DAT[OV]','C>');const r=M.disk.read(0,0,'BIG.DAT');T.ok(r&&b.every((v,i)=>r[i]===v),'BIG の中身');cmd('PIP D:=A:BIG.DAT[OV]','C>');const q=M.disk.read(3,0,'BIG.DAT');T.ok(q&&b.every((v,i)=>q[i]===v),'BIG D:');const im=M.disk.vol.A.img;T.ok(M.disk.vol.A.setImg(im)&&M.disk.read(0,0,'BIG.DAT').length===100096,'イメージ');M.disk.del(2,0,'BIG.DAT');M.disk.format(0);M.disk.format(3);T.ok(!M.disk.list(0).length,'フォーマット')}
// GW-BASIC
M.reset('basic');run();has('bytes free');has('Ok');console.log(scr());const B=(l,w)=>{M.t.clear();for(const x of[].concat(l))type(x+'\r');for(const x of[].concat(w))has(x,[].concat(l).join(' / '))};
B('PRINT 3*4;SIN(1);1#/3',' 12  .841471  .3333333333333333');B(['NEW','10 PRINT "SAVED"','20 A$="X"','SAVE "PROG"','NEW','LOAD "PROG"','LIST','RUN'],['10 PRINT "SAVED"','\nSAVED']);
B(['SAVE "TXT",A','NEW','LOAD "txt"','LIST'],'20 A$="X"');T.ok(cpmUntext(M.disk.read(2,0,'TXT.BAS'))==='10 PRINT "SAVED"\n20 A$="X"\n','文字で保存 '+JSON.stringify(cpmUntext(M.disk.read(2,0,'TXT.BAS'))));T.ok(M.disk.read(2,0,'PROG.BAS')[0]===255,'中間形');
B(['NEW','15 PRINT "MERGED"','MERGE "TXT"','RUN'],'SAVED\nMERGED');B('LOAD "NONE"','File not found');B('LOAD "F:X"','Bad file name');B('SAVE "TOOLONGNAME"','Bad file name');B('SAVE "A*B"','Bad file name');
B('FILES "*.BAS"',['PROG    .BAS','TXT     .BAS']);B('FILES','CC      .COM');B('FILES "A:"','File not found'.slice(0,0));
B(['NAME "TXT.BAS" AS "T2.BAS"','FILES "T*.BAS"'],'T2      .BAS');B('NAME "T2.BAS" AS "PROG.BAS"','already exists');B(['KILL "T2.BAS"','KILL "T2.BAS"'],'File not found');
B(['NEW','10 OPEN "DATA.TXT" FOR OUTPUT AS #1:FOR I=1 TO 300:PRINT #1,"LINE";I:NEXT:CLOSE','20 OPEN "DATA.TXT" FOR APPEND AS #1:PRINT #1,"LAST":CLOSE','30 OPEN "DATA.TXT" FOR INPUT AS #1:OPEN "A:OUT.TXT" FOR OUTPUT AS #2','40 IF EOF(1) THEN 60','50 LINE INPUT #1,A$:N=N+1:PRINT #2,A$:GOTO 40','60 PRINT N;A$;LOF(1)>3000:CLOSE','RUN'],' 301 LAST-1');
T.ok(cpmUntext(M.disk.read(0,0,'OUT.TXT'))===cpmUntext(M.disk.read(2,0,'DATA.TXT')),'写したファイル');
B(['NEW','10 OPEN "O",1,"D2":WRITE #1,"A,B",12,-3.5:CLOSE','20 OPEN "I",1,"D2":INPUT #1,A$,B,C:PRINT A$;B;C:CLOSE','30 FOR K=1 TO 40:OPEN "D2" FOR APPEND AS #3:PRINT #3,"0123456789012":CLOSE:NEXT','40 OPEN "D2" FOR INPUT AS #1:WHILE NOT EOF(1):LINE INPUT #1,X$:N=N+1:WEND:PRINT N;X$','RUN'],['A,B 12 -3.5',' 41 0123456789012']);
B(['NEW','10 CLS:LINE(0,0)-(159,99),2:LINE(10,10)-(40,30),4,B:LINE(50,10)-(60,20),6,BF:PSET(100,50):PRESET(0,0)','20 LINE(300,10)-(200,90),1,BF:LINE(-20,60)-(20,60),3:LINE-(20,70),5:PSET(-5,5)','30 LOCATE 20,1:PRINT POINT(0,0);POINT(159,99);POINT(10,20);POINT(40,30);POINT(25,20);POINT(55,15);POINT(100,50);POINT(0,60);POINT(20,70);POINT(200,0)','RUN'],' 0  2  4  4  0  6  7  3  5 -1');
B(['NEW','10 GOTO 10'],'');M.t.clear();M.paste('RUN\r');for(let i=0;i<3e5;i++)c.step();M.key(3);run();has('Break in 10','Ctrl+C');B(['COLOR 2','PRINT "RED"'],'RED');T.ok([...M.t.ch.keys()].some(i=>M.t.ch[i]===82&&(M.t.at[i]&7)===2),'色');B(['COLOR 7','SYSTEM'],'C>');
cmd('BASIC KUKU','81');type('SYSTEM\r');has('C>');
for(const s of BASIC_CPM.slice(1,4)){cmd('BASIC '+s.file.replace('.BAS',''),'Ok');T.ok(!/ in \d+/.test(scr()),s.name+scr());type('SYSTEM\r')}
// アセンブラのサンプル
for(const s of SAMPLES_CPM){const r=AsmZ80.assemble(s.src);T.ok(!r.errors.length,s.name+JSON.stringify(r.errors));const hi=Math.max(...r.bytes.keys()),b=new Uint8Array(hi-255);for(const[a,v]of r.bytes)b[a-256]=v;const n=s.file.replace('.ASM','');M.disk.write(2,0,n+'.COM',b);cmd(n,'C>');console.log(n,JSON.stringify(scr().slice(0,80)))}
// モニター
cmd('MON','MONITOR');cmd('0200:3E 05 06 03 80 10 FC C9','*');cmd('L 0200',['LD A,05H','DJNZ']);cmd('K 0207','0207');cmd('G 0200',['* BREAK','BC=00']);cmd('U','*');cmd('C C:',['BASIC.COM','K FREE']);cmd('W TEST.COM 0200 0207','*');T.ok(M.disk.read(2,0,'TEST.COM').length===128,'W');cmd('Q','C>');cmd('DIR TEST.COM','TEST     COM');M.reset('mon');run();has('MONITOR');
// 画面の制御
const t=M.t;const P=s=>{for(const x of s)t.put(x.charCodeAt(0))};t.clear();P('\x1b=\x25\x2aX\x1b[2;3HY\x1b[31;7mR\x1b[0m\x1b[5;1HAB\x1b[1D\x1b[K');T.ok(M.text().split('\n')[5][10]==='X'&&M.text().split('\n')[1][2]==='Y','カーソル');T.ok(t.at[83]===(2|8),'属性 '+t.at[83]);T.ok(M.text().split('\n')[4]==='A','行末まで消す');
const px=new Uint32Array(640*200);M.draw(px);T.ok(new Set(px).size>=3,'描画');T.end('CP/M');
