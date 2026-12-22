// CPU の検証：node test/cpu.test.mjs <SingleStepTests/z80 の v1> <zexdoc.com（省略可）>
import fs from 'node:fs';import path from 'node:path';import '../cpu.js';
const[sst,zex]=process.argv.slice(2);let bad=0;
if(sst&&sst!=='-'){let n=0;const ms=[];for(const f of fs.readdirSync(sst).filter(f=>f.endsWith('.json')).sort()){const m=new Uint8Array(65536);let ports=[];const bus={rd:a=>m[a],wr:(a,v)=>{m[a]=v},in:()=>{const p=ports.shift();return p?p[1]:255},out:()=>{ports.shift()}};const c=new CPUZ80(bus);let b=0,why='';
for(const t of JSON.parse(fs.readFileSync(path.join(sst,f)))){const i=t.initial,e=t.final;for(const[a,v]of i.ram)m[a]=v;ports=(t.ports||[]).slice();
for(const k of['a','b','c','d','e','h','l','f','ix','iy','sp','pc','i','r','im','iff1','iff2','wz','q'])c[k]=i[k];c.ei=false;c.halted=false;c.nmiReq=false;for(const[k,w]of[['af','a_f_'],['bc','b_c_'],['de','d_e_'],['hl','h_l_']]){c[w.slice(0,2)]=i[k+'_']>>8;c[w.slice(2)]=i[k+'_']&255}
c.cycles=0;c.step();n++;if(/^(dd|fd)$/.test(f.slice(0,2))&&c.cycles<4)c.step();
const d=[];for(const k of['a','b','c','d','e','h','l','f','ix','iy','sp','pc','i','r','im','iff1','iff2','wz'])if(c[k]!==e[k])d.push(k+':'+c[k].toString(16)+'/'+e[k].toString(16));for(const[k,w]of[['af','a_f_'],['bc','b_c_'],['de','d_e_'],['hl','h_l_']])if((c[w.slice(0,2)]<<8|c[w.slice(2)])!==e[k+'_'])d.push(k+'_');
for(const[a,v]of e.ram)if(m[a]!==v)d.push('m'+a.toString(16));if(c.cycles!==t.cycles.length)d.push('cyc:'+c.cycles+'/'+t.cycles.length);if(d.length){b++;why=why||t.name+' '+d.join(' ')}}
if(b){bad++;ms.push(f+' '+b+' '+why)}}
console.log('SingleStepTests:',n,'cases, failing files',bad);ms.slice(0,40).forEach(x=>console.log(' ',x))}
if(zex){const m=new Uint8Array(65536);m.set(fs.readFileSync(zex),0x100);m[6]=0;m[7]=0xf0;m[5]=0xc9;const c=new CPUZ80({rd:a=>m[a],wr:(a,v)=>{m[a]=v},in:()=>255,out(){}});c.pc=0x100;let o='';while(c.pc!==0){if(c.pc===5){if(c.c===2)o+=String.fromCharCode(c.e);else if(c.c===9){let a=c.de;while(m[a]!==36)o+=String.fromCharCode(m[a++])}}c.step()}
const e=(o.match(/ERROR/g)||[]).length,ok=(o.match(/OK/g)||[]).length;console.log(path.basename(zex),'OK',ok,'ERROR',e);if(e){console.log(o);bad++}}
process.exitCode=bad?1:0;
