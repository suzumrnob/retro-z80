// アセンブラの検証：すべての命令を逆アセンブルし、その文字を組み立て直して同じになるか
import '../asm.js';
let n=0,bad=0;const ok=(c,m)=>{n++;if(!c){bad++;console.log('NG',m)}};
const pre=[[],[0xcb],[0xed],[0xdd],[0xfd],[0xdd,0xcb,0x85],[0xfd,0xcb,0x12]],alias=[];
for(const p of pre)for(let op=0;op<256;op++){const b=[...p,op,0x34,0x92,0x56],rd=a=>b[a-0x4000]||0;const d=AsmZ80.dis(rd,0x4000);const r=AsmZ80.assemble(' ORG 4000H\n '+d.t);if(r.errors.length){ok(false,d.t+' '+r.errors[0].msg);continue}const o=[...r.bytes.values()],w=b.slice(0,d.n);
if(o.join()!==w.join()){const d2=AsmZ80.dis(a=>o[a-0x4000]||0,0x4000);ok(d2.t===d.t,`${d.t}: ${w.map(x=>x.toString(16))} -> ${o.map(x=>x.toString(16))}`);alias.push(d.t)}else ok(true)}
const A=s=>{const r=AsmZ80.assemble(s);return r.errors.length?'E:'+r.errors.map(e=>e.line+e.msg):[...r.bytes.values()].map(x=>AsmZ80.hex(x,2)).join(' ')};
for(const[s,w]of[[" ORG 100H\nLP: LD A,'A'\n ld hl,LP+1\n jr LP","3E 41 21 01 01 18 F9"],[' ex af,af\' ; comment\n EXX','08 D9'],[" DB 'It''s',13,\"a,b\",0",'49 74 27 73 0D 61 2C 62 00'],['X EQU Y*2\nY EQU 5\n LD B,X\n SUB A,B\n ADD 3\n JP HL','06 0A 90 C6 03 E9'],[' LD (IX-1),0FFH\n LD (IX),LOW 1234H\n BIT 7,(IY+2)\n RST 38H\n RST 8\n IM 1','DD 36 FF FF DD 36 00 34 FD CB 02 7E FF CF ED 56'],[' IF 1=2\n NOP\n ELSE\n HALT\n ENDIF','76'],[' LD A,(2+3)*2\n LD A,((5))\n LD HL,(5)+1','3E 0A 3A 05 00 21 06 00'],[' OUT (C),0\n IN A,(0FEH)\n LD IXH,3\n SLL B\n SET 1,(IX+1),C','ED 71 DB FE DD 26 03 CB 30 DD CB 01 C9']]){const g=A(s);ok(g===w,JSON.stringify(s)+' → '+g)}
for(const s of[' LD A,HL',' JR 5000H',' FOO 1',' LD A,300',' LD B,X',' LD A,0FG',' DB "あ"']){ok(A(s).startsWith('E:'),'エラーになるはず '+s)}
console.log(n+' 件',bad?'失敗 '+bad:'すべて成功','（別表記 '+alias.length+'）');process.exitCode=bad?1:0;
