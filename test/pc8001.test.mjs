import {make,tester} from './harness.mjs';const T=tester();const{X,M,c,run,type}=make('pc8001',['fonts-kana.js','screen80.js','samples-pc8001.js']);
const scr=()=>M.text().trimEnd(),has=(s,m)=>T.ok(scr().includes(s),(m||'')+' ['+s+']\n'+scr()),K=(...k)=>{for(const x of k)M.key(x);run()},cls=()=>K(12);
M.reset('basic');run();has('bytes free');has('Ok');console.log(scr());type('PRINT 3*4;SIN(1)\r');has(' 12  .841471');
const at=(r,co)=>{M.expand();return M.s.at[r*80+co]};
// 画面での編集
cls();type('PRINT "ABCDEF"');K(29,29,29,8);type('\r');has('\nABCEF','BS');cls();type('PRINT "ABCDEF"');K(29,29,29,127,18);type('x\r');has('\nABCDxF','DEL・INS');
cls();type('NEW\r10 PRINT "OLD"\rLIST\r');K(30,30,28,28,28,28,28,28,28,28,28,28);type('NEW\r');K(12);type('LIST\rRUN\r');has('10 PRINT "NEW"','画面の行を直す');has('\nNEW\n');
cls();type('A$="'+'X'.repeat(100)+'":PRINT LEN(A$)\r');has(' 100','2 行にまたがる入力');K(30,30,30,30);cls();type('10 INPUT "NAME";N$:PRINT "<";N$;">"\rRUN\rTARO\r');has('<TARO>','INPUT は始めた桁から');cls();type('LONG'.repeat(5));K(21);type('PRINT 5\r');T.ok(!scr().includes('LONG')&&scr().includes(' 5'),'Ctrl+U');
type('NEW\r10 PRINT "'+'Y'.repeat(90)+'"\r');cls();type('LIST\r');K(30,30,30);type('\r');cls();type('LIST\r');T.ok(scr().replace(/\n/g,'').includes('Y'.repeat(90)+'"'),'長い行を読み直す');
// スクロール
cls();type('NEW\r10 FOR I=1 TO 60:COLOR I MOD 7+1:PRINT "LINE";I:NEXT:COLOR 7\rRUN\r');has('LINE 60');T.ok(!scr().includes('LINE 30'),'スクロール');{const r=M.text().split('\n').findIndex(l=>l==='LINE 58');T.ok((at(r,0)&7)===58%7+1,'色のスクロール')}
// 色は 1 行 20 か所まで
cls();type('NEW\r10 CLS:FOR I=0 TO 30:COLOR I MOD 2+1:PRINT "A";:NEXT:COLOR 7\rRUN\r');T.ok(at(0,18)===1&&at(0,19)===2&&at(0,25)===2,'属性 20 組 '+[at(0,18),at(0,19),at(0,25)]);
// 点と線
type('NEW\r10 CLS:LINE(0,0)-(159,99),2:LINE(10,10)-(40,30),4,B:LINE(50,10)-(60,20),6,BF:PSET(100,50):PRESET(0,0)\r20 LINE(300,10)-(200,90),1,BF:LINE(-20,60)-(20,60),3:LINE-(20,70),5:PSET(-5,5)\r30 LOCATE 20,1:PRINT POINT(0,0);POINT(159,99);POINT(10,20);POINT(40,30);POINT(25,20);POINT(55,15);POINT(100,50);POINT(0,60);POINT(20,70);POINT(200,0)\rRUN\r');has(' 0  2  4  4  0  6  7  3  5 -1','点と線');
type('CLS:LOCATE 3,5:PRINT "Q";:PRINT SCREEN(3,5);CSRLIN\r');has('Q 81  3','SCREEN・CSRLIN');type('WIDTH 40,20\r');type('PRINT "WIDE"\r');has('\nWIDE');T.ok(M.s.rows===20&&!(M.p30&1),'40x20');type('PSET(3,3)\rWIDTH 80,25\r');M.text();T.ok(M.s.rows===25,'80x25');
// カナ
type('PRINT "コンニチハ ♥ ガ";ASC("ア")\r');T.ok(M.mem.subarray(0xf300,0xfeb8).join().includes([0xba,0xdd,0xc6,0xc1,0xca,32,0xe9,32,0xb6,0xde].join()),'カナ');has('177');T.ok(X.dec(X.enc('アガ♥A'))==='アカ゛♥A','文字の番号');
// カセット
type('CLS\rNEW\r10 REM TAPE TEST\r20 PRINT "FROM TAPE"\rCSAVE "PROG1"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);T.ok(M.cass.length>1000,'録音 '+M.cass.length);console.log('テープ',M.cass.seconds(M.cass.length).toFixed(1),'秒');type('NEW\r30 PRINT 2\rCSAVE "PROG2"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);
M.cass.rewind();type('NEW\rCLOAD "PROG2"\r',6e7);has('Skip :PROG1');has('Found:PROG2');type('LIST\r');has('30 PRINT 2');M.cass.rewind();type('CLOAD\rRUN\r',6e7);has('FROM TAPE','CLOAD');
{const w=M.cass.toWav(44100),s=new Float32Array((w.length-44)).map((_,i)=>(w[44+i]-128)/128);M.cass.set(Cassette.fromSamples(s,44100,X.clock));type('NEW\rCLS\rCLOAD\rRUN\r',6e7);has('FROM TAPE','WAV にして戻す')}
M.cass.set(new Uint16Array(0));M.paste('CLOAD\r');for(let i=0;i<3e5;i++)c.step();M.key(3);run();has('Break','CLOAD の中断');
// ディスク
type('NEW\r10 PRINT "D"\rSAVE "D1:PROG"\rNEW\rLOAD "PROG"\rCLS\rLIST\r');has('10 PRINT "D"');M.disk.clip.get=()=>X.enc('10 PRINT "ページ"\n');type('CLS\rLOAD "*",R\r');let g='';M.disk.clip.set=t=>g=X.dec(t);type('SAVE "*",A\r');T.ok(g.includes('10 PRINT "ヘ゜ーシ゛"'),'SAVE * '+g);
for(const s of BASIC_PC8001){if(/止める|ゲーム/.test(s.name))continue;M.disk.clip.get=()=>X.enc(s.src);type('CLS\rLOAD "*",R\r',6e7);T.ok(!/ in \d+/.test(scr())&&/Ok/.test(scr()),s.name+'\n'+scr())}
M.disk.clip.get=()=>X.enc(BASIC_PC8001[3].src);M.audio(44100);M.paste('LOAD "*",R\r');for(let i=0;i<8e6;i++)c.step();M.key(3);run();has('Break');T.ok(M.audio(44100).length>0,'音');type('WIDTH 80,25\rCOLOR 7\r');
// モニター
type('CLS\rBYE\r');has('MONITOR');type('C000:3E 05 06 03 80 10 FC C9\rL C000\r');has('DJNZ 0C003H');type('K C007\rG C000\r');has('* BREAK');has('BC=00');type('U\r');
for(const s of SAMPLES_PC8001)T.ok(!AsmZ80.assemble(s.src).errors.length,s.name+JSON.stringify(AsmZ80.assemble(s.src).errors));for(const s of SAMPLES_PC8001.slice(0,2)){for(const[a,v]of AsmZ80.assemble(s.src).bytes)M.mem[a]=v;type('G C000\r');has(s.name[0]==='ハ'?'HELLO, WORLD!':'A B C D E F G','')}
type('Q\r');has('bytes free');M.reset('mon');run();has('MONITOR');
const px=new Uint32Array(640*200);M.draw(px);T.ok(new Set(px).size>1,'描画');T.end('PC-8001');
