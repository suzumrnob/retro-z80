// CP/M の C: に入れるもの（cpm/ のファイル）と ROM をまとめて rom-cpm.js を作る
import fs from 'node:fs';import zlib from 'node:zlib';import '../asm.js';import '../turbo.js';
const D=new URL('../cpm/',import.meta.url),rd=f=>fs.readFileSync(new URL(f,D));
export const asm=(f,rep=x=>x)=>{const r=AsmZ80.assemble(rep(rd(f)+''));if(r.errors.length)throw Error(f+' '+JSON.stringify(r.errors.slice(0,9)));return r};
const flat=(r,lo,hi)=>{const b=Buffer.alloc(hi-lo);for(const[a,v]of r.bytes)if(a>=lo&&a<hi)b[a-lo]=v;return b};
const rec=b=>Buffer.concat([b,Buffer.alloc(-b.length&127)]);
// TURBO.COM は、入っている Pascal 自身で書いてある
export function turbo(){const T=new URL('../turbo/',import.meta.url),t=n=>fs.readFileSync(new URL(n,T),'utf8'),rt={asm:t('rt.asm').split('\n').map(l=>/^;@/.test(l)?l:l.replace(/\s*;(?=(?:[^"]*"[^"]*")*[^"]*$).*$/,'').replace(/[ \t]+/g,' ')).filter(Boolean).join('\n')+'\n',lib:t('lib.pas').replace(/\{[^}]*\}/g,'')};fs.writeFileSync(new URL('../turbo-rt.js',import.meta.url),'// turbo/rt.asm と turbo/lib.pas をまとめたもの（tools/cpmdisk.mjs の生成物。直接は直さない）\nglobalThis.TPRT='+JSON.stringify(rt)+';\n');globalThis.TPRT=rt;const s=t('turbo.pas'),r=TP.compile(s,{file:'TURBO.PAS'});if(r.errs.length)throw Error('TURBO.PAS '+JSON.stringify(r.errs));console.log('TURBO.COM',r.bin.length,'空き',r.free);return[Buffer.from(r.bin),Buffer.from(s.replace(/\r?\n/g,'\r\n')+'\x1a','latin1')]}
export function build(){const f=new Map();
const bios=asm('bios.asm'),S=n=>bios.sym.get(n);if(S('BIOSTOP')>0xf700)throw Error('BIOS が大きすぎます');
const sys=rec(Buffer.concat([rd('CCPBDOS.SYS'),flat(bios,0xee00,S('BIOSEND'))])),n=sys.length/128;if(n>127)throw Error('システムが大きすぎます');
f.set('*SYSTEM',Buffer.concat([flat(asm('boot.asm',s=>s.replace(/^NREC(\s+)EQU 0/m,'NREC$1EQU '+n)),0x80,0x100),sys]));
const rom=asm('rom.asm');for(const x of['mon','plm80']){const r=asm(x+'.asm');f.set(x.toUpperCase()+'.COM',rec(flat(r,0x100,Math.max(...r.bytes.keys())+1)))}
for(const x of fs.readdirSync(D).sort())if(!/\.asm$|\.SYS$/.test(x)){let b=rd(x);if(/\.(TXT|ASM|C|PLM|H)$/.test(x)&&b.at(-1)!==26)b=Buffer.from(b.toString().replace(/\r?\n/g,'\r\n')+'\x1a','latin1');f.set(x,b)}
{const[c,s]=turbo();f.set('TURBO.COM',c);f.set('TURBO.PAS',s)}
const parts=[];for(const[k,b]of f){const h=Buffer.alloc(5+k.length);h[0]=k.length;h.write(k,1);h.writeUInt32LE(b.length,1+k.length);parts.push(h,b)}
const z=zlib.deflateRawSync(Buffer.concat(parts),{level:9}),hi=Math.max(...rom.bytes.keys())+1;
fs.writeFileSync(new URL('../rom-cpm.js',import.meta.url),`// CP/M のディスクの中身と ROM（tools/cpmdisk.mjs の生成物。直接は直さない）
// CP/M 2.2: Digital Research（2022 年に権利者 DRDOS, Inc. が利用・改変・配布を許可）  BDS C 1.60: Leor Zolman（パブリックドメイン）
// BASIC.COM: Copyright (c) Microsoft Corporation, MIT License (LICENSES/GW-BASIC.txt)
(globalThis.ROMS=globalThis.ROMS||{}).cpm=${JSON.stringify({parts:[[0xf800,flat(rom,0xf800,hi).toString('base64')]],sym:{MONRET:rom.sym.get('MONRET'),DPBASE:S('DPBASE'),ALV:['ALVA','ALVB','ALVC','ALVD','ALVE'].map(S)},files:z.toString('base64')})};
`);console.log('rom-cpm.js',f.size,'ファイル 圧縮後',z.length,' ROM の終わり',hi.toString(16),' BIOS の終わり',S('BIOSTOP').toString(16))}
if(process.argv[1].endsWith('cpmdisk.mjs'))build();
