; ============================================================
; Turbo Pascal 3 互換の言語の実行時ライブラリ (オリジナル、Z80)
; 「;@ 名前」で区切った部品のうち、使うものだけがプログラムに入る
; 整数・文字は HL、文字列と集合は HL が番地、実数は 6 バイト: L=指数 H E D C B=仮数 (B の最上位が符号)
; 2 つの値の計算は、左をスタックに、右をレジスタに入れて呼ぶ (実数)、HL と DE (整数)
; IX は手続きの枠に使うので、こわさない
; ============================================================
;@ start
__START: LD HL,(0006H)
        LD DE,__TOP
        OR A
        SBC HL,DE
        JR NC,ST1
        LD DE,STM
        LD C,9
        CALL 0005H
        JP 0000H
STM:    DB "Not enough memory",13,10,"$"
ST1:    LD SP,__STK
        LD HL,__STK
        LD DE,__STK+1
        LD BC,__TOP-__STK-1
        LD (HL),0
        LDIR
        LD HL,__END
        LD (__HP),HL
        LD HL,0
        LD (__FRL),HL
        CALL __MAIN
        JP __EXIT
__HP:   DW 0            ;ヒープの終わり
__FRL:  DW 0            ;空きの並び
__IOR:  DB 0            ;IOresult
;@ rte
; 実行中のエラー。A=番号。呼んだ場所の番地も出す
__RTE:  LD DE,RTM
RTE0:   POP HL
RTE1:   PUSH AF
        PUSH HL
        LD (__ERA),A
        LD (__ERP),HL
        CALL __PSTR
        POP HL
        POP AF
        PUSH HL
        CALL __PHX
        LD DE,RTM3
        CALL __PSTR
        POP HL
        LD A,H
        PUSH HL
        CALL __PHX
        POP HL
        LD A,L
        CALL __PHX
        LD DE,RTM4
        CALL __PSTR
        JP __ABRT
__ERA:  DB 0
__ERP:  DW 0
__PSTR: LD A,(DE)
        OR A
        RET Z
        INC DE
        PUSH DE
        CALL __CONO
        POP DE
        JR __PSTR
__PHX:  PUSH AF
        RRCA
        RRCA
        RRCA
        RRCA
        CALL PHX1
        POP AF
PHX1:   AND 0FH
        ADD A,90H
        DAA
        ADC A,40H
        DAA
        JP __CONO
RTM:    DB 13,10,"Run-time error ",0
RTM3:   DB ", PC=",0
RTM4:   DB 13,10,"Program aborted",13,10,0
; 入出力のエラーがあれば止まる
__IOCK: LD A,(__IOR)
        OR A
        RET Z
        LD DE,IOM
        JP RTE0
IOM:    DB 13,10,"I/O error ",0
__BRK:  LD DE,BRM
        CALL __PSTR
        LD A,0FEH
        LD (__ERA),A
        JP __ABRT
BRM:    DB "^C",13,10,"User break",13,10,0
;@ conio
; BIOS の文字の入出力
__BIOS: PUSH HL
        LD HL,(0001H)
        LD L,A
        EX (SP),HL
        RET
; A の文字を画面へ
__CONO: PUSH BC
        PUSH DE
        PUSH HL
        LD C,A
        CP 10
        JR Z,CNO2
CNO1:   LD A,0CH
        CALL __BIOS
        POP HL
        POP DE
        POP BC
        RET
; 行の終わりで Ctrl+C と Ctrl+S を見る
CNO2:   LD A,(__LKA)
        OR A
        JR NZ,CNO1
        PUSH BC
        LD A,06H
        CALL __BIOS
        POP BC
        OR A
        JR Z,CNO1
        PUSH BC
        LD A,09H
        CALL __BIOS
        POP BC
        CP 3
        JP Z,__BRK
        CP 19
        JR NZ,CNO3
        PUSH BC
        LD A,09H
        CALL __BIOS
        POP BC
        CP 3
        JP Z,__BRK
        JR CNO1
CNO3:   LD (__LKA),A
        JR CNO1
__LKA:  DB 0            ;先に読んでしまった 1 文字
; 1 文字を待って A へ。待つ間は乱数の種を回す
__CONI: LD A,(__LKA)
        OR A
        JR Z,CNI1
        PUSH AF
        XOR A
        LD (__LKA),A
        POP AF
        RET
CNI1:   PUSH BC
        PUSH DE
        PUSH HL
        LD DE,1000      ;しばらくは種を回しながら待ち、そのあとは BIOS に任せる
CNI2:   LD HL,(__SD1)
        INC HL
        LD (__SD1),HL
        PUSH DE
        LD A,06H
        CALL __BIOS
        POP DE
        OR A
        JR NZ,CNI3
        DEC DE
        LD A,D
        OR E
        JR NZ,CNI2
CNI3:   LD A,09H
        CALL __BIOS
        POP HL
        POP DE
        POP BC
        RET
__SD1:  DW 4711
__SD2:  DW 24683
; 打たれていれば HL=1
__KPR:  LD A,(__LKA)
        OR A
        JR NZ,KPR1
        LD A,06H
        CALL __BIOS
        OR A
KPR1:   LD HL,0
        RET Z
        INC L
        RET
;@ rnd
; 次の乱数 16 ビット → HL
__RN16: LD HL,(__SD1)
        LD B,H
        LD C,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,BC
        LD BC,12345
        ADD HL,BC
        LD (__SD1),HL
        EX DE,HL
        LD HL,(__SD2)
        LD A,H
        RLCA
        RLCA
        RLCA
        XOR L
        LD B,7
RN1:    ADD HL,HL
        JR NC,RN2
        LD A,L
        XOR 2DH
        LD L,A
RN2:    DJNZ RN1
        LD (__SD2),HL
        LD A,H
        XOR E
        LD H,A
        LD A,L
        XOR D
        LD L,A
        RET
; Random(HL)
__RNDI: PUSH HL
        CALL __RN16
        EX DE,HL
        POP BC
; HL = 上位 16 ビット (BC*DE)
        LD HL,0
        LD A,16
RNI1:   SRL D
        RR E
        JR NC,RNI2
        ADD HL,BC
RNI2:   RR H
        RR L
        DEC A
        JR NZ,RNI1
        RET
; Randomize
__RNDZ: LD A,R
        LD HL,(__SD1)
        XOR L
        LD L,A
        LD (__SD1),HL
        JP __RN16
;@ rndr
; Random (0～1 の実数)
__RNDR: XOR A
        LD (RSG),A
        CALL __RN16
        PUSH HL
        CALL __RN16
        PUSH HL
        CALL __RN16
        LD H,L
        LD L,128
        POP DE
        POP BC
        XOR A
        JP RNORM
;@ wvec
; 書く相手と読む相手。ファイルを使うと書き換わる
__WC:   JP __CONO
__RDC:  JP __CRDC
__RPK:  JP __CRPK
__REOL: JP __CREOL
;@ wtext
; 文字 L を幅 DE で書く
__WCHR: LD A,L
        PUSH AF
        DEC DE
        CALL WPAD
        POP AF
        JP __WC
; DE の数だけ空白 (0 以下なら何もしない)
WPAD:   LD A,D
        OR A
        RET M
WP1:    LD A,D
        OR E
        RET Z
        LD A,32
        CALL __WC
        DEC DE
        JR WP1
; 文字列 HL を幅 DE で書く
__WSTR: LD C,(HL)
        INC HL
        LD B,0
        EX DE,HL
        OR A
        SBC HL,BC
        EX DE,HL
        CALL WPAD
        INC C
WS1:    DEC C
        RET Z
        LD A,(HL)
        INC HL
        CALL __WC
        JR WS1
__WLN:  LD A,13
        CALL __WC
        LD A,10
        JP __WC
; 論理値
__WBOO: LD A,L
        OR A
        LD HL,WBF
        JR Z,__WSTR
        LD HL,WBT
        JP __WSTR
WBF:    DB 5,"FALSE"
WBT:    DB 4,"TRUE"
; 整数 HL を幅 DE で書く
__WINT: PUSH DE
        CALL __ITOS
        POP DE
        JP __WSTR
;@ itos
; 整数 HL → 文字列 (HL=番地)
__ITOS: LD DE,ITB+1
        LD A,H
        OR A
        JP P,IT1
        LD A,"-"
        LD (DE),A
        INC DE
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
IT1:    LD C,0          ;先頭の 0 を消す印
        LD IY,ITP
IT2:    PUSH DE
        LD E,(IY+0)
        LD D,(IY+1)
        LD B,"0"-1
        OR A
IT3:    INC B
        SBC HL,DE
        JR NC,IT3
        ADD HL,DE
        LD A,E
        POP DE
        INC IY
        INC IY
        CP 1
        JR Z,IT4
        LD A,B
        CP "0"
        JR NZ,IT4
        BIT 0,C
        JR Z,IT2
IT4:    LD C,1
        LD A,B
        LD (DE),A
        INC DE
        LD A,(IY+0)
        OR A
        JR NZ,IT2
        LD HL,ITB+1
        EX DE,HL
        OR A
        SBC HL,DE
        LD A,L
        LD HL,ITB
        LD (HL),A
        RET
ITP:    DW 10000,1000,100,10,1
        DB 0
ITB:    DS 8
;@ muldiv
; HL = HL * DE
__MUL:  LD A,H
        OR A
        JR NZ,ML1
        EX DE,HL        ;小さいほうを DE に
ML1:    LD B,H
        LD C,L
        LD HL,0
ML2:    SRL D
        RR E
        JR NC,ML3
        ADD HL,BC
ML3:    SLA C
        RL B
        LD A,D
        OR E
        JR NZ,ML2
        RET
; HL = HL div DE、DE = 余り (左の符号)
__DIV:  LD A,D
        OR E
        JR Z,DV0
        LD A,H
        LD (DVS),A
        XOR D
        PUSH AF
        LD A,H
        OR A
        CALL M,NEGHL
        EX DE,HL
        LD A,H
        OR A
        CALL M,NEGHL
        EX DE,HL
        CALL __UDIV
        POP AF
        CALL M,NEGHL
        LD A,(DVS)
        OR A
        RET P
        EX DE,HL
        CALL NEGHL
        EX DE,HL
        RET
DV0:    LD A,2
        JP __RTE
DVS:    DB 0
NEGHL:  XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        RET
__MOD:  CALL __DIV
        EX DE,HL
        RET
; 符号なし HL / DE → HL、余り DE
__UDIV: LD B,H
        LD C,L
        LD HL,0
        LD A,B
        OR A
        LD A,16
        JR NZ,UD1
        LD B,C
        LD C,0
        LD A,8
UD1:    SLA C
        RL B
        ADC HL,HL
        SBC HL,DE
        JR NC,UD2
        ADD HL,DE
        JR UD3
UD2:    INC C
UD3:    DEC A
        JR NZ,UD1
        EX DE,HL
        LD H,B
        LD L,C
        RET
;@ cmps
; 符号付き HL と DE: C=1 なら HL<DE、Z なら同じ
__CMPS: LD A,H
        XOR D
        JP M,CS1
        SBC HL,DE
        RET
CS1:    LD A,H
        RLA
        LD A,1
        INC A
        RET
;@ shift
; HL shl DE、HL shr DE
__SHL:  LD A,D
        OR A
        JR NZ,SH0
        LD A,E
        CP 16
        JR NC,SH0
        OR A
        RET Z
        LD B,E
SH1:    ADD HL,HL
        DJNZ SH1
        RET
SH0:    LD HL,0
        RET
__SHR:  LD A,D
        OR A
        JR NZ,SH0
        LD A,E
        CP 16
        JR NC,SH0
        OR A
        RET Z
        LD B,E
SH2:    SRL H
        RR L
        DJNZ SH2
        RET
;@ rng
; HL が DE～BC (符号付き) になければエラー A
__RNG:  EX AF,AF'
        PUSH HL
        CALL __CMPS
        POP HL
        JR C,RG1
        PUSH HL
        LD D,B
        LD E,C
        CALL __CMPS
        POP HL
        RET Z
        RET C
RG1:    EX AF,AF'
        JP __RTE
;@ stk
; 再帰する手続きの入口: スタックがヒープに届いたら止まる
__STKC: LD HL,(__HP)
        LD DE,64
        ADD HL,DE
        SBC HL,SP
        RET C
        POP BC
        LD SP,__STK
        PUSH BC
        LD A,0FFH
        JP __RTE
;@ radd
RSG:    DB 0
ROP:    DB 0
__RSUB: LD A,L
        OR A
        JR Z,__RADD
        LD A,B
        XOR 80H
        LD B,A
__RADD: EXX
        POP IY
        POP HL
        POP DE
        POP BC
        PUSH IY
        LD A,L
        OR A
        JR NZ,RA1
        EXX
        RET
RA1:    EXX
        LD A,L
        EXX
        OR A
        RET Z
        SUB L
        JR Z,RA3
        JR C,RA2
        EXX
        JR RA3
RA2:    NEG
RA3:    CP 42           ;A=指数の差。いま表は大きいほう
        RET NC
        LD IYL,A
        LD A,B
        LD (RSG),A
        EXX
        XOR B
        LD (ROP),A
        SET 7,B
        EXX
        SET 7,B
        EXX
        LD A,IYL
        LD L,0
RA4:    CP 8
        JR C,RA5
        LD L,H
        LD H,E
        LD E,D
        LD D,C
        LD C,B
        LD B,0
        SUB 8
        JR RA4
RA5:    OR A
        JR Z,RA7
RA6:    SRL B
        RR C
        RR D
        RR E
        RR H
        RR L
        DEC A
        JR NZ,RA6
RA7:    LD A,(ROP)
        RLA
        JR C,RA10
        LD A,H
        EXX
        ADD A,H
        LD H,A
        EXX
        LD A,E
        EXX
        ADC A,E
        LD E,A
        EXX
        LD A,D
        EXX
        ADC A,D
        LD D,A
        EXX
        LD A,C
        EXX
        ADC A,C
        LD C,A
        EXX
        LD A,B
        EXX
        ADC A,B
        LD B,A
        JR NC,RA8
        RR B
        RR C
        RR D
        RR E
        RR H
        INC L
        JR NZ,RND
ROVF:   LD A,1
        JP __RTE
RA8:    EXX
        LD A,L
        EXX
        RLA
; 丸める: C=次のビット
RND:    JR NC,RPK
        INC H
        JR NZ,RPK
        INC E
        JR NZ,RPK
        INC D
        JR NZ,RPK
        INC C
        JR NZ,RPK
        INC B
        JR NZ,RPK
        LD B,80H
        INC L
        JR Z,ROVF
RPK:    LD A,(RSG)
        AND 80H
        RES 7,B
        OR B
        LD B,A
        RET
RA10:   XOR A
        SUB L
        LD L,A
        EXX
        LD A,H
        EXX
        SBC A,H
        EXX
        LD H,A
        LD A,E
        EXX
        SBC A,E
        EXX
        LD E,A
        LD A,D
        EXX
        SBC A,D
        EXX
        LD D,A
        LD A,C
        EXX
        SBC A,C
        EXX
        LD C,A
        LD A,B
        EXX
        SBC A,B
        EXX
        LD B,A
        JR NC,RA12
        LD A,(RSG)
        CPL
        LD (RSG),A
        XOR A
        SUB H
        LD H,A
        LD A,0
        SBC A,E
        LD E,A
        LD A,0
        SBC A,D
        LD D,A
        LD A,0
        SBC A,C
        LD C,A
        LD A,0
        SBC A,B
        LD B,A
RA12:   EXX
        LD A,L
        EXX
; 正規化: A=続きの 8 ビット
RNORM:  BIT 7,B
        JR NZ,RN9
        INC B
        DEC B
        JR NZ,RN5
        LD B,C
        LD C,D
        LD D,E
        LD E,H
        LD H,A
        LD A,L
        SUB 8
        LD L,A
        JR C,RZERO
        JR Z,RZERO
        XOR A
        JR RNORM
RN5:    ADD A,A
        RL H
        RL E
        RL D
        RL C
        RL B
        DEC L
        JR Z,RZERO
        BIT 7,B
        JR Z,RN5
RN9:    ADD A,A
        JP RND
RZERO:  LD HL,0
        LD D,H
        LD E,H
        LD B,H
        LD C,H
        RET
;@ rmul
REX:    DB 0
RMQ:    DS 5
RCT:    DB 0
__RMUL: EXX
        POP IY
        POP HL
        POP DE
        POP BC
        PUSH IY
        LD A,L
        OR A
        JP Z,RZERO
        EXX
        LD A,L
        EXX
        OR A
        JP Z,RZERO
        ADD A,L
        JR C,RM1
        SUB 128
        JP C,RZERO
        JP Z,RZERO
        JR RM2
RM1:    ADD A,128
        JP C,ROVF
RM2:    LD (REX),A
        LD A,B
        EXX
        XOR B
        SET 7,B
        EXX
        LD (RSG),A
        SET 7,B
        LD A,H
        LD (RMQ),A
        LD (RMQ+1),DE
        LD (RMQ+3),BC
        LD HL,0
        LD D,H
        LD E,H
        LD B,H
        LD C,H
        LD A,(RMQ)
        CALL RMB8
        LD A,(RMQ+1)
        CALL RMB8
        LD A,(RMQ+2)
        CALL RMB8
        LD A,(RMQ+3)
        CALL RMB8
        LD A,(RMQ+4)
        CALL RMB8
        LD A,(REX)
        BIT 7,B
        JR NZ,RM5
        SLA L
        RL H
        RL E
        RL D
        RL C
        RL B
        DEC A
RM5:    OR A
        JP Z,RZERO
        SLA L
        LD L,A
        JP RND
RMB8:   OR A
        JR NZ,RMB
        LD L,H
        LD H,E
        LD E,D
        LD D,C
        LD C,B
        LD B,0
        RET
RMB:    SCF
        RRA
RMB1:   JR NC,RMB2
        EX AF,AF'
        LD A,H
        EXX
        ADD A,H
        EXX
        LD H,A
        LD A,E
        EXX
        ADC A,E
        EXX
        LD E,A
        LD A,D
        EXX
        ADC A,D
        EXX
        LD D,A
        LD A,C
        EXX
        ADC A,C
        EXX
        LD C,A
        LD A,B
        EXX
        ADC A,B
        EXX
        LD B,A
        EX AF,AF'
        JR RMB4
RMB2:   EX AF,AF'
        OR A
        EX AF,AF'
RMB4:   EX AF,AF'
        RR B
        RR C
        RR D
        RR E
        RR H
        RR L
        EX AF,AF'
        SRL A
        JR NZ,RMB1
        RET
;@ rdiv
RQ:     DS 5
__RDIV: EXX
        POP IY
        POP HL
        POP DE
        POP BC
        PUSH IY
        EXX
        LD A,L
        EXX
        OR A
        JR NZ,RD0
        LD A,2
        JP __RTE
RD0:    LD A,L
        OR A
        JP Z,RZERO
        EXX
        SUB L
        EXX
        JR C,RD1
        ADD A,128
        JP C,ROVF
        JR RD2
RD1:    ADD A,128
        JP NC,RZERO
RD2:    LD (REX),A
        LD A,B
        EXX
        XOR B
        SET 7,B
        EXX
        LD (RSG),A
        SET 7,B
        CALL RDC
        JR C,RD3
        LD A,(REX)
        INC A
        JP Z,ROVF
        LD (REX),A
        OR A
        JR RD4
RD3:    LD A,(REX)
        OR A
        JP Z,RZERO
        CALL RDSH
RD4:    LD IY,RQ+4
        LD A,5
        LD (RCT),A      ;ここまで C は変わらない
RDB:    LD L,1
RDL:    JR C,RDS
        CALL RDSB
        JR NC,RDQ1
        CALL RDAD
        OR A
        JR RDQ
RDS:    CALL RDSB
RDQ1:   SCF
RDQ:    RL L
        JR C,RDN
        CALL RDSH
        JR RDL
RDN:    LD (IY+0),L
        DEC IY
        CALL RDSH
        LD A,(RCT)
        DEC A
        LD (RCT),A
        JR NZ,RDB
        JR C,RD6
        CALL RDC
        CCF
RD6:    LD A,(RQ)
        LD H,A
        LD DE,(RQ+1)
        LD BC,(RQ+3)
        LD A,(REX)
        LD L,A
        JP RND
RDC:    LD A,H          ;比べるだけ
        EXX
        SUB H
        EXX
        LD A,E
        EXX
        SBC A,E
        EXX
        LD A,D
        EXX
        SBC A,D
        EXX
        LD A,C
        EXX
        SBC A,C
        EXX
        LD A,B
        EXX
        SBC A,B
        EXX
        RET
RDSB:   LD A,H
        EXX
        SUB H
        EXX
        LD H,A
        LD A,E
        EXX
        SBC A,E
        EXX
        LD E,A
        LD A,D
        EXX
        SBC A,D
        EXX
        LD D,A
        LD A,C
        EXX
        SBC A,C
        EXX
        LD C,A
        LD A,B
        EXX
        SBC A,B
        EXX
        LD B,A
        RET
RDAD:   LD A,H
        EXX
        ADD A,H
        EXX
        LD H,A
        LD A,E
        EXX
        ADC A,E
        EXX
        LD E,A
        LD A,D
        EXX
        ADC A,D
        EXX
        LD D,A
        LD A,C
        EXX
        ADC A,C
        EXX
        LD C,A
        LD A,B
        EXX
        ADC A,B
        EXX
        LD B,A
        RET
RDSH:   SLA H
        RL E
        RL D
        RL C
        RL B
        RET
;@ rcmp
; 左 (スタック) と右を比べる: C なら左<右、Z なら同じ
__RCMP: EXX
        POP IY
        POP HL
        POP DE
        POP BC
        PUSH IY
        LD A,L
        OR A
        JR NZ,RC1
        LD B,A
RC1:    EXX
        LD A,L
        OR A
        JR NZ,RC2
        LD B,A
RC2:    LD A,B
        EXX
        XOR B
        JP P,RC3
        LD A,B
        RLA
        RET
RC3:    LD A,L
        EXX
        CP L
        EXX
        JR NZ,RC9
        OR A
        RET Z
        LD A,B
        EXX
        CP B
        EXX
        JR NZ,RC9
        LD A,C
        EXX
        CP C
        EXX
        JR NZ,RC9
        LD A,D
        EXX
        CP D
        EXX
        JR NZ,RC9
        LD A,E
        EXX
        CP E
        EXX
        JR NZ,RC9
        LD A,H
        EXX
        CP H
        EXX
        RET Z
RC9:    PUSH AF
        BIT 7,B
        JR Z,RC8
        POP AF
        CCF
        RET
RC8:    POP AF
        RET
;@ rmisc
; HL の番地から読む
__RLD:  LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        PUSH DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        LD C,(HL)
        INC HL
        LD B,(HL)
        POP HL
        RET
; スタックにある番地へ書く
__RSTK: POP IY
        EX (SP),IY
        LD (IY+0),L
        LD (IY+1),H
        LD (IY+2),E
        LD (IY+3),D
        LD (IY+4),C
        LD (IY+5),B
        RET
__RNEG: LD A,L
        OR A
        RET Z
        LD A,B
        XOR 80H
        LD B,A
        RET
__RABS: RES 7,B
        RET
;@ rint
; 整数 HL → 実数
__I2R:  LD A,H
        LD (RSG),A
        OR A
        JP P,IR1
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
IR1:    LD A,H
        OR L
        JP Z,RZERO
        LD A,144
IR2:    BIT 7,H
        JR NZ,IR3
        ADD HL,HL
        DEC A
        JR IR2
IR3:    LD B,H
        LD C,L
        LD DE,0
        LD H,D
        LD L,A
        JP RPK
;@ rtrunc
; Trunc、Round → HL
__RRND: LD A,L
        OR A
        JR NZ,RR1
        LD HL,0
        RET
RR1:    PUSH BC
        PUSH DE
        PUSH HL
        LD A,B
        AND 80H
        LD B,A
        LD C,0
        LD DE,0
        LD HL,0080H     ;0.5
        CALL __RADD
__RTRC: LD A,L
        CP 129
        JR NC,RT1
        LD HL,0
        RET
RT1:    LD H,B          ;符号
        SET 7,B
        CP 145
        JR NC,RTX
        CP 144
        JR NZ,RT2
        LD A,H
        OR A
        JP P,RTX
        LD A,B
        CP 80H
        JR NZ,RTX
        LD A,C
        OR A
        JR NZ,RTX
        LD HL,8000H
        RET
RT2:    SRL B
        RR C
        INC A
        CP 144
        JR NZ,RT2
        BIT 7,H
        LD H,B
        LD L,C
        RET Z
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        RET
RTX:    LD A,92H
        JP __RTE
;@ rintf
; Int: 小数の部分を捨てる
__RINT: LD A,L
        SUB 128
        JP C,RZERO
        JP Z,RZERO
        CP 40
        RET NC
        LD (RIB),HL
        LD (RIB+2),DE
        LD (RIB+4),BC
        NEG
        ADD A,40
        LD HL,RIB+1
RI1:    CP 8
        JR C,RI2
        LD (HL),0
        INC HL
        SUB 8
        JR RI1
RI2:    LD B,A
        LD A,0FFH
        INC B
        JR RI4
RI3:    ADD A,A
RI4:    DJNZ RI3
        AND (HL)
        LD (HL),A
        LD HL,RIB
        JP __RLD
RIB:    DS 6
; Frac
__RFRC: PUSH BC
        PUSH DE
        PUSH HL
        CALL __RINT
        JP RFR1
RFR1:   CALL __RSUB
        RET
;@ rdig
; 1 以上 10 未満の実数 (HL の番地) から数字を B 個取り出して DE から並べる
__RDIG: PUSH BC
        PUSH DE
        CALL __RLD
        SET 7,B
        LD A,132
        SUB L
        LD L,0
        JR Z,RG8
RG7:    SRL B
        RR C
        RR D
        RR E
        RR H
        RR L
        DEC A
        JR NZ,RG7
RG8:    LD (RDX),HL
        LD (RDX+2),DE
        LD (RDX+4),BC
        POP DE
        POP BC
RG9:    LD A,(RDX+5)
        RRCA
        RRCA
        RRCA
        RRCA
        AND 0FH
        LD (DE),A
        INC DE
        LD A,(RDX+5)
        AND 0FH
        LD (RDX+5),A
        PUSH BC
        LD HL,RDX       ;10 倍
        LD BC,0600H
RG10:   LD A,(HL)
        PUSH HL
        PUSH DE
        LD L,A
        LD H,0
        ADD HL,HL
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        LD D,0
        LD E,C
        ADD HL,DE
        LD A,L
        LD C,H
        POP DE
        POP HL
        LD (HL),A
        INC HL
        DJNZ RG10
        POP BC
        DJNZ RG9
        RET
RDX:    DS 6
;@ str
; 文字列の代入: HL → DE、入る長さ A
__SASG: CP (HL)
        JR C,SA1
        LD A,(HL)
SA1:    LD (DE),A
        OR A
        RET Z
        LD C,A
        LD B,0
        INC HL
        INC DE
        LDIR
        RET
; 後ろにつなぐ: HL → DE、入る長さ A
__SAPP: EX DE,HL
        SUB (HL)        ;空き
        RET Z
        RET C
        LD C,A
        LD A,(DE)
        CP C
        JR C,SP1
        LD A,C
SP1:    OR A
        RET Z
        LD C,A
        LD A,(HL)       ;今の長さ
        LD B,A
        ADD A,C
        LD (HL),A
        LD A,B
        INC A
        ADD A,L
        LD L,A
        JR NC,SP2
        INC H
SP2:    EX DE,HL
        INC HL
        LD B,0
        LDIR
        RET
; 文字 L を文字列 DE の後ろにつなぐ (長さ A まで)
__SAPC: LD C,L
        EX DE,HL
        CP (HL)
        RET Z
        RET C
        INC (HL)
        LD A,(HL)
        ADD A,L
        LD L,A
        JR NC,SC1
        INC H
SC1:    LD (HL),C
        RET
; 比べる: DE の文字列と HL の文字列。C なら DE<HL、Z なら同じ
__SCMP: LD A,(DE)
        LD C,(HL)
        LD B,A
        CP C
        JR C,SM1
        LD B,C
SM1:    PUSH AF
        INC B
SM2:    DEC B
        JR Z,SM3
        INC DE
        INC HL
        LD A,(DE)
        CP (HL)
        JR Z,SM2
        POP BC
        RET
SM3:    POP AF
        RET
;@ scopy
; Copy: HL=文字列 DE=場所 BC=数 IY=入れる所 → HL=入れた所
__SCPY: LD A,D
        OR A
        JR NZ,SY0
        LD A,(HL)
        SUB E
        JR C,SY0        ;場所が長さより後ろ
        INC A           ;残りの長さ
        LD D,A
        LD A,E
        OR A
        JR Z,SYX
        BIT 7,B
        JR NZ,SY0
        INC B
        DEC B
        JR NZ,SY1
        LD A,C
        CP D
        JR NC,SY1
        LD D,A
SY1:    LD A,D
        LD (IY+0),A
        OR A
        JR Z,SY9
        LD D,0
        ADD HL,DE
        PUSH IY
        POP DE
        PUSH DE
        INC DE
        LD C,A
        LD B,0
        LDIR
        POP HL
        RET
SYX:    LD A,11H
        JP __RTE
SY0:    LD (IY+0),0
SY9:    PUSH IY
        POP HL
        RET
;@ spos
; Pos: DE の文字列が HL の文字列の何番目にあるか → HL
__SPOS: LD A,(DE)
        OR A
        JR Z,PO0
        LD C,A
        LD A,(HL)
        SUB C
        JR C,PO0
        INC A
        LD B,A          ;試す回数
        LD C,0
        INC HL
PO1:    INC C
        PUSH BC
        PUSH DE
        PUSH HL
        LD A,(DE)
        LD B,A
PO2:    INC DE
        LD A,(DE)
        CP (HL)
        JR NZ,PO3
        INC HL
        DJNZ PO2
        POP HL
        POP DE
        POP BC
        LD L,C
        LD H,0
        RET
PO3:    POP HL
        POP DE
        POP BC
        INC HL
        DJNZ PO1
PO0:    LD HL,0
        RET
;@ sdel
; Delete: HL=文字列 DE=場所 BC=数
__SDEL: LD A,D
        OR A
        RET NZ
        LD A,E
        OR A
        RET Z
        LD A,B
        OR A
        RET M
        JR Z,SD1
        LD C,255
SD1:    LD A,C
        OR A
        RET Z
        LD A,(HL)
        SUB E
        RET C
        INC A           ;場所から後ろの長さ
        CP C
        JR NC,SD2
        LD C,A
SD2:    LD B,A
        LD A,(HL)
        SUB C
        LD (HL),A
        ADD HL,DE       ;消す先頭
        LD A,B
        SUB C
        RET Z
        LD D,H
        LD E,L
        LD B,0
        ADD HL,BC
        LD C,A
        LDIR
        RET
;@ setop
; 集合 (32 バイト): HL と DE → IY
__SOR:  LD B,32
SO1:    LD A,(DE)
        OR (HL)
        LD (IY+0),A
        INC HL
        INC DE
        INC IY
        DJNZ SO1
        RET
__SAND: LD B,32
SO2:    LD A,(DE)
        AND (HL)
        LD (IY+0),A
        INC HL
        INC DE
        INC IY
        DJNZ SO2
        RET
__SSUB: LD B,32         ;HL - DE
SO3:    LD A,(DE)
        CPL
        AND (HL)
        LD (IY+0),A
        INC HL
        INC DE
        INC IY
        DJNZ SO3
        RET
; HL = DE か (Z)
__SEQ:  LD B,32
SO4:    LD A,(DE)
        CP (HL)
        RET NZ
        INC HL
        INC DE
        DJNZ SO4
        RET
; HL が DE に含まれるか (Z)
__SLE:  LD B,32
SO5:    LD A,(DE)
        CPL
        AND (HL)
        RET NZ
        INC HL
        INC DE
        DJNZ SO5
        RET
; HL の 32 バイトを 0 にする
__SCLR: LD B,32
        XOR A
SO6:    LD (HL),A
        INC HL
        DJNZ SO6
        RET
; 集合 DE に要素 L を足す
__SADD: LD A,L
        CALL __SBIT
        OR (HL)
        LD (HL),A
        RET
; 集合 DE に C～L を足す
__SRNG: LD A,L
        CP C
        RET C
SO7:    PUSH HL
        PUSH BC
        PUSH DE
        LD L,C
        CALL __SADD
        POP DE
        POP BC
        POP HL
        LD A,C
        CP L
        RET Z
        INC C
        JR SO7
;@ setin
; 集合 DE に要素 HL があるか → NZ ならある
__SIN:  LD A,H
        OR A
        JR NZ,SI0
        LD A,L
        CALL __SBIT
        AND (HL)
        RET
SI0:    XOR A
        RET
; A 番のビット: HL=バイトの番地 A=ビット (DE は集合)
__SBIT: LD C,A
        RRCA
        RRCA
        RRCA
        AND 1FH
        LD L,A
        LD H,0
        ADD HL,DE
        LD A,C
        AND 7
        LD B,A
        INC B
        LD A,80H
SB1:    RLCA
        DJNZ SB1
        RET
;@ setmov
; 小さい集合 HL (B=飛ばすバイト C=大きさ) を 32 バイトの IY へ広げる → HL=IY
__SEXP: PUSH IY
        PUSH BC
        PUSH HL
        PUSH IY
        POP HL
        CALL __SCLR
        POP HL
        POP BC
        POP DE
        PUSH DE
        PUSH HL
        LD L,B
        LD H,0
        ADD HL,DE
        EX DE,HL
        POP HL
        LD B,0
        LDIR
        POP HL
        RET
;@ mem
; Move: HL→DE、BC バイト (重なってもよい)
__MOVE: LD A,B
        OR C
        RET Z
        PUSH HL
        OR A
        SBC HL,DE
        POP HL
        JR C,MV1
        LDIR
        RET
MV1:    ADD HL,BC
        DEC HL
        EX DE,HL
        ADD HL,BC
        DEC HL
        EX DE,HL
        LDDR
        RET
; FillChar: HL から BC バイトを E で埋める
__FILL: LD A,B
        OR C
        RET Z
        LD (HL),E
        DEC BC
        LD A,B
        OR C
        RET Z
        LD D,H
        LD E,L
        INC DE
        LDIR
        RET
; 中身を比べる: HL と DE、BC バイト (Z なら同じ)
__MCMP: LD A,(DE)
        CPI
        RET NZ
        INC DE
        JP PE,__MCMP
        XOR A
        RET
;@ arrstr
; 文字の配列 HL (長さ B) → 文字列 IY → HL=IY
__A2S:  PUSH IY
        LD (IY+0),B
        LD C,B
        LD B,0
        PUSH IY
        POP DE
        INC DE
        LDIR
        POP HL
        RET
;@ conrd
; キーボードから 1 行。Read の相手が画面のとき
__CFIL:
        LD HL,LBUF
        LD B,0
CF1:    CALL __CONI
        CP 13
        JR Z,CF9
        CP 26
        JR Z,CF8
        CP 3
        JP Z,__BRK
        CP 8
        JR Z,CFB
        CP 127
        JR Z,CFB
        CP 24
        JR Z,CFX
        CP 32
        JR C,CF1
        LD C,A
        LD A,B
        CP 126
        JR NC,CF1
        LD A,C
        LD (HL),A
        INC HL
        INC B
        CALL __CONO
        JR CF1
CFB:    LD A,B
        OR A
        JR Z,CF1
        CALL CFR
        JR CF1
CFX:    LD A,B
        OR A
        JR Z,CF1
        CALL CFR
        JR CFX
CFR:    DEC B
        DEC HL
        LD A,8
        CALL __CONO
        LD A,32
        CALL __CONO
        LD A,8
        JP __CONO
CF8:    LD (HL),26
        INC HL
CF9:    LD (HL),13
        LD HL,LBUF
        LD (LPT),HL
        LD A,1
        LD (LNL),A
        LD (LOK),A
        RET
CNL:    XOR A
        LD (LNL),A
        LD A,13
        CALL __CONO
        LD A,10
        JP __CONO
LNL:    DB 0            ;改行を出していない
LOK:    DB 0            ;行がある
LPT:    DW 0
LBUF:   DS 130
; 次の文字を見る (進めない)。行がなければ 1 行読む
__CRPK: LD A,(LOK)
        OR A
        JR NZ,CK1
        PUSH BC
        PUSH DE
        PUSH HL
        CALL __CFIL
        POP HL
        POP DE
        POP BC
CK1:    PUSH HL
        LD HL,(LPT)
        LD A,(HL)
        POP HL
        RET
; 1 文字読む。行の終わりの CR を読んだら、次は新しい行
__CRDC: CALL __CRPK
        PUSH HL
        LD HL,(LPT)
        CP 26
        JR Z,CR2
        INC HL
        LD (LPT),HL
CR2:    POP HL
        CP 13
        RET NZ
        PUSH AF
        XOR A
        LD (LOK),A
        POP AF
        RET
; ReadLn の終わり
__CREOL: LD A,(LOK)
        OR A
        CALL Z,CRF
        XOR A
        LD (LOK),A
        LD A,(LNL)
        OR A
        CALL NZ,CNL
        RET
CRF:    LD A,(CRD)      ;この文でまだ何も読んでいなければ 1 行待つ
        OR A
        RET NZ
        JP __CFIL
CRD:    DB 0
;@ rdvals
; Read の始め: 前の Read が行を使い切っていたら新しい行
__RBEG: XOR A
        LD (CRD),A
        LD A,(LOK)
        OR A
        RET Z
        PUSH HL
        LD HL,(LPT)
        LD A,(HL)
        POP HL
        CP 13
        RET NZ
        XOR A
        LD (LOK),A
        RET
; 文字 → HL
__RDCH: LD A,1
        LD (CRD),A
        CALL __RDC
        LD L,A
        LD H,0
        RET
; 文字列 → HL の番地、長さ A まで
__RDST: LD B,A
        LD A,1
        LD (CRD),A
        PUSH HL
        LD (HL),0
        INC HL
        LD C,0
        INC B
RDS1:   DEC B
        JR Z,RDS2
        CALL __RPK
        CP 13
        JR Z,RDS2
        CP 26
        JR Z,RDS2
        CALL __RDC
        LD (HL),A
        INC HL
        INC C
        JR RDS1
RDS2:   POP HL
        LD (HL),C
        RET
; 空白を飛ばして、次の空白までを RDW に取る → A=長さ
__RDWD: LD A,1
        LD (CRD),A
        LD HL,RDW+1
        LD BC,0
RW1:    CALL __RPK
        CP 26
        JR Z,RW9
        CP 13
        JR Z,RW3
        CP 33
        JR NC,RW4
        CALL __RDC
        JR RW1
RW3:    CALL __RISF     ;ファイルなら行の終わりも飛ばす
        JR Z,RW9
        CALL __RDC
        JR RW1
RW4:    CALL __RPK
        CP 33
        JR C,RW9
        CALL __RDC
        LD (HL),A
        INC HL
        INC C
        LD A,C
        CP 40
        JR C,RW4
RW9:    LD A,C
        LD (RDW),A
        LD (HL),0
        OR A
        RET
RDW:    DS 43
; 読む相手が画面なら Z
__RISF: PUSH HL
        LD HL,(__RPK+1)
        LD A,L
        CP LOW __CRPK
        JR NZ,RF1
        LD A,H
        CP HIGH __CRPK
RF1:    POP HL
        RET
; 整数: DE に前の値、結果 HL
__RDIN: PUSH DE
        CALL __RDWD
        POP DE
        EX DE,HL
        RET Z
        LD HL,RDW
        CALL __VALI
        LD A,D
        OR E
        RET Z
        LD A,10H
        LD (__IOR),A
        RET
;@ vali
; 文字列 HL → 整数 HL、DE=間違いの場所 (0 ならよい)
__VALI: LD B,(HL)
        LD C,0          ;符号
        LD DE,0
        LD IYH,0        ;読んだ数
        LD IYL,0        ;場所
VI0:    LD A,B
        OR A
        JR Z,VIE
        INC HL
        INC IYL
        LD A,(HL)
        CP 32
        JR NZ,VI1
        DEC B
        JR VI0
VI1:    CP "-"
        JR NZ,VI2
        INC C
        JR VI3
VI2:    CP "+"
        JR Z,VI3
        CP "$"
        JR Z,VIH
        JR VI5
VI3:    DEC B
        JR Z,VIE
        INC HL
        INC IYL
        LD A,(HL)
        CP "$"
        JR Z,VIH
VI5:    SUB "0"
        CP 10
        JR NC,VIX
        PUSH HL
        LD H,D
        LD L,E
        ADD HL,HL
        JR C,VIO
        ADD HL,HL
        JR C,VIO
        ADD HL,DE
        JR C,VIO
        ADD HL,HL
        JR C,VIO
        LD E,A
        LD D,0
        ADD HL,DE
        JR C,VIO
        EX DE,HL
        POP HL
        BIT 7,D         ;32767 を超えたか
        JR Z,VI6
        LD A,D
        CP 80H
        JR NZ,VIX
        LD A,E
        OR A
        JR NZ,VIX
        LD A,C
        OR A
        JR Z,VIX
VI6:    DEC B
        JR Z,VI9
        INC HL
        INC IYL
        LD A,(HL)
        JR VI5
VI9:    LD A,C
        OR A
        LD H,D
        LD L,E
        LD DE,0
        RET Z
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        RET
VIO:    POP HL
VIX:    LD E,IYL
        LD D,0
        LD HL,0
        RET
VIE:    LD E,IYL
        INC E
        LD D,0
        LD HL,0
        RET
VIH:    DEC B
        JR Z,VIE
VH1:    INC HL
        INC IYL
        LD A,(HL)
        SUB "0"
        CP 10
        JR C,VH2
        SUB 7
        AND 0DFH
        CP 16
        JR NC,VIX
        CP 10
        JR C,VIX
VH2:    EX DE,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        OR L
        LD L,A
        EX DE,HL
        DJNZ VH1
        JR VI9
;@ crt
; 画面の操作
__CLS:  LD A,26
        JP __CONO
__CEOL: CALL __ESC
        LD A,"T"
        JP __CONO
__ILN:  CALL __ESC
        LD A,"E"
        JP __CONO
__DLN:  CALL __ESC
        LD A,"R"
        JP __CONO
__ESC:  LD A,27
        JP __CONO
; GotoXY: HL=X DE=Y
__GXY:  CALL __ESC
        LD A,"="
        CALL __CONO
        LD A,E
        ADD A,31
        CALL __CONO
        LD A,L
        ADD A,31
        JP __CONO
; 明るい・ふつう (反転なし/あり は使わず、色で分ける)
__SGR:  CALL __ESC      ;L=番号
        LD A,"["
        CALL __CONO
        LD H,0
        CALL __ITOS
        LD B,(HL)
SG1:    INC HL
        LD A,(HL)
        CALL __CONO
        DJNZ SG1
        LD A,"m"
        JP __CONO
; TextColor(0 黒 1 青 2 赤 3 紫 4 緑 5 水色 6 黄 7 白)
__TCOL: LD A,L
        AND 7
        LD L,A
        LD H,0
        LD DE,TCT
        ADD HL,DE
        LD L,(HL)
        JR __SGR
TCT:    DB 30,34,31,35,32,36,33,37
; Plot(X,Y,色): 160x100 の点
__PLOT: CALL __ESC      ;HL=X DE=Y C=色
        LD A,"P"
        CALL __CONO
        LD A,C
        ADD A,32
        CALL __CONO
        LD A,L
        ADD A,32
        CALL __CONO
        LD A,E
        ADD A,32
        JP __CONO
;@ delay
; Delay(HL ミリ秒)
__DLY:  LD A,H
        OR L
        RET Z
        LD DE,153
DL1:    DEC DE
        LD A,D
        OR E
        JR NZ,DL1
        DEC HL
        JR __DLY
;@ bdos
; BDOS、BIOS を呼ぶ。C=番号 DE=引数 → HL
__BDOS: PUSH IX
        CALL 0005H
        POP IX
        RET
; BIOS: C=番号 (0 が WBOOT の次から数えて WBOOT) DE=引数
__BIOF: PUSH IX
        LD A,C
        ADD A,A
        ADD A,C
        LD B,D
        LD C,E
        CALL __BIOS
        POP IX
        RET
;@ params
; ParamCount → HL
__PCNT: LD HL,0FFH
        CALL PARG
        LD L,C
        LD H,0
        RET
; ParamStr(HL) → IY の文字列 → HL=IY
__PSTX: PUSH IY
        LD (IY+0),0
        PUSH IY
        CALL PARG
        POP DE
        LD A,B
        OR A
        JR Z,PX1
        LD (DE),A
        INC DE
        LD C,B
        LD B,0
        LDIR
PX1:    POP HL
        RET
; L 番目の引数 → HL=場所 B=長さ。C=数
PARG:   LD D,L
        LD HL,PBUF
        LD E,(HL)       ;長さ
        INC HL
        LD C,0
PA1:    LD A,E
        OR A
        JR Z,PA0
        LD A,(HL)
        CP 33
        JR NC,PA2
        INC HL
        DEC E
        JR PA1
PA2:    INC C
        LD B,0
        PUSH HL
PA3:    LD A,E
        OR A
        JR Z,PA4
        LD A,(HL)
        CP 33
        JR C,PA4
        INC HL
        INC B
        DEC E
        JR PA3
PA4:    LD A,C
        CP D
        JR Z,PA5
        POP AF
        JR PA1
PA5:    POP HL
        RET
PA0:    LD B,0
        RET
PBUF    EQU 0080H
;@ fget
; ファイルの 1 文字。FIB の番地は (__CF)
__CF:   DW 0
__FPK:  PUSH HL
        PUSH DE
        LD IY,(__CF)
        LD A,(IY+8)
        CP 128
        JR NC,FG1
        LD E,A
        LD D,0
        LD HL,(__CF)
        ADD HL,DE
        LD DE,48
        ADD HL,DE
        LD A,(HL)
        CP 10           ;LF は読み飛ばす
        JR Z,FG2
        POP DE
        POP HL
        RET
FG2:    INC (IY+8)
        POP DE
        POP HL
        JR __FPK
FG1:    PUSH BC
        PUSH IX
        LD HL,(__CF)
        CALL __FFIL
        POP IX
        POP BC
        POP DE
        POP HL
        JR __FPK
__FRC:  CALL __FPK
        CP 26
        RET Z
        PUSH IY
        LD IY,(__CF)
        INC (IY+8)
        POP IY
        RET
__FRL2: CALL __FPK
        CP 26
        RET Z
        CALL __FRC
        CP 13
        JR NZ,__FRL2
        RET
; 書く
__FWC:  PUSH HL
        PUSH DE
        PUSH BC
        PUSH IY
        LD C,A
        LD IY,(__CF)
        LD A,(IY+8)
        CP 128
        JR C,FW1
        PUSH BC
        PUSH IX
        LD HL,(__CF)
        CALL __FFLS
        POP IX
        POP BC
        LD IY,(__CF)
        LD A,(IY+8)
FW1:    LD E,A
        LD D,0
        LD HL,(__CF)
        ADD HL,DE
        LD DE,48
        ADD HL,DE
        LD (HL),C
        INC (IY+8)
        LD (IY+9),1
        POP IY
        POP BC
        POP DE
        POP HL
        RET
; 装置に書く、装置から読む
__LSTC: PUSH HL
        PUSH DE
        PUSH BC
        LD C,A
        LD A,0FH
        CALL __BIOS
        POP BC
        POP DE
        POP HL
        RET
__AUXC: PUSH HL
        PUSH DE
        PUSH BC
        LD C,A
        LD A,12H
        CALL __BIOS
        POP BC
        POP DE
        POP HL
        RET
__NULC: RET
KBP:    DB 0            ;KBD: 先に見た文字
__KPK:  LD A,(KBP)
        OR A
        RET NZ
        CALL __CONI
        LD (KBP),A
        RET
__KRC:  CALL __KPK
        PUSH AF
        XOR A
        LD (KBP),A
        POP AF
        RET
__KEOL: CALL __KRC
        CP 13
        RET Z
        CP 26
        RET Z
        JR __KEOL
__EFPK: LD A,26         ;読めないとき
        RET
; 書く相手を選ぶ: HL=FIB (0 なら画面)
__WSEL: LD (__CF),HL
        LD A,H
        OR L
        LD DE,__CONO
        JR Z,WE9
        PUSH HL
        POP IY
        LD A,(IY+1)
        BIT 1,(IY+0)
        JR Z,WE2
        OR A
        LD DE,__FWC
        JR Z,WE9
        LD DE,__CONO
        CP 3
        JR C,WE9
        LD DE,__LSTC
        JR Z,WE9
        LD DE,__AUXC
        JR WE9
WE2:    LD A,3          ;書けるように開いていない
        LD (__IOR),A
        LD DE,__NULC
WE9:    LD (__WC+1),DE
        RET
; 読む相手を選ぶ
__RSEL: LD (__CF),HL
        LD A,H
        OR L
        JR Z,RE1
        PUSH HL
        POP IY
        BIT 0,(IY+0)
        JR Z,RE3
        LD A,(IY+1)
        OR A
        JR Z,RE4
        CP 2
        JR Z,RE5
RE1:    LD HL,__CRPK
        LD DE,__CRDC
        LD BC,__CREOL
RE9:    LD (__RPK+1),HL
        LD (__RDC+1),DE
        LD (__REOL+1),BC
        RET
RE3:    LD A,2
        LD (__IOR),A
        LD HL,__EFPK
        LD DE,__EFPK
        LD BC,__NULC
        JR RE9
RE4:    LD HL,__FPK
        LD DE,__FRC
        LD BC,__FRL2
        JR RE9
RE5:    LD HL,__KPK
        LD DE,__KRC
        LD BC,__KEOL
        JR RE9
;@ exec
; Execute と Chain: HL=FCB (開いてある)。小さい読み込み役を上に置いて 0100H から読む
__EXEC: LD DE,EXF
        LD BC,36
        LDIR
        LD HL,EXL
        LD DE,__STK-EXE+EXL-32
        LD BC,EXE-EXL
        LDIR
        LD SP,__STK
        LD DE,0100H
        JP __STK-EXE+EXL-32
EXQ     EQU __STK-EXE-32
EXL:    PUSH DE
        LD C,26
        CALL 0005H
        LD DE,EXF+EXQ
        LD C,20
        CALL 0005H
        POP DE
        OR A
        JP NZ,EXL9+EXQ
        LD HL,128
        ADD HL,DE
        EX DE,HL
        JP EXL+EXQ
EXL9:   LD DE,0080H
        LD C,26
        CALL 0005H
        JP 0100H
EXF:    DS 36
EXE:
