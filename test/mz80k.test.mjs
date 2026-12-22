import {make,tester} from './harness.mjs';const T=tester();const{X,M,c,run,type}=make('mz80k',['fonts-kana.js','samples-mz80k.js']);
const scr=()=>M.text().trimEnd(),has=(s,m)=>T.ok(scr().includes(s),(m||'')+' ['+s+']\n'+scr()),K=(...k)=>{for(const x of k)M.key(x);run()},cls=()=>K(12);
M.reset('basic');run();has('bytes free');has('Ready');console.log(scr());type('PRINT 3*4;SIN(1)\r');has(' 12  .841471');
// 画面での編集
cls();type('PRINT "ABCDEF"');K(29,29,29,8);type('\r');has('\nABCEF','BS');cls();type('PRINT "ABCDEF"');K(29,29,29,127,18);type('x\r');has('\nABCDxF','DEL・INS');
cls();type('NEW\r10 PRINT "OLD"\rLIST\r');K(30,30,28,28,28,28,28,28,28,28,28,28);type('NEW\r');K(12);type('LIST\rRUN\r');has('10 PRINT "NEW"','画面の行を直す');has('\nNEW\n');
cls();type('A$="'+'X'.repeat(100)+'":PRINT LEN(A$)\r');has(' 100','2 行にまたがる入力');K(30,30,30,30);cls();type('10 INPUT "NAME";N$:PRINT "<";N$;">"\rRUN\rTARO\r');has('<TARO>','INPUT は始めた桁から');cls();type('LONG'.repeat(5));K(21);type('PRINT 5\r');T.ok(!scr().includes('LONG')&&scr().includes(' 5'),'Ctrl+U');
type('NEW\r10 PRINT "'+'Y'.repeat(90)+'"\r');cls();type('LIST\r');K(30,30,30);type('\r');cls();type('LIST\r');T.ok(scr().replace(/\n/g,'').includes('Y'.repeat(90)+'"'),'長い行を読み直す');
// スクロール
cls();type('NEW\r10 FOR I=1 TO 60:PRINT "LINE";I:NEXT\rRUN\r');has('LINE 60');T.ok(!scr().includes('LINE 30'),'スクロール');
type('NEW\r10 CLS:LINE(0,0)-(79,49):LINE(10,10)-(40,30),1,B:LINE(50,10)-(60,20),1,BF:SET(70,30):RESET(0,0)\r20 LINE(300,10)-(200,40),1,BF:LINE(-20,40)-(20,40):LINE-(20,45):PSET(-5,5)\r30 LOCATE 24,1:PRINT POINT(0,0);POINT(79,49);POINT(10,20);POINT(40,30);POINT(25,20);POINT(55,15);POINT(70,30);POINT(0,40);POINT(20,45);POINT(200,0)\rRUN\r');has(' 0  1  1  1  0  1  1  1  1 -1','点と線');
type('CLS:LOCATE 3,5:PRINT "Q";:PRINT SCREEN(3,5);CSRLIN\r');has('Q 81  3','SCREEN・CSRLIN');
// カナ
type('PRINT "コンニチハ ♥ ガ";ASC("ア")\r');has('177');T.ok(X.dec(X.enc('アガ♥A'))==='アカ゛♥A','文字の番号');{const t=M.sym.CTAB,D=c=>M.mem[t+c];T.ok(D(65)===1&&D(48)===0x20&&D(0xc1)===0x81&&new Set(M.mem.slice(t+33,t+248)).size>210,'表示の番号の表 '+new Set(M.mem.slice(t+33,t+248)).size);type('CLS\rPRINT "abc{~}"\r');has('abc{~}')}
// カセット
type('CLS\rNEW\r10 REM TAPE TEST\r20 PRINT "FROM TAPE"\rCSAVE "PROG1"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);T.ok(M.cass.length>1000,'録音 '+M.cass.length);console.log('テープ',M.cass.seconds(M.cass.length).toFixed(1),'秒');type('NEW\r30 PRINT 2\rCSAVE "PROG2"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);
M.cass.rewind();type('NEW\rCLOAD "PROG2"\r',6e7);has('Skip :PROG1');has('Found:PROG2');type('LIST\r');has('30 PRINT 2');M.cass.rewind();type('CLOAD\rRUN\r',6e7);has('FROM TAPE','CLOAD');
{const w=M.cass.toWav(44100),s=new Float32Array((w.length-44)).map((_,i)=>(w[44+i]-128)/128);for(const lv of[0])for(const rate of[44100,48000]){M.cass.rewind();const w=M.cass.toWav(rate),s=new Float32Array((w.length-44)).map((_,i)=>(w[44+i]-128)/128);M.cass.set(Cassette.fromSamples(s,rate,X.clock));M.cass.level=lv;type('NEW\rCLS\rCLOAD\rRUN\r',6e7);has('FROM TAPE','WAV にして戻す '+lv+' '+rate)}}
M.cass.set(new Uint16Array(0));M.paste('CLOAD\r');for(let i=0;i<3e5;i++)c.step();M.key(3);run();has('Break','CLOAD の中断');
// ディスク
type('NEW\r10 PRINT "D"\rSAVE "D1:PROG"\rNEW\rLOAD "PROG"\rCLS\rLIST\r');has('10 PRINT "D"');M.disk.clip.get=()=>X.enc('10 PRINT "ページ"\n');type('CLS\rLOAD "*",R\r');let g='';M.disk.clip.set=t=>g=X.dec(t);type('SAVE "*",A\r');T.ok(g.includes('10 PRINT "ヘ゜ーシ゛"'),'SAVE * '+g);
for(const s of BASIC_MZ80K){if(/止める|ゲーム/.test(s.name))continue;M.disk.clip.get=()=>X.enc(s.src);type('CLS\rLOAD "*",R\r',6e7);T.ok(!/ in \d+/.test(scr())&&/Ready/.test(scr()),s.name+'\n'+scr())}
M.disk.clip.get=()=>X.enc(BASIC_MZ80K[3].src);M.audio(44100);M.paste('LOAD "*",R\r');for(let i=0;i<8e6;i++)c.step();M.key(3);run();has('Break');T.ok(M.audio(44100).length>0,'音');T.ok(M.ev.length===0,'音の記録');
// 音の高さと長さ
{M.ev=[];const t0=c.cycles;type('CLS\rSOUND 440,25\r');const e=M.ev;T.ok(Math.abs(e.find(x=>x>300&&x<1e4)-440)<2,'440Hz '+e);M.ev=[];const p=[];type('TEMPO 4:MUSIC "C5#C+C-CR5A"\r');for(let i=0;i<M.ev.length;i+=2)p.push(M.ev[i+1]|0,((M.ev[i+2]-M.ev[i])/2000)|0);console.log('曲',p.join(' '));T.ok([261,277,523,130,440].every(f=>p.some(x=>Math.abs(x-f)<3)),'曲の音 '+p);type('MUSIC "X"\r');has('Illegal function call')}
// モニター
type('CLS\rBYE\r');has('MONITOR');type('C000:3E 05 06 03 80 10 FC C9\rL C000\r');has('DJNZ 0C003H');type('K C007\rG C000\r');has('* BREAK');has('BC=00');type('U\r');
for(const s of SAMPLES_MZ80K)T.ok(!AsmZ80.assemble(s.src).errors.length,s.name+JSON.stringify(AsmZ80.assemble(s.src).errors));for(const s of SAMPLES_MZ80K.slice(0,2)){for(const[a,v]of AsmZ80.assemble(s.src).bytes)M.mem[a]=v;type('G C000\r');has(s.name[0]==='ハ'?'HELLO, WORLD!':'A B C D E F G','')}
type('C000:3E 41 C3 12 00\r');M.key(12);run();type('G C000\r');has('G C000\nA\n*','行の途中で終わったら改行');{for(const[a,v]of AsmZ80.assemble(SAMPLES_MZ80K[0].src).bytes)M.mem[a]=v;type('G C000\r');has('THIS IS A Z80.\n*','ハローのあとの改行')}type('Q\r');has('bytes free');M.reset('mon');run();has('MONITOR');
const px=new Uint32Array(320*200);M.draw(px);T.ok(new Set(px).size>1,'描画');T.end('MZ-80K');
