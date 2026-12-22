import {make,tester} from './harness.mjs';const T=tester();const{X,M,c,run,type}=make('msx',['fonts-kana.js','samples-msx.js']);
const scr=()=>M.text().trimEnd(),has=(s,m)=>T.ok(scr().includes(s),(m||'')+' ['+s+']\n'+scr()),K=(...k)=>{for(const x of k)M.key(x);run()},cls=()=>K(12);
M.reset('basic');run();has('bytes free');has('Ok');console.log(scr());type('PRINT 3*4;SIN(1)\r');has(' 12  .841471');
// 画面での編集
cls();type('PRINT "ABCDEF"');K(29,29,29,8);type('\r');has('\nABCEF','BS');cls();type('PRINT "ABCDEF"');K(29,29,29,127,18);type('x\r');has('\nABCDxF','DEL・INS');
cls();type('NEW\r10 PRINT "OLD"\rLIST\r');K(30,30,28,28,28,28,28,28,28,28,28,28);type('NEW\r');K(12);type('LIST\rRUN\r');has('10 PRINT "NEW"','画面の行を直す');has('\nNEW\n');
cls();type('A$="'+'X'.repeat(100)+'":PRINT LEN(A$)\r');has(' 100','2 行にまたがる入力');K(30,30,30,30);cls();type('10 INPUT "NAME";N$:PRINT "<";N$;">"\rRUN\rTARO\r');has('<TARO>','INPUT は始めた桁から');cls();type('LONG'.repeat(5));K(21);type('PRINT 5\r');T.ok(!scr().includes('LONG')&&scr().includes(' 5'),'Ctrl+U');
type('NEW\r10 PRINT "'+'Y'.repeat(90)+'"\r');cls();type('LIST\r');K(30,30,30);type('\r');cls();type('LIST\r');T.ok(scr().replace(/\n/g,'').includes('Y'.repeat(90)+'"'),'長い行を読み直す');
// スクロール
cls();type('NEW\r10 FOR I=1 TO 60:PRINT "LINE";I:NEXT\rRUN\r');has('LINE 60');T.ok(!scr().includes('LINE 30'),'スクロール');
// 絵の画面
const bg=(p,ms=6e7)=>{M.paste('NEW\r'+p+'\rRUN\r');let n=0;while(n++<ms){c.step();if(c.cycles>=M.next)M.event();if(!M.queued&&n>2e6&&(n&65535)===0&&++bg.k>bg.w)break}},pix=(x,y)=>M.v.fb[y*256+x];
bg.k=0;bg.w=120;bg('10 COLOR 15,4,4:SCREEN 2:LINE(0,0)-(255,191),2:LINE(20,20)-(80,60),4,B:LINE(100,20)-(121,40),6,BF:PSET(200,100),9:PRESET(0,0)\r20 LINE(600,20)-(400,180),1,BF:LINE(-40,120)-(40,120),3:LINE-(40,140),5:PSET(-5,5):CIRCLE(128,96),50,8\r30 LOCATE 24,1:PRINT "XY";:A=POINT(200,100):B=POINT(110,30):C=POINT(255,191)\r40 POKE &HC000,A:POKE &HC001,B:POKE &HC002,C:GOTO 40');
T.ok(M.v.mode===2,'SCREEN 2');T.ok([[0,0,4],[255,191,2],[20,40,4],[100,20,6],[121,40,6],[110,30,6],[99,30,4],[122,30,4],[200,100,9],[40,130,5],[178,96,8],[78,96,8],[128,46,8],[128,146,8]].every(([x,y,k])=>pix(x,y)===k||!console.log('点',x,y,pix(x,y),k)),'点と線と円');T.ok(M.mem.slice(0xc000,0xc003).join()==='9,6,2','POINT '+M.mem.slice(0xc000,0xc003));T.ok([...Array(64).keys()].some(i=>pix(i%8,184+(i>>3))===15),'SCREEN 2 の字');
M.key(3);run();has('Break in 40','止めると文字の画面');T.ok(M.v.mode===1,'SCREEN 0 に戻る');
type('SCREEN 1\r');cls();type('PRINT 5\r');T.ok(M.v.mode===0,'SCREEN 1');has(' 5');type('WIDTH 29\r');type('PRINT STRING$(30,"Z")\r');has('Z'.repeat(29)+'\n');type('WIDTH 32:SCREEN 1,2\r');type('SPRITE$(1)=STRING$(32,255):PUT SPRITE 3,(50,60),9,1:PUT SPRITE 4,(-8,100),7,1:VPOKE &H1800,65:PRINT VPEEK(&H1800)\r');has(' 65');T.ok([...M.v.vram.slice(0x1b0c,0x1b14)].join()==='59,50,4,9,99,24,4,135','スプライトの表 '+M.v.vram.slice(0x1b0c,0x1b14));for(let i=0;i<262*2;i++){M.v.step()}T.ok(pix(50,60)===9&&pix(65,75)===9&&pix(66,75)!==9&&pix(0,100)===7&&pix(7,100)===7&&pix(8,100)!==7,'スプライト');
type('SCREEN 0:COLOR 15,4,4\r');type('CLS:LOCATE 3,5:PRINT "Q";:PRINT SCREEN(3,5);CSRLIN\r');has('Q 81  3','SCREEN・CSRLIN');M.mx[8]=0x80;M.joy=1;type('CLS:PRINT STICK(0);STICK(1);STRIG(0)\r');M.mx[8]=1;type('PRINT STRIG(0)\r');has(' 3  1  0');has('-1');M.mx[8]=0;M.joy=0;
type('PRINT "こんにちは ♥ ガ";ASC("ア")\r');has('177');T.ok(X.dec(X.enc('アガ♥Aが'))==='アカ゛♥Aか゛','文字の番号');
// 曲: 周期の書き込みを調べる
{M.p.q=[];const t0=c.cycles;type('CLS\rPLAY "T120O4L4CEGR>C","O3L2V5CG"\r');has('Ok');const q=M.p.q,ev=[];for(let i=0;i<q.length;i+=3)if(q[i+1]===0&&q[i+2])ev.push([((q[i]-t0)/3579545*60)|0,q[i+2]]);console.log('曲',JSON.stringify(ev));T.ok(ev.length===4&&ev.map(x=>x[1]).join()==='171,83,29,213'&&Math.abs(ev[1][0]-ev[0][0]-30)<2&&Math.abs(ev[3][0]-ev[0][0]-120)<2,'曲の音と長さ');type('PLAY "Z"\r');has('Illegal function call');type('SOUND 0,200:SOUND 7,62:SOUND 8,12\r');const w=new Float32Array(44100);M.p.audio(w,44100,c.cycles);let z=0;for(let i=1;i<w.length;i++)if((w[i]>0)!==(w[i-1]>0))z++;T.ok(Math.abs(z/2-559)<15,'音の高さ '+z/2);type('BEEP\r')}
// カナ
// カセット
type('CLS\rNEW\r10 REM TAPE TEST\r20 PRINT "FROM TAPE"\rCSAVE "PROG1"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);T.ok(M.cass.length>1000,'録音 '+M.cass.length);console.log('テープ',M.cass.seconds(M.cass.length).toFixed(1),'秒');type('NEW\r30 PRINT 2\rCSAVE "PROG2"\r',3e7);c.cycles+=2e6;M.cass.tick(c.cycles);
M.cass.rewind();type('NEW\rCLOAD "PROG2"\r',6e7);has('Skip :PROG1');has('Found:PROG2');type('LIST\r');has('30 PRINT 2');M.cass.rewind();type('CLOAD\rRUN\r',6e7);has('FROM TAPE','CLOAD');
{const w=M.cass.toWav(44100),s=new Float32Array((w.length-44)).map((_,i)=>(w[44+i]-128)/128);M.cass.set(Cassette.fromSamples(s,44100,X.clock));type('NEW\rCLS\rCLOAD\rRUN\r',6e7);has('FROM TAPE','WAV にして戻す')}
M.cass.set(new Uint16Array(0));M.paste('CLOAD\r');for(let i=0;i<3e5;i++)c.step();M.key(3);run();has('Break','CLOAD の中断');
// ディスク
type('NEW\r10 PRINT "D"\rSAVE "D1:PROG"\rNEW\rLOAD "PROG"\rCLS\rLIST\r');has('10 PRINT "D"');M.disk.clip.get=()=>X.enc('10 PRINT "ページ"\n');type('CLS\rLOAD "*",R\r');let g='';M.disk.clip.set=t=>g=X.dec(t);type('SAVE "*",A\r');T.ok(g.includes('10 PRINT "ヘ゜ーシ゛"'),'SAVE * '+g);
for(const s of BASIC_MSX){if(/止める|ゲーム|曲/.test(s.name))continue;M.disk.clip.get=()=>X.enc(s.src);type('CLS\rLOAD "*",R\r',6e7);T.ok(!/ in \d+/.test(scr())&&/Ok/.test(scr()),s.name+'\n'+scr())}
// モニター
type('CLS\rBYE\r');has('MONITOR');type('C000:3E 05 06 03 80 10 FC C9\rL C000\r');has('DJNZ 0C003H');type('K C007\rG C000\r');has('* BREAK');has('BC=00');type('U\r');
for(const s of SAMPLES_MSX)T.ok(!AsmZ80.assemble(s.src).errors.length,s.name+JSON.stringify(AsmZ80.assemble(s.src).errors));for(const[a,v]of AsmZ80.assemble(SAMPLES_MSX[0].src).bytes)M.mem[a]=v;type('G C000\r');has('HELLO, WORLD!');
for(const[a,v]of AsmZ80.assemble(SAMPLES_MSX[1].src).bytes)M.mem[a]=v;M.paste('G C000\r');for(let i=0;i<4e6;i++){c.step();if(c.cycles>=M.next)M.event()}T.ok(new Set(M.v.fb).size>=9,'スプライト 8 枚 '+new Set(M.v.fb).size);M.key(3);run();T.ok(M.v.mode===1,'もどる')
type('Q\r');has('bytes free');M.reset('mon');run();has('MONITOR');
// カートリッジ: C-BIOS の上で動かす
{const g=n=>{for(let i=0;i<n;i++){c.step();if(c.cycles>=M.next)M.event()}},r=AsmZ80.assemble(SAMPLES_MSX[2].src),b=new Uint8Array(0x800).fill(255);for(const[a,v]of r.bytes)b[a-0x4000]=v;M.setCart(b);M.reset('cart');g(2e6);T.ok(M.v.mode===0&&M.text().includes('STARS 000   MISS'),'カートリッジ '+M.text());const x0=M.mem[0xc010];M.mx[8]=0x80;g(3e5);T.ok(M.mem[0xc010]>x0,'矢印');M.mx[8]=0;let k=0;while(M.mem[0xc013]<5&&k++<200)g(1e6);g(3e5);console.log(M.text().split('\n')[0]);T.ok(M.text().includes('GAME OVER'),'終わり');M.setCart(null);M.reset('cart');g(12e6);T.ok(/cartridge/i.test(M.text()+String.fromCharCode(...M.v.vram.slice(0x1800,0x1b00))),'C-BIOS の画面 '+M.text())
const mk=(n,f)=>{const b=new Uint8Array(n);for(let i=0;i<n;i+=0x2000)b[i+5]=i>>13;f.forEach(([a],i)=>b.set([0x32,a&255,a>>8],0x100+i*4));return b},C=(n,f)=>M.setCart(mk(n,f));let q=C(0x20000,[[0x6000],[0x8000],[0xa000]]);q.wr(0x8000,9);T.ok(q.type==='konami'&&q.rd(0x8005)===9&&q.rd(0x4005)===0&&q.rd(0x6005)===1,'コナミ');q=C(0x20000,[[0x6000],[0x6800],[0x7000],[0x7800]]);q.wr(0x7000,7);T.ok(q.type==='ascii8'&&q.rd(0x8005)===7,'ASCII8');q=C(0x20000,[[0x6000],[0x7000],[0x77ff]]);q.wr(0x7000,3);T.ok(q.type==='ascii16'&&q.rd(0xa005)===7,'ASCII16 '+q.type);M.setCart(null);M.reset('mon');run();has('MONITOR')}
const px=new Uint32Array(284*212);M.draw(px);T.ok(new Set(px).size>1,'描画');T.end('MSX');
