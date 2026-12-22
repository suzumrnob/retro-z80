// 機種の登録簿。機種を足すときは MACHINES に登録する（app.js は変えなくてよい）
//   id name clock files    名前、CPU の速さ、選んだときだけ読むファイル
//   screen {w,h,cssW,cssH} 画面の大きさ
//   boots                  起動の選択肢 [{id,name}]
//   ramBase ramTop romBase romMax romNote hint help tapeHelp tapeNote samples basicSamples memStart asmOrg sources
//   create(host) → M       bus(rd wr in out) と rdm wrm(ROM にも書く) reset(boot) draw(px) key paste frame audio disk mon cass
const MACHINES={};
const rgb=(r,g,b)=>(255<<24|b<<16|g<<8|r)>>>0;
// rom-*.js の中身をメモリに置く
function loadRom(mem,name,put=(a,v)=>{mem[a]=v}){for(const[a,b]of ROMS[name].parts){const s=atob(b);for(let i=0;i<s.length;i++)put(a+i,s.charCodeAt(i))}}
// どの機種でも使う部品：ディスク・モニター・打った文字の列・音
class MachineBase{
constructor(clock,host){this.clock=clock;this.mem=new Uint8Array(65536);this.host=host;this.disk=new DiskController();this.mon=new MonDevice(this);this.cass=new Cassette(clock);this.fifo=[];this.brk=false;this.protect=true;this.snd=[];this.sndT=0;this.lvl=0;this.idle=0}
rdm(a){return this.mem[a]}wrm(a,v){this.mem[a]=v}
paste(t){for(const c of t.replace(/\r\n?|\n/g,'\r'))if(c.charCodeAt(0)<256)this.fifo.push(c.charCodeAt(0))}
key(c){if(c===3||c===27){this.brk=true;this.fifo=[];if(this.waiting)this.fifo.push(3)}else this.fifo.push(c)}
getKey(){if(this.fifo.length){this.idle=0;return this.fifo.shift()}this.idle++;return 0}
getBrk(){const b=this.brk;this.brk=false;return b?1:0}
get queued(){return this.fifo.length>0}
// 共通の装置のポート（base から 16 個）。扱わなければ undefined
devIn(p){if(p<8)return this.disk.in(p);if(p<10)return this.mon.in(p-8);if(p===12)return this.getKey();if(p===13)return this.getBrk()}
devOut(p,v){if(p<8)this.disk.out(p,v);else if(p<10)this.mon.out(p-8,v);else if(p===10)this.mon.load(this.cpu);else if(p===14)this.lpt+=String.fromCharCode(v)}
// 1 ビットの音: 変化した時刻を記録し、audio で波形にする
beep(v){const t=this.cpu.cycles;if(v!==this.lvl){this.snd.push(t,v);this.lvl=v}}
audio(rate){const t1=this.cpu.cycles,t0=this.sndT||t1;this.sndT=t1;const n=Math.min(rate/5|0,Math.round((t1-t0)/this.clock*rate)),b=new Float32Array(Math.max(0,n));const s=this.snd;this.snd=[];if(!s.length){this.sv=this.sv||0;for(let i=0;i<n;i++){this.sv*=.995;b[i]=this.sv}return b}
let k=0,l=this.sl||0,x=this.sv||0,m=this.sm||0;for(let i=0;i<n;i++){const e=t0+(i+1)/rate*this.clock;let acc=0,from=e-this.clock/rate;while(k<s.length&&s[k]<e){acc+=l*(Math.max(from,s[k])-from);from=Math.max(from,s[k]);l=s[k+1];k+=2}acc=(acc+l*(e-from))/(this.clock/rate);m+=(acc-m)*.003;x+=((acc-m)*.25-x)*.5;b[i]=x}while(k<s.length){l=s[k+1];k+=2}this.sl=l;this.sv=x;this.sm=m;return b}
// 実機の ROM を読み込んだとき。打った文字はキーの行列をゆっくり押して伝える
userRom(b,a){this.mem.set(b,a);this.own=false}
frame(t){this.cass.tick(t);if(!this.own&&this.pressChar){if(this.pt>0)this.pt--;else if(this.pd){this.releaseKeys();this.pd=false;this.pt=2}else if(this.fifo.length){this.pressChar(this.fifo.shift());this.pd=true;this.pt=3}}}}
const HELP_MON=o=>`<table>
<tr><td>D 4000 40FF / D</td><td>メモリを見る（範囲は省略できます）/ 続き</td></tr>
<tr><td>4000:3E 41 C9</td><td>書き込む。次の行を「:」で始めると続きに書きます</td></tr>
<tr><td>L 4000 / L</td><td>逆アセンブル / 続き</td></tr>
<tr><td>G 4000 / G</td><td>実行（RET で終わればモニターに戻ります）/ 止まった所から続ける</td></tr>
<tr><td>S 4000 / S</td><td>1 命令だけ実行して、レジスタと次の命令を表示 / 続き</td></tr>
<tr><td>K 4000 / K</td><td>ブレークポイントを置く（8 個まで）/ 一覧</td></tr>
<tr><td>U 4000 / U</td><td>ブレークポイントを外す / 全部外す</td></tr>
<tr><td>R / R HL 1234</td><td>レジスタを見る / 書き換える</td></tr>
<tr><td>M 4000 40FF 5000</td><td>まとめて写す</td></tr>
<tr><td>F 4000 40FF 00</td><td>同じ値で埋める</td></tr>
<tr><td>C D1:</td><td>ディスクの一覧</td></tr>
<tr><td>W NAME 4000 40FF</td><td>機械語を保存</td></tr>
<tr><td>Y NAME / X NAME</td><td>読み込む / 読み込んで実行</td></tr>
${o||''}<tr><td>Q / ?</td><td>BASIC へ / 命令の一覧</td></tr></table>`;
