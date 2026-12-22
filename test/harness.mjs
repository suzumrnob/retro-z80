// 機種を動かして画面の文字を読む共通部分
import fs from 'node:fs';import vm from 'node:vm';import '../cpu.js';import '../asm.js';
const D=new URL('../',import.meta.url);globalThis.performance=globalThis.performance||{now:()=>0};
export function load(files){const src=files.map(f=>fs.readFileSync(new URL(f,D),'utf8')).join('\n;\n');vm.runInThisContext(src.replace(/^const (SAMPLES_\w+|BASIC_\w+|PLM_\w+|C_\w+)=/gm,'globalThis.$1=')+'\n;globalThis.MACHINES=MACHINES;globalThis.FONT8=typeof FONT8==="undefined"?null:FONT8;')}
export function make(id,extra=[]){const base=['devices.js','fonts.js','machines.js'].filter(()=>!globalThis.MACHINES);load(base.length?[...base,'machine-'+id+'.js','rom-'+id+'.js',...extra]:['machine-'+id+'.js','rom-'+id+'.js',...extra]);
const X=MACHINES[id],M=X.create({}),c=new CPUZ80(M);M.cpu=c;M.loadRoms();
const run=(max=4e6)=>{let n=0;M.idle=0;while(n++<max){c.step();if(M.event&&c.cycles>=M.next)M.event();if(M.idle>300&&!M.queued)break}M.frame(c.cycles);return n<max};
const type=(t,max)=>{M.paste(t);return run(max)};return{X,M,c,run,type}}
export function tester(){let n=0,bad=0;return{ok(c,m){n++;if(!c){bad++;console.log('NG',m)}},end(t){console.log(t,n+' 件',bad?'失敗 '+bad:'すべて成功');process.exitCode=bad?1:0}}}
