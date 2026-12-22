// MZ-80K の表示の番号。英大文字・数字・記号・アルファベットの場所のカナは実機と同じ、ほかは空いた所に置いた独自の配置
export function mzTables(){const to=new Uint8Array(256),used=new Set([0]),put=(c,d)=>{to[c]=d;used.add(d)};
const sym=[0x61,0x62,0x63,0x64,0x65,0x66,0x67,0x68,0x69,0x6b,0x6a,0x2f,0x2a,0x2e,0x2d];sym.forEach((d,i)=>put(0x21+i,d));for(let i=0;i<10;i++)put(0x30+i,0x20+i);[0x4f,0x2c,0x51,0x2b,0x57,0x49].forEach((d,i)=>put(0x3a+i,d));
put(0x40,0x55);for(let i=1;i<27;i++)put(0x40+i,i);[0x52,0x59,0x54,0x50,0x45].forEach((d,i)=>put(0x5b+i,d));
const K='。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン゛゜';[...'チコソシイハキクニマノリモミラセタストカナヒテサンツ'].forEach((c,i)=>put(0xa1+K.indexOf(c),0x81+i));let n=0x9b;for(let i=0;i<63;i++)if(!to[0xa1+i])put(0xa1+i,n++);
for(let i=0;i<26;i++)put(0x61+i,0xc1+i);[0x60,0x7b,0x7c,0x7d,0x7e].forEach((c,i)=>put(c,[0xc0,0xdb,0xdc,0xdd,0xde][i]));put(0x87,0x43);
const free=[];for(let d=0x1b;d<0xf0;d++)if(!used.has(d))free.push(d);for(let c=0x80;c<0xf8;c++)if(!to[c]&&(c<0xa0||c>=0xe0))put(c,free.shift());
const from=new Uint8Array(256).fill(32);for(let c=33;c<256;c++)if(to[c])from[to[c]]=c;from[0]=32;return{to,from}}
export const mzAsm=()=>{const{to,from}=mzTables(),t=(n,a)=>n+':\n'+Array.from({length:16},(_,i)=>'        DB '+[...a.slice(i*16,i*16+16)].join(',')).join('\n')+'\n';return t('CTAB',to)+t('DTAB',from)};
