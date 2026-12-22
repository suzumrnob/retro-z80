; ============================================================
; PC-8001 用ファームウェア（オリジナル。NEC の N-BASIC は含まない）
; 0257H の 1 文字表示と、画面・カーソル・キーボードの作りは実機に合わせてある
; ============================================================
VRAM    EQU 0F300H      ;1 行 120 バイト: 文字 80 + 属性 20 組
SHAD    EQU 0EA00H      ;文字ごとの属性の控え (80x25)
SYSV    EQU 0F1D0H
CX      EQU SYSV        ;桁
CY      EQU SYSV+1      ;行
SCW     EQU SYSV+2
SCH     EQU SYSV+3
CURATR  EQU SYSV+4      ;いまの属性
EDX     EQU SYSV+5
EDY     EQU SYSV+6
CURCOL  EQU SYSV+7
W40     EQU SYSV+8      ;40 桁なら 1
P30     EQU SYSV+9      ;ポート 30H・40H に出した値
P40     EQU SYSV+10
LINK    EQU SYSV+11     ;25 バイト
MONBUF  EQU 0FF00H
MSTK    EQU 0FFF0H
DKC     EQU 0E0H
DKP     EQU 0E1H
DKD     EQU 0E2H
DKX     EQU 0E3H
MONC    EQU 0E8H
MONA    EQU 0E9H
KEYP    EQU 0ECH        ;打った文字 (なければ 0)
BRKP    EQU 0EDH
LPTP    EQU 0EEH
        JP START
        DS 5,0
        RET             ;08H
        DS 7,0
        RET             ;10H
        DS 7,0
        RET             ;18H
        DS 7,0
        RET             ;20H
        DS 7,0
        RET             ;28H
        DS 7,0
        JP BRKPT        ;30H ブレークポイント
        DS 5,0
        EI              ;38H 割り込み (使わない)
        RET
        DS 44,0
        RETN            ;66H NMI
START:  DI
        LD SP,MSTK
        LD HL,SYSV
        LD B,48
START1: LD (HL),0
        INC HL
        DJNZ START1
        LD A,7
        LD (CURCOL),A
        LD A,0E8H
        LD (CURATR),A
        LD A,80
        LD B,25
        CALL SETSCR
        CALL CLS1
        IN A,(MONA)     ;どちらで起動するか
        CP 3
        JP Z,MON
        JP BASIC
; 画面を A 桁 B 行にする
SETSCR: LD (SCW),A
        CP 80
        LD A,0
        JR Z,SETSC1
        INC A
SETSC1: LD (W40),A
        XOR 1           ;30H: bit0=80 桁 bit1=0 カラー
        LD (P30),A
        OUT (30H),A
        LD A,B
        LD (SCH),A
        XOR A           ;CRTC (uPD3301) を設定
        OUT (51H),A
        LD A,0CEH       ;80 桁
        OUT (50H),A
        LD A,B
        DEC A
        OR 80H
        OUT (50H),A
        LD A,B          ;1 行の線の数 25 行なら 8、20 行なら 10
        CP 25
        LD A,67H
        JR Z,SETSC2
        LD A,69H
SETSC2: OUT (50H),A
        LD A,0BEH
        OUT (50H),A
        LD A,53H        ;カラー・属性 20 組
        OUT (50H),A
        LD A,80H        ;DMA (uPD8257) の 2 番: F300H から
        OUT (68H),A
        XOR A
        OUT (64H),A
        LD A,VRAM/256
        OUT (64H),A
        LD A,0B7H       ;120x25-1 バイトを読む
        OUT (65H),A
        LD A,8BH
        OUT (65H),A
        LD A,0C4H
        OUT (68H),A
        LD A,43H
        OUT (51H),A
        LD A,20H        ;表示を始める
        OUT (51H),A
        RET
        DS 0257H-$,0
        JP MCHPUT       ;257H A の文字を表示
        JP MCHSNS       ;25AH キーを調べる (なければ 0)
        JP MCHGET       ;25DH キーを待つ
        JP CLS1         ;260H 画面を消す
; ---- 画面のメモリ ----
; A 行 → HL=文字の番地 (A DE を壊す)
ROWAD:  LD L,A          ;120 倍
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        OR A
        SBC HL,DE
        LD DE,VRAM
        ADD HL,DE
        RET
; A 行 → HL=属性の控えの番地
ROWSH:  LD L,A          ;80 倍
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        LD DE,SHAD
        ADD HL,DE
        RET
COLAD:  LD A,(W40)      ;HL に桁 C を足す (40 桁なら 2 倍)
        OR A
        LD A,C
        JR Z,COLAD1
        ADD A,A
COLAD1: ADD A,L
        LD L,A
        RET NC
        INC H
        RET
SPUT:   PUSH BC
        PUSH DE
        PUSH HL
        PUSH AF
        LD BC,(CX)      ;C=桁 B=行
        LD A,B
        CALL ROWAD
        CALL COLAD
        POP AF
        LD (HL),A
        LD A,B
        CALL ROWSH
        CALL COLAD
        LD A,(CURATR)
        CP (HL)
        JR Z,SPUTX
        LD (HL),A
        LD A,(W40)
        OR A
        JR Z,SPUT1
        INC HL
        LD A,(CURATR)
        LD (HL),A
SPUT1:  LD A,B
        CALL ENCODE
SPUTX:  POP HL
        POP DE
        POP BC
        RET
SGET:   PUSH DE
        PUSH HL
        LD A,B
        CALL ROWAD
        CALL COLAD
        LD A,(HL)
        OR A
        JR NZ,SGET1
        LD A,32
SGET1:  POP HL
        POP DE
        RET
SCLR:   PUSH BC
        PUSH DE
        PUSH HL
        LD A,B
        CALL ROWAD
        CALL COLAD
        PUSH BC
        CALL SCLRN
        LD A,32
SCLR1:  LD (HL),A
        INC HL
        DJNZ SCLR1
        POP BC
        LD A,B
        CALL ROWSH
        CALL COLAD
        PUSH BC
        CALL SCLRN
        LD A,(CURATR)
SCLR2:  LD (HL),A
        INC HL
        DJNZ SCLR2
        POP BC
        LD A,B
        CALL ENCODE
        POP HL
        POP DE
        POP BC
        RET
SCLRN:  LD A,(W40)      ;B=残りの桁
        OR A
        LD A,C
        JR Z,SCLRN1
        ADD A,A
SCLRN1: CPL
        ADD A,81
        LD B,A
        RET
; A 行の属性の控えを、20 組の並び (始まりの桁、属性) に直す
ENCODE: PUSH AF
        CALL ROWSH
        POP AF
        PUSH HL
        CALL ROWAD
        LD DE,80
        ADD HL,DE
        POP DE
        LD B,80         ;DE=控え HL=並び
        LD C,0
ENC1:   LD A,(DE)
        CP C
        JR Z,ENC2
        LD C,A
        LD A,80
        SUB B
        LD (HL),A
        INC HL
        LD (HL),C
        INC HL
        LD A,L          ;20 組でいっぱい: 行の番地は 120 おき
        PUSH DE
        PUSH HL
        LD DE,-VRAM
        ADD HL,DE
        CALL ENCFUL
        POP HL
        POP DE
        RET Z
ENC2:   INC DE
        DJNZ ENC1
ENC3:   LD (HL),80      ;残りは使わない印
        INC HL
        LD (HL),C
        INC HL
        PUSH HL
        LD DE,-VRAM
        ADD HL,DE
        CALL ENCFUL
        POP HL
        JR NZ,ENC3
        RET
ENCFUL: LD DE,120       ;HL が 120 の倍数なら Z (HL=0～3000)
        LD A,H
        CP 4
        JR C,ENCFU1
        LD DE,960
        OR A
        SBC HL,DE
        JR ENCFUL
ENCFU1: OR A
        SBC HL,DE
        RET Z
        JR NC,ENCFU1
        OR 1
        RET
SSCR:   PUSH BC
        PUSH DE
        PUSH HL
        LD HL,VRAM+120
        LD DE,VRAM
        LD BC,120*24
        LDIR
        LD HL,SHAD+80
        LD DE,SHAD
        LD BC,80*24
        LDIR
        LD A,(SCH)
        DEC A
        LD B,A
        LD C,0
        CALL SCLR
        POP HL
        POP DE
        POP BC
        RET
SCUR:   PUSH AF         ;カーソルは CRTC に出させる
        LD A,81H
        OUT (51H),A
        LD A,(W40)
        OR A
        LD A,(CX)
        JR Z,SCUR1
        ADD A,A
SCUR1:  OUT (50H),A
        LD A,(CY)
        OUT (50H),A
        POP AF
        RET
SHIDE:  PUSH AF
        LD A,80H
        OUT (51H),A
        XOR A
        OUT (50H),A
        OUT (50H),A
        POP AF
        RET
SBELL:  PUSH AF
        PUSH BC
        LD A,(P40)
        OR 20H
        OUT (40H),A
        LD BC,0
SBELL1: DEC BC
        LD A,B
        OR C
        JR NZ,SBELL1
        LD A,(P40)
        OUT (40H),A
        POP BC
        POP AF
        RET
; ---- 点 ---- D=x E=y A=色 (8 なら消す)
DOTAD:  LD A,E          ;HL=文字の番地 IX=控え B=行 C=桁 (80 桁の数え方) A=ビット
        SRL A
        SRL A
        LD B,A
        LD C,D
        SRL C
        PUSH DE
        CALL ROWSH
        LD A,C
        ADD A,L
        LD L,A
        JR NC,DOTAD1
        INC H
DOTAD1: PUSH HL
        POP IX
        LD A,B
        CALL ROWAD
        LD A,C
        ADD A,L
        LD L,A
        JR NC,DOTAD2
        INC H
DOTAD2: POP DE
        LD A,E
        AND 3
        BIT 0,D
        JR Z,DOTAD3
        ADD A,4
DOTAD3: LD D,A
        INC D
        LD A,80H
DOTAD4: RLCA
        DEC D
        JR NZ,DOTAD4
        RET
DOTPUT: PUSH AF
        CALL DOTAD
        LD E,A
        BIT 4,(IX+0)
        JR NZ,DOTP2
        POP AF
        PUSH AF
        CP 8
        JR NC,DOTPX
        LD (HL),0
DOTP2:  POP AF
        PUSH AF
        CP 8
        JR NC,DOTP5
        RRCA
        RRCA
        RRCA
        OR 18H
        LD D,A
        LD A,(HL)
        OR E
DOTP3:  LD (HL),A
        LD A,(IX+0)
        CP D
        JR Z,DOTPX
        LD (IX+0),D
        LD A,B
        CALL ENCODE
DOTPX:  POP AF
        RET
DOTP5:  LD A,E          ;消す。点がなくなったら空白に戻す
        CPL
        AND (HL)
        LD D,(IX+0)
        JR NZ,DOTP3
        LD D,0E8H
        LD A,32
        JR DOTP3
DOTGET: CALL DOTAD
        BIT 4,(IX+0)
        JR Z,DOTG0
        AND (HL)
        JR Z,DOTG0
        LD A,(IX+0)
        RLCA
        RLCA
        RLCA
        AND 7
        RET
DOTG0:  XOR A
        RET
DOTW    EQU 160
DOTH    EQU 100
GCMAX   EQU 8
GCERA   EQU 8
GFAST   EQU 0
; ---- キー ----
MCHSNS: IN A,(KEYP)
        RET
MBREAK: IN A,(BRKP)
        OR A
        RET
MLPT:   OUT (LPTP),A
        RET
MINIT:  LD A,80
        LD (LINLEN),A
        RET
MTEXT:
GRPRST: RET
MEMTOP: LD HL,0E9FFH
        RET
; WIDTH 40 / WIDTH 80[,20|25]
MWIDTH: LD A,(HL)
        CP ','
        LD A,(SCH)
        LD E,A
        JR NZ,MWID1
        CALL CHRGTR
        CALL GETBYT
        CP 20
        JR Z,MWID1
        CP 25
        JP NZ,FCERR
MWID1:  LD A,(LINLEN)
        CP 40
        JR Z,MWID2
        CP 80
        RET NZ
MWID2:  PUSH HL
        LD B,E
        CALL SETSCR
        CALL CLS1
        XOR A
        LD (TTYPOS),A
        POP HL
        RET
