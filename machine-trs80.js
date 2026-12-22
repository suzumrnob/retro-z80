// TRS-80 Model I：64x16 文字、128x48 の点、キーボードの行列、500 ボーのカセット
(()=>{
// 行ごとのキー（番地 3801 3802 3804 3808 3810 3820 3840 3880）
const KM={};['@ABCDEFG','HIJKLMNO','PQRSTUVW','XYZ','01234567','89:;,-./'].forEach((s,r)=>[...s].forEach((c,b)=>KM[c]=[r,b]));
const SH={'!':'1','"':'2','#':'3','$':'4','%':'5','&':'6',"'":'7','(':'8',')':'9','*':':','+':';','<':',','=':'-','>':'.','?':'/','`':'@'};
const SP={Enter:[6,0],Home:[6,1],Escape:[6,2],ArrowUp:[6,3],ArrowDown:[6,4],ArrowLeft:[6,5],Backspace:[6,5],ArrowRight:[6,6],' ':[6,7],Shift:[7,0]};
class Trs80 extends MachineBase{
constructor(h){super(1774080,h);this.mx=new Uint8Array(8);this.down=new Map();this.ff=0;this.latch=0;this.clv=0;this.lpt='';this.mon.sp0=0x42f0;this.mon.monRet=ROMS.trs80.sym.MONRET;this.sym=ROMS.trs80.sym;this.font=this.makeFont();this.own=true}
loadRoms(){this.mem.fill(0,0,0x3800);loadRom(this.mem,'trs80');this.own=true}
rd(a){if(a>=0x3800&&a<0x3c00){let v=0;for(let i=0;i<8;i++)if(a>>i&1)v|=this.mx[i];return v}return this.mem[a]}
wr(a,v){if(a<0x3c00){if(a<0x3800&&!this.protect)this.mem[a]=v;return}this.mem[a]=v}
in(p){p&=255;if(p===0xff){this.poll();return(this.latch?0x80:0)|(this.ff&8?0:0x40)|0x3f}if(p>=0xe0&&p<0xf0){const v=this.devIn(p-0xe0);if(v!==undefined)return v}return 255}
poll(){if(!(this.ff&4)||(this.cass.rec&&this.cpu.cycles-this.cass.lastOut<this.clock*.3))return;this.cass.input(this.cpu.cycles);const l=this.cass.pos;if(l!==this.clv){this.clv=l;this.latch=1}}
out(p,v){p&=255;if(p===0xff){const o=this.ff;this.poll();this.latch=0;if(v&4){if((o&3)!==(v&3)&&((v&3)===1||((o&3)===2&&(v&3)===0)))this.cass.toggle(this.cpu.cycles)}else this.beep((v&3)===1?1:(v&3)===2?-1:0);this.ff=v;if(!(v&4))this.latch=0;return}if(p>=0xe0&&p<0xf0)this.devOut(p-0xe0,v)}
reset(boot){this.disk.reset();this.mon.o='';this.mon.l='';this.mon.act=boot==='mon'?3:0;this.fifo=[];this.brk=false;this.mx.fill(0);this.down.clear();this.ff=0;if(this.own)loadRom(this.mem,'trs80');this.cpu.reset();this.cpu.halted=false}
ready(){return this.idle>200}
makeFont(){const f=new Uint8Array(256*12);for(let c=0;c<256;c++)for(let y=0;y<12;y++){let r=0;if(c>=128){const g=c&63,b=y>>2;r=(g>>(b*2)&1?0xf0:0)|(g>>(b*2+1)&1?0x0f:0)}else{const d=c<32?c+64:c;if(y>=1&&y<9){const v=FONT8[(d-32)*8+y-1]||0;r=v}}f[c*12+y]=r}
const up=[0x18,0x3c,0x7e,0x18,0x18,0x18,0x18,0];for(let i=0;i<8;i++){f[91*12+1+i]=up[i];f[92*12+1+i]=up[7-i]||(i?0x18:0);f[93*12+1+i]=[0,0x10,0x30,0x7f,0x30,0x10,0,0][i];f[94*12+1+i]=[0,8,12,0xfe,12,8,0,0][i]}return f}
draw(px){const m=this.mem,F=this.font,on=rgb(214,236,255),off=rgb(6,9,16),w=this.ff&8;const cur=m[0x4020]|m[0x4021]<<8,show=this.own&&m[0x4022]&&performance.now()%800<480;
for(let r=0;r<16;r++)for(let c=0;c<64;c+=w?2:1){const a=0x3c00+r*64+c;let ch=m[a];if(show&&a===cur)ch=0xbf;for(let y=0;y<12;y++){const b=F[ch*12+y],o=(r*12+y)*512+c*8;if(w)for(let x=0;x<16;x++)px[o+x]=b>>(7-(x>>1))&1?on:off;else for(let x=0;x<8;x++)px[o+x]=b>>(7-x)&1?on:off}}}
// 行列のキーと、打った文字の両方を伝える
keyEvent(e,d){const id=e.code||e.key;let k=SP[e.key],ch=null;if(!k&&e.key.length===1){let c=e.key.toUpperCase(),s=false;if(SH[c]){c=SH[c];s=true}k=KM[c];if(k)ch=s?[7,0]:null}
if(d){if(k){this.down.set(id,[k,ch]);this.scan()}if(e.ctrlKey)return false;const A={ArrowUp:91,ArrowDown:10,ArrowLeft:8,ArrowRight:9,Home:31}[e.key];if(A){this.key(A);return true}return false}
this.down.delete(id);this.scan();return false}
scan(){this.mx.fill(0);for(const[k,s]of this.down.values()){this.mx[k[0]]|=1<<k[1];if(s)this.mx[s[0]]|=1<<s[1]}}
releaseKeys(){this.down.clear();this.mx.fill(0)}}
MACHINES.trs80={id:'trs80',name:'TRS-80 Model I',clock:1774080,files:['rom-trs80.js','samples-trs80.js'],screen:{w:512,h:192,cssW:820,cssH:560},sound:true,boots:[{id:'basic',name:'BASIC'},{id:'mon',name:'モニター'}],ramTop:0x10000,ramBase:0x4000,romBase:0,romMax:0x3000,memStart:0x3c00,asmOrg:0xc000,create:h=>new Trs80(h)};
})();
