; ============================================================
; 画面と画面エディター（オリジナル）。PC-8001・MZ-80K・MSX で共用
; 機種側が用意するもの (どれも BC DE HL を変えない。桁は 0 から):
;   SPUT A を (CX,CY) に書く   SGET B 行 C 桁の字 → A   SCLR B 行を C 桁から消す
;   SSCR 1 行上げて下の行を消す   SCUR カーソルを (CX,CY) に出す   SHIDE カーソルを消す   SBELL
; MTEXT 入力の前に文字の画面へ戻す (要らない機種は RET だけ)
; 作業: CX CY SCW(桁数) SCH(行数) LINK(行数だけ。1 なら次の行へ続く) EDX EDY
; 制御の文字: 7 ベル 8 左へ 9 桁送り 11 左上 12 消す 13 改行 28 右 29 左 30 上 31 下
; ============================================================
MCHPUT: PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        CP 32
        JR C,PUTCTL
        CALL SPUT
        LD HL,CX
        INC (HL)
        LD A,(SCW)
        CP (HL)
        JR NZ,PUTX
        LD (HL),0       ;行の終わりを越えたら次の行へ続ける
        CALL LINKP
        LD (HL),1
        CALL PUTDN
PUTX:   POP HL
        POP DE
        POP BC
        POP AF
        RET
LINKP:  LD A,(CY)       ;HL=いまの行の LINK
LINKA:  LD HL,LINK
        ADD A,L
        LD L,A
        RET NC
        INC H
        RET
PUTDN:  LD A,(SCH)      ;1 行下へ。下の端なら上げる
        DEC A
        LD HL,CY
        CP (HL)
        JR Z,PUTSC
        INC (HL)
        RET
PUTSC:  CALL SSCR
        LD HL,EDY
        DEC (HL)
        LD HL,LINK+1
        LD DE,LINK
        LD BC,24
        LDIR
        LD A,(SCH)
        DEC A
        CALL LINKA
        LD (HL),0
        RET
PUTCTL: LD HL,PUTX
        PUSH HL
        CP 13
        JR Z,PUTCR
        CP 8
        JR Z,PUTLT
        CP 29
        JR Z,PUTLT
        CP 28
        JR Z,PUTRT
        CP 30
        JR Z,PUTUP
        CP 31
        JR Z,PUTLF
        CP 12
        JP Z,CLS1
        CP 11
        JR Z,PUTHM
        CP 7
        JP Z,SBELL
        CP 9
        RET NZ
PUTTB:  LD A,32
        CALL MCHPUT
        LD A,(CX)
        AND 7
        JR NZ,PUTTB
        RET
PUTCR:  XOR A
        LD (CX),A
        CALL LINKP
        LD (HL),0
        JR PUTDN
PUTLF:  LD A,(SCH)      ;下へ (上げない)
        DEC A
        LD HL,CY
        CP (HL)
        RET Z
        INC (HL)
        RET
PUTUP:  LD HL,CY
        LD A,(HL)
        OR A
        RET Z
        DEC (HL)
        RET
PUTHM:  LD HL,0
        LD (CX),HL
        RET
PUTLT:  LD HL,CX
        LD A,(HL)
        OR A
        JR Z,PUTLT1
        DEC (HL)
        RET
PUTLT1: LD A,(CY)
        OR A
        RET Z
        DEC A
        LD (CY),A
        LD A,(SCW)
        DEC A
        LD (CX),A
        RET
PUTRT:  LD HL,CX
        INC (HL)
        LD A,(SCW)
        CP (HL)
        RET NZ
        LD (HL),0
        LD A,(CY)
        PUSH AF
        CALL PUTLF
        POP AF
        LD HL,CY
        CP (HL)
        RET NZ
        LD A,(SCW)      ;右下の角なら動かない
        DEC A
        LD (CX),A
        RET
CLS1:   PUSH AF         ;画面を消して左上へ
        PUSH BC
        PUSH DE
        PUSH HL
        LD A,(SCH)
        LD B,A
        LD C,0
CLS2:   DEC B
        CALL SCLR
        INC B
        DJNZ CLS2
        LD HL,LINK
        LD B,25
CLS3:   LD (HL),0
        INC HL
        DJNZ CLS3
        LD HL,0
        LD (CX),HL
        JP PUTX
MCLS    EQU CLS1
CLS:    RET NZ
        CALL CLS1
        XOR A
        LD (TTYPOS),A
        RET
MROW:   LD A,(CY)
        INC A
        RET
SCRENF: CALL CHRGTR     ;SCREEN(行,桁) その場所の文字の番号
        CALL SYNCHR
        DB '('
        CALL GETRC
        CALL SYNCHR
        DB ')'
        PUSH HL
        CALL SGET
        CALL SNGFLT
        POP HL
        RET
GETRC:  CALL GETBYT     ;行,桁 (1 から) → B C (0 から)
        LD A,(SCH)
        DEC E
        CP E
        JR Z,GETRCE
        JR C,GETRCE
        PUSH DE
        CALL SYNCHR
        DB ','
        CALL GETBYT
        LD A,(SCW)
        DEC E
        CP E
        JR Z,GETRCE
        JR C,GETRCE
        LD A,E
        POP DE
        LD B,E
        LD C,A
        RET
GETRCE: JP FCERR
LOCATE: CALL GETRC      ;LOCATE 行,桁
        LD A,C
        LD (CX),A
        LD (TTYPOS),A
        LD A,B
        LD (CY),A
        RET
MCHGET: CALL SCUR       ;カーソルを出してキーを待つ
MCHGE1: CALL MCHSNS
        OR A
        JR Z,MCHGE1
        JP SHIDE
; ---- 1 行入力。画面のどの行でも直して Enter で入力できる ----
MLINE:  CALL MTEXT
        LD HL,(CX)      ;入力の始まり
        LD (EDX),HL
EDLP:   CALL MCHGET
        LD HL,EDLP
        PUSH HL
        CP 13
        JP Z,EDEND
        CP 3
        JP Z,EDBRK
        CP 8
        JR Z,EDBS
        CP 127
        JR Z,EDDEL
        CP 18
        JP Z,EDINS
        CP 21
        JP Z,EDCAN
        CP 7
        RET Z
        CP 12
        JR Z,EDCLR
        JP MCHPUT
EDCLR:  CALL CLS1       ;画面を消したら、そこから入力
        LD HL,0
        LD (EDX),HL
        RET
EDBS:   LD HL,(CX)      ;左の字を消す。始まりより前には行かない
        LD A,H
        OR L
        RET Z
        LD DE,(EDX)
        SBC HL,DE
        RET Z
        LD A,(CX)       ;行の頭なら、続きの行のときだけ
        OR A
        JR NZ,EDBS1
        LD A,(CY)
        DEC A
        CALL LINKA
        LD A,(HL)
        OR A
        RET Z
EDBS1:  LD A,29
        CALL MCHPUT
EDDEL:  LD BC,(CX)      ;B=行 C=桁。右の字を 1 つずつ左へ
        LD HL,(CX)
        PUSH HL
EDDE1:  CALL EDNXT
        JR C,EDDE2
        CALL SGET
        CALL SPUT
        LD A,C
        LD (CX),A
        LD A,B
        LD (CY),A
        JR EDDE1
EDDE2:  LD A,32
        CALL SPUT
EDPOP:  POP HL
        LD (CX),HL
        RET
; B 行 C 桁を次の字へ。続きがなければキャリー
EDNXT:  INC C
        LD A,(SCW)
        CP C
        JR NZ,EDNXT1
        LD A,B
        PUSH HL
        CALL LINKA
        LD A,(HL)
        POP HL
        OR A
        SCF
        RET Z
        LD C,0
        INC B
EDNXT1: OR A
        RET
EDINS:  LD HL,(CX)      ;空白を 1 つ入れる
        PUSH HL
        LD B,H
        LD C,L
        LD E,32         ;E=押し出された字
EDIN1:  CALL SGET
        LD D,A
        LD A,E
        CALL SPUT
        LD E,D
        CALL EDNXT
        JR C,EDPOP
        LD A,C
        LD (CX),A
        LD A,B
        LD (CY),A
        JR EDIN1
EDCAN:  CALL EDTOP      ;行を全部消す
        LD (CY),A
        LD A,C
        LD (CX),A
EDCAN1: CALL SCLR
        LD A,B
        CALL LINKA
        LD A,(HL)
        LD (HL),0
        OR A
        RET Z
        INC B
        LD C,0
        JR EDCAN1
; いまの行の始まり → B 行 (A も) C 桁
EDTOP:  LD A,(CY)
        LD B,A
EDTOP1: LD A,B
        OR A
        JR Z,EDTOP2
        DEC A
        CALL LINKA
        LD A,(HL)
        OR A
        JR Z,EDTOP2
        DEC B
        JR EDTOP1
EDTOP2: LD C,0          ;入力を始めた行なら、始めた桁から
        LD A,(EDY)
        CP B
        JR NZ,EDTOP3
        LD A,(EDX)
        LD C,A
EDTOP3: LD A,B
        RET
EDBRK:  POP HL
        XOR A
        LD (BUF),A
        SCF
        RET
EDEND:  POP HL
        CALL EDTOP
        LD DE,BUF
        LD HL,BUF       ;HL=空白でない最後の字の次
EDEN1:  CALL SGET
        LD (DE),A
        INC DE
        CP 32
        JR Z,EDEN2
        LD H,D
        LD L,E
EDEN2:  PUSH HL
        LD HL,BUF+254
        OR A
        SBC HL,DE
        POP HL
        JR Z,EDEN3
        CALL EDNXT
        JR NC,EDEN1
EDEN3:  LD (HL),0
        LD A,B          ;カーソルは行の最後へ
        LD (CY),A
        XOR A
        LD (CX),A
        INC A
        LD (TTYPOS),A
        LD HL,BUF
        OR A
        RET
