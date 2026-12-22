; ============================================================
; BASIC と機種をつなぐ層（オリジナル）
; 機種側が用意するもの (どれも BC DE HL IX IY を変えない):
;   MCHPUT A の文字を画面へ   MCHGET キーを待って A へ   MCHSNS キーがあれば A へ、なければ 0
;   MBREAK 中断キーが押されていれば NZ   MLPT A をプリンタへ
;   MCLS 画面消去   MINIT 起動時   MEXIT モニターへ   MLINE 1 行入力 (HL=BUF、中断ならキャリー)
;   MEMTOP 使えるメモリの上端
; ディスク装置のポート: DKC 命令/結果  DKP 名前  DKD データ  DKX 通り道/終わり
; ============================================================
OPTAB:  DB 121,121,124,124,127,80,70,60,50,40,122,123
FRCTBL: DW FRCDBL,0,FRCINT,CHKSTR,FRCSNG
DBLDSP: DW DADD,DSUB,DMULT,DDIV,DCOMP
OPCNT   EQU 4
SNGDSP: DW FADD,FSUB,FMULT,FDIV,FCOMP
INTDSP: DW IADD,ISUB,IMULT,INTDIV,ICOMP
; ---- 変換した本体が使う小物 ----
LDHLHL: PUSH AF
        LD A,(HL)
        INC HL
        LD H,(HL)
        LD L,A
        POP AF
        RET
CPHLBC: PUSH DE
        LD D,B
        LD E,C
        CALL CPHLDE
        POP DE
        RET
CPHLDE: OR A
        SBC HL,DE
        PUSH AF
        ADD HL,DE
        POP AF
        RET
CPFTHL: PUSH DE         ;(FRETOP)-HL
        EX DE,HL
        LD HL,(FRETOP)
        OR A
        SBC HL,DE
        EX DE,HL
        POP DE
        RET
TSTDE:  INC D
        DEC D
        RET NZ
        INC E
        DEC E
        RET
TSTHL:  INC H
        DEC H
        RET NZ
        INC L
        DEC L
        RET
POPFLG: EX (SP),HL      ;フラグだけ戻す (A は変えない)
        LD (GTMP),HL
        LD (GTMPA),A
        POP HL
        POP AF
        LD A,(GTMPA)
        PUSH HL
        LD HL,(GTMP)
        EX (SP),HL
        RET
POPACC: LD (GTMP),HL    ;A だけ戻す (フラグは変えない)
        POP HL
        EX (SP),HL
        LD A,H
        LD HL,(GTMP)
        RET
NOTHL:  LD A,H
        CPL
        LD H,A
        LD A,L
        CPL
        LD L,A
        RET
ORHLDE: LD A,H
        OR D
        LD H,A
        LD A,L
        OR E
        LD L,A
        RET
ANDHLDE: LD A,H
        AND D
        LD H,A
        LD A,L
        AND E
        LD L,A
        RET
XORHLDE: LD A,H
        XOR D
        LD H,A
        LD A,L
        XOR E
        LD L,A
        RET
; ---- あふれと 0 で割ったときの知らせ (FLGOVC=0 なら毎回、1 なら 1 度だけ) ----
MDV0:   LD HL,_DIV0M
        JR OVMS1
MOVERR: LD HL,_OVMSG
OVMS1:  LD (OVERRI),HL
        PUSH BC
        PUSH DE
        LD A,(FLGOVC)
        OR A
        JR Z,OVMS2
        DEC A
        JR NZ,OVMS3
        LD A,2
        LD (FLGOVC),A
OVMS2:  LD HL,(ONELIN)  ;ON ERROR で受けるなら本物のエラーに
        LD A,H
        OR L
        JR NZ,OVMS4
        LD HL,(OVERRI)
        CALL STROUT
        CALL CRDO
OVMS3:  POP DE
        POP BC
        RET
OVMS4:  LD HL,(OVERRI)
        LD DE,_DIV0M
        CALL CPHLDE
        JP Z,DV0ERR
        JP OVERR
; ============================================================
; 起動
; ============================================================
BASIC:
INIT:   LD SP,BUF+128
        LD HL,RAMLOW    ;変数を 0 に
        LD DE,RAMLOW+1
        LD BC,TSTACK-RAMLOW
        LD (HL),0
        LDIR
        LD HL,CONSTR
        LD DE,RAMLOW
        LD BC,ENDCNS-CONSTR
        LDIR
        CALL MINIT
        LD A,':'
        LD (KBUF-1),A
        LD A,','
        LD (BUFMIN),A
        LD HL,PRMSTK
        LD (PRMPRV),HL
        LD HL,TEMPST
        LD (TEMPPT),HL
        CALL MEMTOP     ;HL=使える上端
        LD (MAXMEM),HL
        LD (TOPMEM),HL
        LD DE,-440      ;スタックは 440 バイト
        ADD HL,DE
        LD (STKLOW),HL
        LD (FILTAB),HL
        DEC HL
        LD (HL),0
        DEC HL
        LD (MEMSIZ),HL
        LD (FRETOP),HL
        LD HL,TXTBEG
        LD (HL),0
        INC HL
        LD (TXTTAB),HL
        LD A,SCRWID
        LD (LINLEN),A
        CALL SETCLM
        CALL SCRTCH
        CALL MCLS
        LD HL,HEDING
        CALL STROUT
        LD HL,(FRETOP)
        LD DE,(STREND)
        OR A
        SBC HL,DE
        CALL LINPRT
        LD HL,WORDS
        CALL STROUT
        LD A,0FFH
        LD (INITFG),A
        JP READY
SETCLM: LD B,A          ;コンマで進む最後の桁
        XOR A
SETCL1: LD C,A
        ADD A,14
        JR C,SETCL2
        CP B
        JR C,SETCL1
SETCL2: LD A,C
        SUB 14
        JR NC,SETCL3
        XOR A
SETCL3: LD (CLMLST),A
        RET
WORDS:  DB " bytes free",13,10,0
CMDERR: JP READY
SYSTEM: RET NZ
        CALL CLSALL
SYSTME: JP MEXIT
; ============================================================
; 出力
; ============================================================
OUTCH1: CP 10
OUTDO:  PUSH AF
        LD A,(PRTFLG)
        OR A
        JR NZ,OUTLPT
        LD A,(PTRFIL)
        OR A
        JR NZ,OUTFIL
        LD A,(CNTOFL)
        OR A
        JR NZ,OUTDOX
        POP AF
        PUSH AF
        PUSH HL
        LD HL,TTYPOS
        CALL COLUMN
        POP HL
        CALL MCHPUT
OUTDOX: POP AF
        RET
OUTLPT: POP AF
        PUSH AF
        PUSH HL
        LD HL,LPTPOS
        CALL COLUMN
        POP HL
        CALL MLPT
        POP AF
        RET
OUTFIL: OUT (DKX),A
        POP AF
        PUSH AF
        OUT (DKD),A
        PUSH HL
        CALL FPOSP
        CALL COLUMN
        POP HL
        IN A,(DKC)
        OR A
        JP NZ,DKERR
        POP AF
        RET
; 桁の位置を数える (HL=数える所、A=文字)
COLUMN: CP 13
        JR Z,COLUM1
        CP 8
        JR Z,COLUM2
        CP 32
        RET C
        INC (HL)
        RET
COLUM1: LD (HL),0
        RET
COLUM2: INC (HL)
        DEC (HL)
        RET Z
        DEC (HL)
        RET
FPOSP:  PUSH AF         ;いまのファイルの桁の番地
        LD A,(PTRFIL)
        LD HL,FPOS
        ADD A,L
        LD L,A
        JR NC,FPOSP1
        INC H
FPOSP1: POP AF
        RET
; いまの出力先の桁 → A
CURPOS: LD A,(PRTFLG)
        OR A
        LD A,(LPTPOS)
        RET NZ
        LD A,(PTRFIL)
        OR A
        LD A,(TTYPOS)
        RET Z
        PUSH HL
        CALL FPOSP
        LD A,(HL)
        POP HL
        RET
CRDONZ: CALL CURPOS
        OR A
        RET Z
CRDO:   LD A,13
        CALL OUTDO
        LD A,(PTRFIL)   ;ファイルの行の終わりは CR だけ
        OR A
        JR NZ,CRFIN
        LD A,10
        CALL OUTDO
CRFIN:  XOR A
        RET
CALTTY: JP OUTDO
FINLPT: XOR A           ;プリンタの行を終わらせる
        LD (PRTFLG),A
        LD A,(LPTPOS)
        OR A
        RET Z
        LD A,1
        LD (PRTFLG),A
        CALL CRDO
        XOR A
        LD (PRTFLG),A
        RET
FINPRT: XOR A
        LD (PRTFLG),A
        PUSH HL
        LD H,A
        LD L,A
        LD (PTRFIL),HL
        POP HL
        RET
PRGFIN: CALL FINPRT
        LD A,(LODFIL)
        OR A
        RET Z
        XOR A
        LD (LODFIL),A
        OUT (DKX),A
        LD A,3
        OUT (DKC),A
        RET
POS:    LD A,(TTYPOS)
        INC A
        JP SNGFLT
LPOS:   LD A,(LPTPOS)
        INC A
        JP SNGFLT
; WIDTH n
WIDTHS: CALL GETBYT
        CP 14
        JP C,FCERR
        LD (LINLEN),A
        PUSH HL
        CALL SETCLM
        POP HL
        LD A,(LINLEN)
        JP MWIDTH
; ============================================================
; 入力
; ============================================================
PINLIN: LD A,(LODFIL)
        OR A
        JP NZ,FILLIN
QINLIN:
SINLIN: LD HL,BUF
        CALL MLINE
        PUSH AF
        LD A,(SEMFLG)
        OR A
        JR NZ,SINLI1
        CALL CRDO
        JR SINLI2
SINLI1: XOR A
        LD (SEMFLG),A
SINLI2: POP AF
        LD HL,BUF-1
        RET
; 標準の 1 行入力 (画面エディタのない機種用)
STDLIN: LD B,0
STDLI1: CALL MCHGET
        CP 3
        JR Z,STDBRK
        CP 13
        JR Z,STDEND
        CP 8
        JR Z,STDBS
        CP 127
        JR Z,STDBS
        CP 21
        JR Z,STDCAN
        CP 9
        JR Z,STDPUT
        CP 32
        JR C,STDLI1
STDPUT: LD C,A
        LD A,B
        CP 254
        JR NC,STDLI1
        LD (HL),C
        INC HL
        INC B
        LD A,C
        CALL OUTDO
        JR STDLI1
STDBS:  LD A,B
        OR A
        JR Z,STDLI1
        CALL STDDEL
        JR STDLI1
STDCAN: LD A,B
        OR A
        JR Z,STDLI1
        CALL STDDEL
        JR STDCAN
STDDEL: DEC HL
        DEC B
        LD A,8
        CALL OUTDO
        LD A,32
        CALL OUTDO
        LD A,8
        JP OUTDO
STDEND: LD (HL),0
        OR A
        RET
STDBRK: LD (HL),0
        SCF
        RET
SCNSEM: CP ';'          ;INPUT; は改行しない
        JR NZ,SCNSE1
        LD (SEMFLG),A
        JP CHRGTR
SCNSE1: PUSH AF
        XOR A
        LD (SEMFLG),A
        POP AF
        RET
CHKINT:
POLKEY: CALL MBREAK
        RET Z
        LD A,(PTRFIL)
        PUSH AF
        CALL FINPRT
        LD A,'^'
        CALL OUTDO
        LD A,'C'
        CALL OUTDO
        POP AF
        POP DE          ;呼び出し元の戻り番地
        LD HL,(SAVTXT)
        LD SP,(SAVSTK)
        LD DE,NEWSTT
        PUSH DE
        XOR A
        INC A
        PUSH AF
        POP AF
        JP STPCC
STPCC:  LD (SAVTXT),HL
        XOR A
        INC A
        SCF
        POP BC
        LD HL,TEMPST
        LD (TEMPPT),HL
        XOR A           ;フラグはゼロ: Break in を出す
        INC A
        JP ENDCON
INKEY:  CALL CHRGTR
        PUSH HL
        CALL MCHSNS
        OR A
        JR NZ,INKEY1
NULSTR: LD HL,DSEGZ
        LD (FACLO),HL
        LD A,3
        LD (VALTYP),A
        POP HL
        RET
INKEY1: PUSH AF
        CALL STRIN1
        POP AF
        LD E,A
        CALL SETSTR
        RET
; INPUT$(n[,#f])
FIXINP: CALL CHRGTR
        CP '$'
        JP NZ,SNERR
        CALL CHRGTR
        CALL SYNCHR
        DB '('
        CALL GETBYT
        PUSH DE
        LD A,(HL)
        CP ','
        JR NZ,FIXIN1
        CALL CHRGTR
        CALL FILNUM
        CALL SETFIL
FIXIN1: CALL SYNCHR
        DB ')'
        POP DE
        PUSH HL
        LD A,E
        OR A
        JP Z,FCERR
        PUSH AF
        CALL STRINI
        EX DE,HL
        POP BC
FIXIN2: LD A,(PTRFIL)
        OR A
        JR NZ,FIXIN3
        CALL MCHGET
        CP 3
        JR Z,FIXBRK
        JR FIXIN4
FIXIN3: CALL FGETC
        JP C,DERRPE
FIXIN4: LD (HL),A
        INC HL
        DJNZ FIXIN2
        CALL FINPRT
        JP PUTNEW
FIXBRK: LD SP,(SAVSTK)
        LD HL,(SAVTXT)
        LD DE,NEWSTT
        PUSH DE
        JP STPCC
GETLIN: CALL CHRGTR
        PUSH HL
        CALL MROW
        CALL SNGFLT
        POP HL
        RET
; ============================================================
; PRINT / LPRINT (原本の GIO86 の流れをもとに Z80 で書き直し)
; ============================================================
LPRINT: LD A,1
        LD (PRTFLG),A
        JR PRINT1
PRINT:  CALL FILGET
PRINT1: DEC HL
PRNEW:  CALL CHRGTR
        JR NZ,PRINTC
PRINTX: CALL CRDO
PRNTX1: JP FINPRT
PRINTC: JR Z,PRNTX1
        CP USINTK
        JP Z,PRINUS
        CP TABTK
        JP Z,TABER
        CP SPCTK
        JP Z,TABER
        CP '@'
        JP Z,PRTAT
        PUSH HL
        CP ','
        JR Z,COMPRT
        CP ';'
        JP Z,NOTABR
        POP DE
        CALL FRMEVL
        PUSH HL
        CALL GETYPR
        JR Z,PRSTR
        CALL FOUT
        CALL STRLIT
        LD (HL),32      ;数のあとの空白
        LD HL,(FACLO)
        INC (HL)
PRSTR:  CALL GETWID     ;行に入らなければ改行
        INC B
        JR Z,PRSTR2
        DEC B
        CALL CURPOS
        OR A
        JR Z,PRSTR2
        LD HL,(FACLO)
        ADD A,(HL)
        JR C,PRSTR1
        DEC A
        CP B
        JR C,PRSTR2
PRSTR1: CALL CRDO
PRSTR2: CALL STRPRT
        POP HL
        DEC HL
        JR PRNEW
COMPRT: CALL GETWID
        CALL CURPOS
        INC B
        JR Z,MORCOM
        CP C
        JR C,MORCOM
        JR Z,MORCOM
        CALL CRDO
        JR NOTABR
MORCOM: SUB CLMWID
        JR NC,MORCOM
        NEG
ASPA2:  OR A
        JR Z,NOTABR
        LD E,A
        LD A,32
REPOUT: CALL OUTDO
        DEC E
        JR NZ,REPOUT
NOTABR: POP HL
        CALL CHRGTR
        JP PRINTC
TABER:  PUSH AF
        CALL CHRGTR
        CALL FRMQNT
        CALL SYNCHR
        DB ')'
        DEC HL
        POP AF
        PUSH HL
        LD B,A
        BIT 7,D
        JR Z,TABER1
        LD DE,0
TABER1: LD A,B
        CP SPCTK
        JR Z,TABER2
        LD A,D
        OR E
        JR Z,TABER2
        DEC DE
TABER2: PUSH BC
        CALL GETWID
        LD A,B
        POP BC
        INC A
        JR Z,TABER4
        DEC A
        LD L,A          ;行の長さで割った余り
        LD H,0
        EX DE,HL
TABER3: OR A
        SBC HL,DE
        JR NC,TABER3
        ADD HL,DE
        EX DE,HL
TABER4: LD A,B
        CP SPCTK
        LD A,E
        JR Z,ASPA2
        CALL CURPOS
        LD C,A
        LD A,E
        SUB C
        JR NC,ASPA2
        CALL CRDO
        LD A,E
        JR ASPA2
; 今の出力先の B=幅 (255=折り返さない) C=最後のコンマの桁
GETWID: LD A,(PTRFIL)
        OR A
        LD BC,0FF00H
        RET NZ
        LD A,(PRTFLG)
        OR A
        LD BC,8400H+112
        RET NZ
        LD A,(LINLEN)
        LD B,A
        LD A,(CLMLST)
        LD C,A
        RET
; ============================================================
; ファイル (通り道 1～4。0 は SAVE・LOAD・一覧用)
; ============================================================
DKERR:  LD E,A          ;装置の結果 → エラー番号
        LD D,0
        CALL FINPRT
        LD HL,DKTAB
        ADD HL,DE
        LD E,(HL)
        JP ERROR
DKTAB:  DB 0,ERRFNF,ERRDFL,ERRNMF,ERRNMF,ERRBFM,ERRDFL,ERRTMF,ERRDIO,ERRFAO,ERRBFM
; ファイル名の式を読んで装置へ送る
FNAME:  CALL FRMEVL
FNAMEF: PUSH HL
        CALL FRESTR
        CALL GETBCD
        XOR A
        OUT (DKC),A
        LD A,D
        OR A
        JP Z,DERNMF
FNAM1:  LD A,(BC)
        INC BC
        OUT (DKP),A
        DEC D
        JR NZ,FNAM1
        POP HL
        LD A,(HL)
        RET
DKDO:   OUT (DKC),A
        IN A,(DKC)
        OR A
        RET Z
        JP DKERR
; #n を読む → E。A は次の文字
FILNUM: LD A,(HL)
        CP '#'
        CALL Z,CHRGTR
        CALL GETBYT
        LD A,E
        OR A
        JP Z,DERBFN
        CP 5
        JP NC,DERBFN
        LD A,(HL)
        RET
SETFIL: LD A,E          ;E を今のファイルに。開いていなければエラー
        OUT (DKX),A
        LD A,8
        OUT (DKC),A
        IN A,(DKC)
        OR A
        JP NZ,DERBFN
        LD D,0
        LD (PTRFIL),DE
        RET
; PRINT# と WRITE# の頭
FILGET: LD A,(HL)
        CP '#'
        RET NZ
        CALL FILNUM
        CALL SETFIL
        IN A,(DKD+4)    ;書けるか
        CP 2
        JP NZ,DERBFM
        CALL SYNCHR
        DB ','
        RET
FILINP: CALL FILNUM
        CALL SETFIL
        IN A,(DKD+4)
        CP 1
        JP NZ,DERBFM
        CALL SYNCHR
        DB ','
        RET
FGETC:  LD A,(PTRFIL)   ;1 文字読む。終わりならキャリー
        AND 7FH
        OUT (DKX),A
        IN A,(DKX)
        RLA
        RET C
        IN A,(DKD)
        OR A
        RET
; OPEN "O",#1,"NAME" または OPEN "NAME" FOR OUTPUT AS #1
OPEN:   CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD
        POP HL
        LD A,(HL)
        CP ','
        JR NZ,OPEN2
        LD A,D
        OR A
        JP Z,DERBFM
        LD A,(BC)
        AND 5FH
        PUSH AF
        CALL CHRGTR
        CALL FILNUM
        CALL SYNCHR
        DB ','
        PUSH DE
        CALL FNAME
        POP DE
        POP AF
        LD B,1
        CP 'I'
        JR Z,OPEN9
        INC B
        CP 'O'
        JR Z,OPEN9
        LD B,7
        CP 'A'
        JR Z,OPEN9
        JP DERBFM
OPEN2:  XOR A
        OUT (DKC),A
        LD A,D
        OR A
        JP Z,DERNMF
OPEN3:  LD A,(BC)
        INC BC
        OUT (DKP),A
        DEC D
        JR NZ,OPEN3
        LD A,(HL)
        LD B,1
        CP _FOR
        JP NZ,SNERR
        CALL CHRGTR
        CP _INPUT
        JR Z,OPEN5
        LD B,2
        CP 'O'
        LD DE,TOUTP
        JR Z,OPEN4
        CP 'A'
        JP NZ,SNERR
        LD B,7
        LD DE,TAPPE
OPEN4:  LD A,(DE)       ;OUTPUT は OUT と PUT に分かれない (名前として残る)
        OR A
        JR Z,OPEN6
        CP (HL)
        JP NZ,SNERR
        INC DE
        INC HL
        JR OPEN4
OPEN5:  INC HL
OPEN6:  DEC HL
        CALL CHRGTR
        CALL SYNCHR
        DB 'A'
        CALL SYNCHR
        DB 'S'
        PUSH BC
        CALL FILNUM
        POP BC
OPEN9:  LD A,E
        OUT (DKX),A
        LD A,B
        CALL DKDO
        PUSH HL
        LD (PTRFIL),DE
        CALL FPOSP
        LD (HL),0
        POP HL
        JP FINPRT
TOUTP:  DB _OUT,"PUT",0
TAPPE:  DB "APPEND",0
CLOSE:  JP Z,CLSALL
CLOS1:  CALL FILNUM
        LD A,E
        OUT (DKX),A
        LD A,3
        OUT (DKC),A
        LD A,(HL)
        CP ','
        RET NZ
        CALL CHRGTR
        JR CLOS1
CLSALL: PUSH AF
        PUSH BC
        LD A,(LODFIL)
        OR A
        JR NZ,CLSAL2
        LD B,5
CLSAL1: LD A,B
        DEC A
        OUT (DKX),A
        LD A,3
        OUT (DKC),A
        DJNZ CLSAL1
CLSAL2: POP BC
        POP AF
        RET
; ファイルから 1 つ読んで式の処理へ (INPUT#)
FILIND: CALL GETYPR
        PUSH AF
        PUSH AF
        LD C,0          ;C=引用符の中
        LD HL,BUF
        LD B,0
FILI1:  CALL FGETC
        JP C,DERRPE
        CP 32
        JR Z,FILI1
        CP 10
        JR Z,FILI1
        CP 34
        JR NZ,FILI3
        POP AF
        PUSH AF
        JR NZ,FILI2A
        LD C,34
FILI2:  CALL FGETC
        JR C,FILI9
        CP 10
        JR Z,FILI2
        INC C
        DEC C
        JR Z,FILI3
        CP 34
        JR Z,FILI5
        JR FILI4
FILI2A: LD A,34
FILI3:  CP 13
        JR Z,FILI9
        CP ','
        JR Z,FILI9
        POP DE
        PUSH DE
        BIT 6,E         ;数なら空白でも終わり
        JR NZ,FILI4
        CP 32
        JR Z,FILI5
FILI4:  LD (HL),A
        INC HL
        INC B
        LD A,B
        CP 254
        JR C,FILI2
        JR FILI9
FILI5:  CALL FGETC      ;閉じた引用符のあとの区切り
        JR C,FILI9
        CP 32
        JR Z,FILI5
        CP ','
        JR Z,FILI9
        CP 13
        JR Z,FILI9
        LD A,13         ;次の値の頭だったので 1 文字戻す
        OUT (DKC),A
FILI9:  LD (HL),0
        LD HL,BUF-1
        LD D,0
        LD B,D
        POP AF
        JP NZ,FILI10
        JP NOWGET
FILI10: CALL CHRGTR
        POP AF
        PUSH AF
        CP 5
        LD BC,DOASIG
        PUSH BC
        JP C,FIN
        JP FINDBL
; LINE INPUT#
DLINE:  CALL FILINP
        CALL PTRGET
        CALL CHKSTR
        PUSH DE
        PUSH HL
        CALL FILLN1
        JP C,DERRPE
        POP DE
        POP BC
        PUSH BC
        PUSH DE
        LD B,0
        CALL STRLT3
        CALL FINPRT
        POP HL
        LD A,3
        JP LETCN2
; ファイルから 1 行 → BUF、HL=BUF-1。終わりならキャリー
FILLN1: LD HL,BUF
        LD B,0
        CALL FGETC
        RET C
FILLN2: CP 13
        JR Z,FILLN4
        CP 10
        JR Z,FILLN3
        LD (HL),A
        INC HL
        INC B
        LD A,B
        CP 254
        JR NC,FILLN4
FILLN3: CALL FGETC
        JR NC,FILLN2
FILLN4: LD (HL),0
        LD HL,BUF-1
        OR A
        RET
; 文字のプログラムを読み込んでいるとき
FILLIN: LD HL,0FF80H    ;0 番の通り道から読む印
        LD (PTRFIL),HL
        CALL FILLN1
        PUSH AF
        CALL FINPRT
        POP AF
        RET NC
        CALL PRGFIN
        LD A,(RUNFLG)
        OR A
        LD A,0
        LD (RUNFLG),A
        JP Z,READY
        CALL RUNC
        JP NEWSTT
DIRDO:  LD A,(LODFIL)
        OR A
        JP Z,GONE
        LD E,ERRFDR
        JP ERROR
; ---- SAVE / LOAD / MERGE / RUN "名前" ----
SAVE:   CALL FNAME
        LD B,'B'
        CP ','
        JR NZ,SAVE1
        CALL CHRGTR
        CALL SYNCHR
        DB 'A'
        LD B,'T'
SAVE1:  LD A,(HL)
        OR A
        JR Z,SAVE1A
        CP ':'
        JP NZ,SNERR
SAVE1A: PUSH HL
        PUSH BC
        CALL SCCPTR     ;行番号の形を戻す
        POP BC
        XOR A
        OUT (DKX),A
        LD A,4          ;書き始め (種類は次のデータ)
        CALL DKDO
        LD A,B
        OUT (DKD),A
        CP 'T'
        JR Z,SAVET
        LD HL,(TXTTAB)
        LD A,L
        OUT (DKD),A
        LD A,H
        OUT (DKD),A
        EX DE,HL
        LD HL,(VARTAB)
        OR A
        SBC HL,DE
        LD B,H
        LD C,L
        EX DE,HL
SAVE2:  LD A,(HL)
        OUT (DKD),A
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,SAVE2
SAVE3:  LD A,3
        CALL DKDO
        POP HL
        RET
SAVET:  XOR A
        OUT (DKD),A
        OUT (DKD),A
        LD HL,(TXTTAB)
SAVET1: LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        LD A,D
        OR E
        JR Z,SAVE3
        PUSH DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        PUSH HL
        EX DE,HL
        CALL SAVNUM
        POP HL
        LD A,32
        OUT (DKD),A
        CALL BUFLIN
        LD HL,BUF
SAVET2: LD A,(HL)
        OR A
        JR Z,SAVET3
        OUT (DKD),A
        INC HL
        JR SAVET2
SAVET3: LD A,13
        OUT (DKD),A
        POP HL
        JR SAVET1
SAVNUM: CALL FOUTU
        INC HL
SAVNU1: LD A,(HL)
        OR A
        RET Z
        OUT (DKD),A
        INC HL
        JR SAVNU1
LRUN:   LD A,1
        JR LOAD0
LOAD:   XOR A
LOAD0:  LD (RUNFLG),A
        CALL FNAME
        CP ','
        JR NZ,LOAD1
        CALL CHRGTR
        CALL SYNCHR
        DB 'R'
        LD A,1
        LD (RUNFLG),A
LOAD1:  CALL DKRD0
        CP 'P'
        JP Z,DERBFM
        LD (LODTYP),A   ;(SCRTCH はスタックを作り直す)
        LD A,1
        LD (LODFIL),A
        CALL SCRTCH
        LD A,(LODTYP)
        CP 'B'
        JR NZ,LOADT
        CALL DKHDR      ;BC=長さ
        LD HL,(TXTTAB)
        PUSH HL
        ADD HL,BC
        JP C,OMERR
        LD DE,60
        ADD HL,DE
        LD DE,(FRETOP)
        CALL CPHLDE
        JP NC,OMERR
        POP HL
LOAD2:  IN A,(DKD)
        LD (HL),A
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,LOAD2
        LD (VARTAB),HL
        CALL PRGFIN
LOAD3:  CALL LINKER
        CALL RUNC
        LD A,(RUNFLG)
        OR A
        LD A,0
        LD (RUNFLG),A
        JP Z,READY
        JP NEWSTT
LOADT:  CALL DKHDR
        JP MAIN
MERGE:  XOR A
        LD (RUNFLG),A
        CALL FNAME
        CALL DKRD0
        CP 'T'
        JP NZ,DERBFM
        LD A,1
        LD (LODFIL),A
        JR LOADT
DKRD0:  XOR A           ;0 番で読み始める。A=種類
        OUT (DKX),A
        LD A,5
        CALL DKDO
        IN A,(DKD)
        RET
DKHDR:  IN A,(DKD)
        LD E,A
        IN A,(DKD)
        LD D,A
        IN A,(DKD)
        LD C,A
        IN A,(DKD)
        LD B,A
        RET
; ---- 一覧・消す・名前を変える ----
FILES:  JR NZ,FILES1
        XOR A
        OUT (DKC),A
        JR FILES2
FILES1: CALL FNAME
FILES2: PUSH HL
        XOR A
        OUT (DKX),A
        LD A,6
        CALL DKDO
FILES3: CALL POLKEY
        XOR A
        OUT (DKX),A
        IN A,(DKX)
        RLA
        JR C,FILES4
        IN A,(DKD)
        CP 13
        JR NZ,FILES5
        CALL CRDO
        JR FILES3
FILES5: CALL OUTDO
        JR FILES3
FILES4: POP HL
        RET
KILL:   CALL FNAME
        LD A,9
        JP DKDO
NAME:   CALL FNAME
        CALL SYNCHR
        DB 'A'
        CALL SYNCHR
        DB 'S'
        LD A,9
        OUT (DKP),A
        CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD
        INC D
NAME1:  DEC D
        JR Z,NAME2
        LD A,(BC)
        INC BC
        OUT (DKP),A
        JR NAME1
NAME2:  POP HL
        LD A,10
        JP DKDO
EOF:    CALL FNUM
        IN A,(DKX)
        RLA
        SBC A,A
        JP CONIA
LOC:    CALL FNUM
        LD A,11
        JR LOF1
LOF:    CALL FNUM
        LD A,12
LOF1:   OUT (DKC),A
        IN A,(DKP)
        LD L,A
        IN A,(DKP)
        LD H,A
        JP INEG2
FNUM:   CALL CONINT
        LD E,A
        OR A
        JP Z,DERBFN
        CP 5
        JP NC,DERBFN
        LD A,E
        OUT (DKX),A
        LD A,8
        OUT (DKC),A
        IN A,(DKC)
        OR A
        RET Z
        JP DERBFN
; ---- 使わない所 ----
PRODIR: RET
PROCHK: RET
PEKFLT: OR 1
        RET
POKFLT: INC D
        DEC D
        PUSH AF
        POP AF
        PUSH BC
        LD C,A
        OR 1
        LD A,C
        POP BC
        RET NZ
        PUSH AF
        POP AF
        RET
ERREDT: XOR A
        LD (ERRFLG),A
        RET
ONGOTP: SCF
        RET
SETGSB: RET
SNDINI: RET
EVALX:  RET
NAMSCN:
NULOPM:
PRGFLI:
OKGETM:
CHNENT:
CMPFBC:
VARPT2:
GETPTR:
EDIT:
SNERR2: JP SNERR
CALLS:  CALL FRMQNT      ;CALL 番地
        PUSH HL
        LD HL,POPHRT
        PUSH HL
        EX DE,HL
        JP (HL)
_COMMON EQU 0
MD_SQO  EQU 2
MD_RND  EQU 128
F_DEV   EQU 0
F_MODE  EQU 0
EOSCHK: DEC HL
        CALL CHRGTR
        RET Z
        JP SNERR
NEWSTX: CP 254-129      ;2 バイトの文か
        RET NZ
        POP BC
        INC HL
        LD A,(HL)
        SUB 129
        JP C,SNERR
        CP NUMEXT
        JP NC,SNERR
        ADD A,A
        PUSH HL
        LD L,A
        LD H,0
        LD DE,STMDSX
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        EX DE,HL
        EX (SP),HL
        JP CHRGTR
; ============================================================
; NEXT (原本の 8088 版をもとに Z80 で書き直し)
; 並び: 印 1・変数 2・NEXT の場所 2・増分の符号 1・型 1・増分 4・終わり 4・行番号 2・場所 2
; ============================================================
NEXT:   PUSH AF
        LD A,1
        JR NEXTS1
NEXTS:  XOR A
NEXTS1: LD (NXTFLG),A
        POP AF
        LD DE,0
NEXTC:  LD (NXTTXT),HL
        CALL NZ,PTRGET
        LD (TEMP),HL
        CALL FNDFOR
        JP NZ,NFERR
        LD SP,HL
        PUSH DE         ;次の回のために残す分
        PUSH DE
        LD DE,(NXTTXT)
        LD A,(HL)
        CP E
        JP NZ,NFERR
        INC HL
        LD A,(HL)
        CP D
        JP NZ,NFERR
        INC HL
        LD A,(HL)
        LD (NXSGN),A
        INC HL
        LD A,(HL)
        INC HL
        OR A
        JP M,NXTI
        POP DE
        PUSH DE
        PUSH HL
        EX DE,HL
        CALL MOVFM
        LD A,(NXTFLG)
        OR A
        JR NZ,NXTF1
        LD HL,FVALSV
        CALL MOVFM
        JR NXTF2
NXTF1:  POP HL
        PUSH HL
        CALL FADDS
NXTF2:  POP HL
        EX (SP),HL
        CALL MOVMF
        POP HL
        LD DE,4
        ADD HL,DE
        CALL MOVRM
        PUSH HL
        CALL FCOMP
        JR NXTFIN
NXTI:   LD DE,4
        ADD HL,DE
        LD C,(HL)
        INC HL
        LD B,(HL)
        INC HL
        EX (SP),HL
        LD E,(HL)
        INC HL
        LD D,(HL)
        LD A,(NXTFLG)
        OR A
        JR NZ,NXTI1
        LD DE,(FVALSV)
        JR NXTI2
NXTI1:  PUSH HL
        LD H,B
        LD L,C
        OR A
        ADC HL,DE
        EX DE,HL
        POP HL
        JP PE,OVERR
NXTI2:  LD (HL),D
        DEC HL
        LD (HL),E
        POP HL
        PUSH DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        EX (SP),HL
        CALL ICOMP
NXTFIN: POP HL
        LD B,A
        LD A,(NXSGN)
        LD C,A
        LD A,B
        SUB C
        CALL MOVRM
        JR Z,NXTDN
        LD (CURLIN),DE
        LD H,B
        LD L,C
        JP NXTCON
NXTDN:  LD SP,HL
        LD (SAVSTK),HL
        LD HL,(TEMP)
        LD A,(HL)
        CP ','
        JP NZ,NEWSTT
        LD A,0FFH
        LD (NXTFLG),A
        CALL CHRGTR
        CALL NEXTC
