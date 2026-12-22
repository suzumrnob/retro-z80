; ============================================================
; BASIC 計算パッケージ その 1（オリジナル。GW-BASIC の計算部は 8088 専用のため Z80 用に書き下ろし）
; 数の形は Microsoft 形式: 指数 1 バイト (128 足し) と、最上位ビットを符号に替えた仮数 (単 3・倍 7 バイト)
; 単精度をレジスタに置くとき B=指数 C=仮数上 D=中 E=下。演算は BCDE と FAC、結果は FAC
; ============================================================
; ---- 型しらべ: 整数=負  文字列=ゼロ  単精度=キャリー  倍精度=キャリーなし ----
_GETYP: LD A,(VALTYP)
        CP 8
        DEC A
        DEC A
        DEC A
        RET
VALINT: LD A,2
        JR SETVT
VALSNG: LD A,4
        JR SETVT
VALDBL: LD A,8
SETVT:  LD (VALTYP),A
        RET
FRCSTR:
CHKSTR: CALL _GETYP
        RET Z
        JP TMERR
CONIA:  LD L,A
        RLCA
        SBC A,A
        LD H,A
MAKINT: LD (FACLO),HL
        JR VALINT
POPHRT: POP HL
        RET
; ---- 移動 ----
MOVFR:  LD (FACLO),DE
        LD (FAC-1),BC
        RET
MOVRF:  LD DE,(FACLO)
        LD BC,(FAC-1)
        RET
MOVFM:  PUSH DE
        LD DE,FACLO
        CALL MOVEX
        POP DE
        RET
MOVMF:  PUSH AF
        PUSH DE
        PUSH BC
        LD DE,FACLO
        LD BC,4
        EX DE,HL
        LDIR
        EX DE,HL
        POP BC
        POP DE
        POP AF
        RET
MOVEX:  LD BC,4         ;(HL)→(DE)
        LDIR
        RET
MOVE:   LD B,4
MOVE1:  LD C,B          ;(DE)→(HL) B バイト
        LD B,0
        JR MOVEC
VMOVE:  LD A,(VALTYP)
        LD C,A
        LD B,0
MOVEC:  EX DE,HL
        LDIR
        EX DE,HL
        LD A,C
        RET
MOVRM:  LD E,(HL)
        INC HL
GETBCD: LD D,(HL)
        INC HL
        LD C,(HL)
        INC HL
        LD B,(HL)
INXHRT: INC HL
        RET
PUSHF:  EX DE,HL        ;FAC をスタックへ。HL は変えない
        LD HL,(FACLO)
        EX (SP),HL
        PUSH HL
        LD HL,(FAC-1)
        EX (SP),HL
        PUSH HL
        EX DE,HL
        RET
VMOVFA: LD HL,ARGLO
VMOVFM: CALL VDFACS
        EX DE,HL
        JR VMOVE
VMOVAF: LD HL,ARGLO
VMOVMF: CALL VDFACS
        JR VMOVE
; 倍精度は 8 バイト、それ以外は FACLO から
VDFACS: LD DE,FACLO
        CALL _GETYP
        RET C
        LD DE,DFACLO
        RET
BLTU:   CALL REASON
BLTUC:  PUSH DE         ;BC=上端 HL=移す先の上端 DE=下端
        PUSH HL
        LD H,B
        LD L,C
        OR A
        SBC HL,DE
        INC HL
        EX (SP),HL
        LD D,H
        LD E,L
        LD H,B
        LD L,C
        POP BC
        LDDR
        LD B,D
        LD C,E
        INC BC
        POP HL
        LD D,H
        LD E,L
        RET
; ---- ゼロ・符号 ----
ZERO:   LD HL,0
        LD (FACLO),HL
        LD (FAC-1),HL
        RET
_DZERO: PUSH HL
        LD HL,0
        LD (DFACLO),HL
        LD (DFACLO+2),HL
        CALL ZERO
        POP HL
        RET
VSIGN:  CALL _GETYP
        JP Z,TMERR
        JP P,SIGNF
        LD HL,(FACLO)
ISIGN:  LD A,H
        OR L
        RET Z
        LD A,H
        JR ICOMPS
SIGN:   CALL _GETYP
        JP Z,TMERR
        JP M,VSIGN
SIGNF:  LD A,(FAC)
        OR A
        RET Z
SIGNC:  LD A,(FAC-1)
        JR ICOMPS
FCOMPS: CPL
ICOMPS: RLA
SIGNS:  SBC A,A
        RET NZ
INRART: INC A
        RET
SGN:    CALL VSIGN
        JP CONIA
ABSFN:  CALL VSIGN
        RET P
VNEG:   CALL _GETYP
        JP Z,TMERR
        JP M,INEG
NEG:
_NEG:   LD HL,FAC-1
        LD A,(HL)
        XOR 80H
        LD (HL),A
        RET
INEG:   LD HL,(FACLO)
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        CP 80H          ;-(-32768) は単精度に
        JR NZ,MAKIN2
        LD A,L
        OR A
        JR NZ,MAKIN2
INEG2:  EX DE,HL        ;HL を符号なしの整数として単精度に
        CALL VALSNG
        XOR A
        LD B,98H
FLOATR: LD C,B          ;A:DE → 単精度 (B=指数)
        EX DE,HL
        LD B,0
        LD (MSGN),A
        XOR A
        JP NORMX
MAKIN2: JP MAKINT
; ---- 単精度の加減 ----
FADDS:  CALL MOVRM
        JR FADD
FSUBS:  CALL MOVRM
FSUB:   CALL _NEG
FADD:   LD A,B
        OR A
        RET Z
        LD A,(FAC)
        OR A
        JP Z,MOVFR
        SUB B
        JR NC,FADD1
        NEG
        LD HL,(FACLO)
        PUSH HL
        LD HL,(FAC-1)
        CALL MOVFR
        LD B,H
        LD C,L
        POP DE
FADD1:  CP 26
        RET NC
        LD H,A
        LD A,(FAC-1)
        LD L,A
        LD (MSGN),A
        XOR C
        LD (MSUB),A
        LD A,L
        OR 80H
        LD (MTM),A
        SET 7,C
        LD A,H
        LD B,0
FADD2:  CP 8
        JR C,FADD3
        LD B,E
        LD E,D
        LD D,C
        LD C,0
        SUB 8
        JR FADD2
FADD3:  OR A
        JR Z,FADD5
FADD4:  SRL C
        RR D
        RR E
        RR B
        DEC A
        JR NZ,FADD4
FADD5:  LD HL,(FACLO)
        LD A,(MSUB)
        RLA
        LD A,(MTM)
        JR C,FADD6
        ADD HL,DE
        ADC A,C
        LD C,A
        LD A,(FAC)
        LD D,A
        LD A,C
        LD C,D
        JP NC,ROUNDX
        RRA
        RR H
        RR L
        RR B
        INC C
        JP Z,FOVER
        JP ROUNDX
FADD6:  XOR A
        SUB B
        LD B,A
        SBC HL,DE
        LD A,(MTM)
        SBC A,C
        LD D,A
        LD A,(FAC)
        LD C,A
        LD A,D
        JR NC,NORMX
        LD D,A          ;引きすぎたので符号を反す
        LD A,(MSGN)
        XOR 80H
        LD (MSGN),A
        XOR A
        SUB B
        LD B,A
        LD A,0
        SBC A,L
        LD L,A
        LD A,0
        SBC A,H
        LD H,A
        LD A,0
        SBC A,D
; A:H:L:B = 仮数  C=指数  MSGN=符号 → 正規化して FAC へ
NORMX:  LD D,A
        OR H
        OR L
        OR B
        JP Z,ZERO
        LD A,D
NORM1:  OR A
        JP M,ROUNDX
        JR NZ,NORM2
        LD A,C          ;8 ビットまとめて
        SUB 8
        JR C,FUNDER
        JR Z,FUNDER
        LD C,A
        LD A,H
        LD H,L
        LD L,B
        LD B,0
        JR NORM1
NORM2:  SLA B
        ADC HL,HL
        RLA
        DEC C
        JR NZ,NORM1
FUNDER: JP ZERO
ROUNDX: SLA B
        JR NC,ROUND1
        INC L
        JR NZ,ROUND1
        INC H
        JR NZ,ROUND1
        INC A
        JR NZ,ROUND1
        LD A,80H
        INC C
        JP Z,FOVER
ROUND1: LD (FACLO),HL
        LD B,A
        LD A,(MSGN)
        AND 80H
        RES 7,B
        OR B
        LD L,A
        LD H,C
        LD (FAC-1),HL
        RET
; あふれ: 最大の数を入れて知らせる
FOVER:  LD HL,0FFFFH
        LD (FACLO),HL
        LD (DFACLO),HL
        LD (DFACLO+2),HL
        LD A,(MSGN)
        OR 7FH
        LD L,A
        LD (FAC-1),HL
        JP MOVERR
; ---- 乗算 FAC=BCDE*FAC ----
FMULS:  CALL MOVRM
FMULT:  LD A,(FAC)
        OR A
        RET Z
        LD A,B
        OR A
        JP Z,ZERO
        LD HL,FAC-1
        LD A,C
        XOR (HL)
        LD (MSGN),A
        LD A,(FAC)
        CALL MEXPA      ;指数の和
        LD (FAC),A
        SET 7,(HL)
        SET 7,C
        LD A,(FACLO)
        LD B,A
        XOR A
        LD H,A
        LD L,A
        CALL FMB
        EX AF,AF'
        LD A,(FACLO+1)
        LD B,A
        EX AF,AF'
        CALL FMB
        EX AF,AF'
        LD A,(FAC-1)
        LD B,A
        EX AF,AF'
        CALL FMB
        LD D,A
        LD A,(FAC)
        LD C,A
        LD A,D
        JP NORMX
FMB:    CALL FMB4
FMB4:   CALL FMB2
FMB2:   CALL FMB1
FMB1:   OR A
        BIT 0,B
        JR Z,FMB0
        ADD HL,DE
        ADC A,C
FMB0:   RRA
        RR H
        RR L
        RR B
        RET
; A+B-128。小さすぎれば 0 にして呼び出し元の元へ、大きすぎればあふれ
MEXPA:  ADD A,B
        JR C,MEXPA1
        CP 129
        JR C,MEXPU
        ADD A,80H
        RET
MEXPA1: ADD A,80H
        RET NC
MEXPV:  POP AF          ;戻り番地を捨てる
        JP FOVER
MEXPU:  POP AF
        JP _DZERO
; ---- 除算 FAC=BCDE/FAC ----
FDIVS:  CALL MOVRM
        JR FDIV
FDIVT:  POP BC
        POP DE
FDIV:   LD A,(FAC)
        OR A
        JP Z,DIV0
        LD A,B
        OR A
        JP Z,ZERO
        LD HL,FAC-1
        LD A,C
        XOR (HL)
        LD (MSGN),A
        PUSH DE
        LD A,(FAC)
        LD D,A
        LD A,B
        CALL MEXPS
        LD (MTM),A
        LD A,C
        OR 80H
        LD DE,(FACLO)
        LD C,(HL)
        SET 7,C
        POP HL
        LD B,32
FDIV1:  OR A
        SBC HL,DE
        SBC A,C
        JR NC,FDIV2
        ADD HL,DE
        ADC A,C
FDIV2:  CCF
FDIV3:  EXX
        RL E
        RL D
        RL C
        RL B
        EXX
        DEC B
        JR Z,FDIV4
        ADD HL,HL
        RLA
        JR NC,FDIV1
        OR A
        SBC HL,DE
        SBC A,C
        SCF
        JR FDIV3
FDIV4:  EXX
        LD A,B
        LD H,C
        LD L,D
        LD B,E
        PUSH AF
        LD A,(MTM)
        LD C,A
        POP AF
        JP NORMX
; B-A+129
MEXPS:  CALL MEXPQ      ;スタックに DE がある場合
        RET NC
        POP DE
        POP DE
        JR Z,MEXPZ
        JP FOVER
MEXPZ:  JP _DZERO
MEXPD:  LD D,A
        LD A,B
        CALL MEXPQ
        RET NC
        POP DE
        JR Z,MEXPZ
        JP FOVER
; A-D+129。キャリー=範囲の外 (ゼロなら小さすぎ)
MEXPQ:  SUB D
        JR C,MEXPD1
        CP 127
        JR NC,MEXPV2
        ADD A,129
        RET
MEXPV2: OR 1
        SCF
        RET
MEXPD1: SUB 127
        JR C,MEXPU2
        RET NZ          ;キャリーは 0
MEXPU2: XOR A
        SCF
        RET
DIV0:   LD A,C
        LD (MSGN),A
        LD HL,0FFFFH
        LD (FACLO),HL
        LD (DFACLO),HL
        LD (DFACLO+2),HL
        OR 7FH
        LD L,A
        LD (FAC-1),HL
        JP MDV0
; ---- 比較: FAC が BCDE より大きければ 1、同じなら 0、小さければ -1 ----
FCOMP:  LD A,B
        OR A
        JP Z,SIGNF
        LD HL,FAC-1
        LD A,(FAC)
        OR A
        LD A,C
        JP Z,FCOMPS
        XOR (HL)
        LD A,C
        JP M,FCOMPS
        LD HL,FAC
        LD A,B
        CP (HL)
        JR NZ,FCOMPD
        DEC HL
        LD A,C
        CP (HL)
        JR NZ,FCOMPD
        DEC HL
        LD A,D
        CP (HL)
        JR NZ,FCOMPD
        DEC HL
        LD A,E
        SUB (HL)
        RET Z
FCOMPD: RRA             ;キャリー=BCDE のほうが絶対値が小さい
        XOR C
        JR ICOMPS2
ICOMPS2: CPL
        RLA
        SBC A,A
        RET NZ
        INC A
        RET
; DE と HL の比較: DE<HL なら 1
ICMPA:  EX DE,HL        ;NEXT 用 HL と DE を入れ替えた形
        CALL ICOMP
        EX DE,HL
        RET
ICOMP:  LD A,D
        XOR H
        LD A,H
        JP M,ICOMPS
        CP D
        JR NZ,ICOMP1
        LD A,L
        SUB E
        RET Z
ICOMP1: JP SIGNS
; ---- 整数 HL=DE 演算 HL ----
ISUB:   LD A,H
        OR L
        JR Z,IADD
        PUSH HL
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        CP 80H
        JR NZ,ISUB1
        LD A,L
        OR A
        JR NZ,ISUB1
        POP HL          ;-32768 を引く
        CALL IFLT2
        JP FSUB
ISUB1:  CALL IADDT
        JR NC,ISUB2
        POP HL
        CALL IFLT2
        JP FSUB
ISUB2:  POP DE
        JP MAKINT
IADD:   PUSH HL
        CALL IADDT
        JR NC,ISUB2
        POP HL
        CALL IFLT2
        JP FADD
; HL+DE。符号つきであふれたらキャリー
IADDT:  OR A
        ADC HL,DE
        SCF
        RET PE
        OR A
        RET
; DE→BCDE、HL→FAC の単精度に
IFLT2:  PUSH DE
        CALL CONSIH
        POP HL
        CALL PUSHF
        CALL CONSIH
        CALL MOVRF
        POP HL
        LD (FAC-1),HL
        POP HL
        LD (FACLO),HL
        RET
IMULT:  LD A,H
        OR L
        JP Z,MAKINT
        PUSH HL
        PUSH DE
        CALL IMULDV     ;符号を取る B の bit7=結果の符号
        PUSH BC
        LD B,H
        LD C,L
        LD HL,0
        LD A,16
IMUL1:  ADD HL,HL
        JR C,IMULO
        EX DE,HL
        ADD HL,HL
        EX DE,HL
        JR NC,IMUL2
        ADD HL,BC
        JR C,IMULO
IMUL2:  DEC A
        JR NZ,IMUL1
        POP BC
        LD A,H
        OR A
        JP M,IMUL3
        POP DE
        POP DE
        LD A,B
        JR INEGA
IMUL3:  XOR 80H         ;ちょうど -32768 だけは整数
        OR L
        JR NZ,IMUL4
        LD A,B
        OR A
        JP P,IMUL4
        POP DE
        POP DE
        JP MAKINT
IMULO:  POP BC
IMUL4:  POP DE
        POP HL
        CALL IFLT2
        JP FMULT
INEGA:  OR A
        JP P,MAKINT
INEGHL: XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        JP MAKINT
IMULDV: LD A,H
        XOR D
        LD B,A
        CALL INEGH
        EX DE,HL
INEGH:  LD A,H
        OR A
        RET P
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        RET
IDIV:   LD A,H
        OR L
        JR NZ,IDIV1
        LD C,D
        CALL VALSNG
        LD A,C
        LD (MSGN),A
        JP DIV0
IDIV1:  CALL IMULDV     ;DE と HL は入れ替わる: HL=割られる数 DE=割る数
        PUSH BC
        CALL UDIV
        POP BC
        LD A,H
        XOR 80H
        OR L
        JR NZ,IDIV2
        LD A,B          ;32768
        OR A
        JP P,INEG2S
IDIV2:  LD A,B
        JR INEGA
INEG2S: JP INEG2
IMOD:   LD A,H
        OR L
        JR Z,IDIV
        PUSH DE
        CALL IMULDV
        CALL UDIV
        EX DE,HL
        POP AF          ;符号は割られる数と同じ
        JR INEGA
; HL/DE → HL、余り DE
UDIV:   LD B,H
        LD C,L
        LD HL,0
        LD A,16
UDIV1:  SLA C
        RL B
        ADC HL,HL
        OR A
        SBC HL,DE
        JR NC,UDIV2
        ADD HL,DE
        DEC C
UDIV2:  INC C
        DEC A
        JR NZ,UDIV1
        EX DE,HL
        LD H,B
        LD L,C
        RET
UMULT:  PUSH HL         ;DE=BC*DE (符号なし。あふれたら添字の誤り)
        LD HL,0
        LD A,B
        OR C
        JR Z,UMUL3
        LD A,16
UMUL1:  ADD HL,HL
        JP C,BSERR
        EX DE,HL
        ADD HL,HL
        EX DE,HL
        JR NC,UMUL2
        ADD HL,BC
        JP C,BSERR
UMUL2:  DEC A
        JR NZ,UMUL1
UMUL3:  EX DE,HL
        POP HL
        RET
; ---- 型の変換 ----
CONSIH: LD (FACLO),HL
_CSI:   LD HL,(FACLO)   ;整数→単精度
        CALL VALSNG
        LD A,H
        LD (MSGN),A
        OR A
        JP P,CSI1
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
CSI1:   LD A,H
        LD H,L
        LD L,0
        LD B,L
        LD C,90H
        JP NORMX
FRCSNG: CALL _GETYP
        RET C
        JP Z,TMERR
        JP P,_CDS
        CALL VALSNG
        JR _CSI
_CDS:   CALL VALSNG     ;倍→単 (四捨五入)
        LD A,(FAC)
        OR A
        JP Z,ZERO
        LD C,A
        LD HL,(FACLO)
        LD A,(DFACLO+3)
        LD B,A
        LD A,(FAC-1)
        LD (MSGN),A
        OR 80H
        JP ROUNDX
FRCDBL: CALL _GETYP
        RET NC
        JP Z,TMERR
        CALL M,_CSI
_CSD:   LD HL,0
        LD (DFACLO),HL
        LD (DFACLO+2),HL
        JP VALDBL
FRCINT: CALL _GETYP
        LD HL,(FACLO)
        RET M
        JP Z,TMERR
        CALL NC,_CDS
        LD A,(FAC)
        CP 91H
        JP NC,OVERR
        LD C,A
        LD A,90H
        SUB C           ;右へずらす数
        LD C,A
        LD A,(FAC-1)
        LD (MSGN),A
        OR 80H
        LD H,A
        LD A,(FACLO+1)
        LD L,A
        LD A,(FACLO)
        LD B,A
        LD A,C
        CP 17
        JR C,FRCI1
        LD HL,0
        LD B,H
        JR FRCI3
FRCI1:  OR A
        JR Z,FRCI3
FRCI2:  SRL H
        RR L
        RR B
        DEC A
        JR NZ,FRCI2
FRCI3:  SLA B           ;四捨五入
        JR NC,FRCI4
        INC HL
        LD A,H
        OR L
        JP Z,OVERR
FRCI4:  LD A,(MSGN)
        OR A
        LD A,H
        JP M,FRCI5
        OR A
        JP M,OVERR
        JP MAKINT
FRCI5:  CP 80H
        JR C,FRCI6
        JP NZ,OVERR
        LD A,L
        OR A
        JP NZ,OVERR
FRCI6:  JP INEGHL
FIXER:  CALL _GETYP
        RET M
        CALL SIGN
        JP P,VINT
        CALL _NEG
        CALL VINT
        JP VNEG
; INT: 小数部を消し、負で端数があれば 1 引く
VINT:   CALL _GETYP
        RET M
        JP Z,TMERR
        LD B,98H        ;単精度: 指数 98H 以上なら整数
        LD C,3
        LD HL,FACLO
        JR C,VINT1
        LD B,0B8H
        LD C,7
        LD HL,DFACLO
VINT1:  LD A,(FAC)
        OR A
        RET Z
        CP B
        RET NC
        CP 81H
        JR NC,VINT2
        LD A,(FAC-1)    ;1 より小さい
        OR A
        PUSH AF
        CALL _DZERO
        POP AF
        RET P
        LD HL,8180H     ;-1
        LD (FAC-1),HL
        RET
VINT2:  LD D,A
        LD A,B
        SUB D           ;小数のビット数
        LD D,0          ;消したビットの和
VINT3:  CP 8
        JR C,VINT4
        LD E,A
        LD A,D
        OR (HL)
        LD D,A
        LD (HL),0
        INC HL
        LD A,E
        SUB 8
        JR VINT3
VINT4:  LD B,A
        LD A,0FFH
        INC B
        JR VINT6
VINT5:  ADD A,A
VINT6:  DJNZ VINT5
        LD B,A
        CPL
        AND (HL)
        OR D
        LD D,A
        LD A,(HL)
        AND B
        LD (HL),A
        LD A,D
        OR A
        RET Z
        LD A,(FAC-1)
        OR A
        RET P
        CALL _GETYP
        JR NC,VINT7
        LD BC,8180H
        LD DE,0
        JP FADD
VINT7:  LD HL,DM1
        JP DADDM
DM1:    DB 0,0,0,0,0,0,80H,81H
