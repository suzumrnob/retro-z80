// 予約語表を作る。文 cmd・語 tok・関数 fn・拡張文 ext は [名前, 処理の名前] の並び
export const CMD='END:ENDST FOR NEXT DATA:DATAS INPUT DIM READ LET GOTO RUN IF:IFS RESTORE GOSUB RETURN REM STOP PRINT CLEAR LIST NEW:SCRATH ON:ONGOTO WAIT:FNWAIT DEF POKE CONT OUT:FNOUT LPRINT LLIST WIDTH:WIDTHS ELSE:ELSES TRON:TON TROFF:TOFF SWAP ERASE EDIT ERROR:ERRORS RESUME DELETE AUTO RENUM:RESEQ DEFSTR DEFINT DEFSNG:DEFREA DEFDBL LINE WHILE WEND CALL:CALLS WRITE OPTION RANDOMIZE:RANDOM OPEN CLOSE LOAD MERGE SAVE COLOR CLS SOUND:SOUNDS BEEP:BEEPS PSET PRESET SCREEN LOCATE'.split(' ');
const TOK='TO THEN TAB STEP USR FN SPC NOT ERL ERR STRING$ USING INSTR ~SNG VARPTR CSRLIN POINT OFF INKEY$'.split(' '),OPR='~GREA ~EQUL ~LESS ~PLUS ~MINU ~MULT ~DIV ~EXP AND OR XOR EQV IMP MOD ~IDIV'.split(' ');
const FN='LEFT$ RIGHT$ MID$ SGN INT:VINT ABS:ABSFN SQR RND SIN LOG EXP COS TAN ATN FRE INP:FNINP POS LEN STR$ VAL ASC CHR$ PEEK SPACE$ OCT$:STRO$ HEX$:STRH$ LPOS CINT:FRCINT CSNG:FRCSNG CDBL:FRCDBL FIX:FIXER EOF LOC LOF'.split(' ');
export const EXT='FILES CATALOG:FILES KILL NAME SYSTEM BYE:SYSTEM'.split(' ');
export function wordsAsm({cmd=[],drop=[],ext=[],fn=[],alias={}}={}){const o=[],T={},F=new Set(),X=new Set();const sp=x=>{const i=x.indexOf(':');return i<0?[x,x]:[x.slice(0,i),x.slice(i+1)]};const lab=s=>s.replace(/\$/g,'$');
const C=[...CMD,...cmd].map(sp);let q=128;o.push('; 予約語表（tools/words.mjs の生成物）','STMDSP:');for(const[n,h]of C){T[n]=++q;o.push(`\tDW ${drop.includes(n)?'SNERR':h}`)}o.push(`NUMCMD EQU ${C.length}`);
q++;const E={};for(const n of TOK)T[n]=++q;
const op0=238-7;if(q>=op0-1)throw Error('文が多すぎます '+q);q=op0-1;for(const n of OPR)T[n]=++q;
const FL=[...FN,...fn].map(sp);const FT={};q=128;o.push('FUNDSP:');for(const[n,h]of FL){FT[n]=++q;F.add(n);o.push('\tDW '+h)}
const XL=[...EXT,...ext].map(sp);const XT={};q=128;o.push('STMDSX:');for(const[n,h]of XL){XT[n]=++q;o.push('\tDW '+h)}o.push(`NUMEXT EQU ${XL.length}`);
const byL=(names,get)=>{const m={};for(const n of names){(m[n[0]]=m[n[0]]||[]).push(n)}return m};
const emit=(name,list,val)=>{// 長い語を先に。SPCTAB は RESLST のすぐ後ろに置く約束
const m=byL(list);o.push(`${name[0]}:`);for(let i=0;i<26;i++)o.push(`\tDW ${name[1]}${String.fromCharCode(65+i)}`);o.push(name[2]+':');for(let i=0;i<26;i++){const c=String.fromCharCode(65+i);o.push(`${name[1]}${c}:`);const w=(m[c]||[]).sort((a,b)=>b.length-a.length);for(const n of w){let r=n.slice(1);if(n==='TAB'||n==='SPC')r+='(';const b=[...r].map((x,k)=>x.charCodeAt(0)|(k===r.length-1?128:0));o.push(`\tDB ${b.join(',')},${val(n)}\t;${n}`);if(n==='GOTO')o.push(`\tDB "O"," ","T","O"+128,${T.GOTO}`)}o.push('\tDB 0')}};
const main=[...C.map(x=>x[0]),...TOK,...OPR].filter(n=>n[0]!=='~'&&!drop.includes(n));emit(['ALPTAB','RL_','RESLST'],[...main,...FL.map(x=>x[0])],n=>F.has(n)?FT[n]-128:T[n]);
const t=(c,n)=>`\tDB ${c.charCodeAt(0)+128},${T[n]}`;o.push('SPCTAB:',t('+','~PLUS'),t('-','~MINU'),t('*','~MULT'),t('/','~DIV'),t('^','~EXP'),t('\\','~IDIV'),t("'",'~SNG'),t('>','~GREA'),t('=','~EQUL'),t('<','~LESS'),'\tDB 0');

emit(['ALPTAX','RX_','RESLSX'],XL.map(x=>x[0]),n=>XT[n]);
const eq=(k,v)=>o.push(`${k} EQU ${v}`);for(const[n,v]of Object.entries(T))if(n[0]!=='~')eq('_'+n,v);for(const[n,v]of Object.entries(FT))eq('_'+n,v);
for(const[k,n]of Object.entries({THENTK:'THEN',TABTK:'TAB',STEPTK:'STEP',USRTK:'USR',FNTK:'FN',SPCTK:'SPC',NOTTK:'NOT',ERLTK:'ERL',ERCTK:'ERR',USINTK:'USING',INSRTK:'INSTR',SNGQTK:'~SNG',CLINTK:'CSRLIN',GREATK:'~GREA',EQULTK:'~EQUL',LESSTK:'~LESS',PLUSTK:'~PLUS',MINUTK:'~MINU',MULTK:'~MULT',DIVTK:'~DIV',EXPTK:'~EXP',IDIVTK:'~IDIV'}))eq(k,T[n]);
eq('LSTOPK',T['~IDIV']+1-T['~PLUS']);eq('ONEFUN',FT.LEFT$);eq('MIDTK',FT.MID$);eq('SQRTK',FT.SQR);eq('ATNTK',FT.ATN);eq('LASNUM',FT.LPOS);eq('NUMGFN','(2*MIDTK)-(2*ONEFUN)+1');eq('BOTCON','(SQRTK-ONEFUN)*2');eq('TOPCON','(ATNTK-ONEFUN)*2+1');eq('_RNDFN','_RND-ONEFUN');eq('_DATCO',T.DATA-58);eq('_REMCO',T.REM-58);eq('NMREL',3);eq('_CHRFN','_CHR$-ONEFUN');eq('_CSNGF','_CSNG-ONEFUN');eq('_CDBLF','_CDBL-ONEFUN');return o.join('\n')+'\n'}
