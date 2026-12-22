; ============================================================
; MZ-80K 用ファームウェア（オリジナル。シャープの SP-1002 は含まない）
; 0000H～0FFFH が ROM。BASIC は 1200H からの RAM に置く（実機ではカセットから読む）
; よく使われた入口 0006 000C 0012 0015 001B 001E 003E 0044 0047 は実機に合わせてある
; （文字の番号は MZ の独自のものではなく ASCII と JIS カナ）
; ============================================================
VRAM    EQU 0D000H
PIOA    EQU 0E000H      ;8255: A=キーの行 B=キー C=カセットなど
PIOB    EQU 0E001H
PIOC    EQU 0E002H
PIOCT   EQU 0E003H
TIM0    EQU 0E004H      ;8253 の 0 番: 音の高さ (1MHz を割る)
TIMCT   EQU 0E007H
SNDG    EQU 0E008H      ;bit0=1 で音が出る
SYSV    EQU 1180H
CX      EQU SYSV        ;桁
CY      EQU SYSV+1      ;行
CURON   EQU SYSV+2
SCW     EQU SYSV+3
SCH     EQU SYSV+4
EDX     EQU SYSV+5
EDY     EQU SYSV+6
CURCOL  EQU SYSV+7
LINK    EQU SYSV+8      ;25 バイト
RATIO   EQU 11A1H       ;音の高さ (実機と同じ番地)
MONBUF  EQU 1100H
MSTK    EQU 10F0H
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
        DS 3,0
        JP LETNL        ;06H 改行
        JP LETNL        ;09H
        JP PRNTS        ;0CH 空白
        JP PRNTS
        JP MCHPUT       ;12H A の文字を表示
        JP MSG          ;15H DE から CR までを表示
        JP MSG          ;18H
        JP MCHSNS       ;1BH キーを調べる (なければ 0)
        JP BRKEY        ;1EH BREAK なら Z
        DS 0030H-$,0
        JP BRKPT        ;30H ブレークポイント (実機では MELDY)
        DS 5,0
        EI              ;38H 割り込み (使わない)
        RET
        DS 4,0
        JP SBELL        ;3EH ベル
        DS 3,0
        JP MSTA         ;44H RATIO の高さで音を出す
        JP MSTP         ;47H 音を止める
        DS 66H-$,0
        RETN
START:  DI
        LD SP,MSTK
        LD HL,1000H
        LD DE,1001H
        LD BC,01FFH
        LD (HL),0
        LDIR
        LD A,40
        LD (SCW),A
        LD A,25
        LD (SCH),A
        LD A,1
        LD (CURCOL),A
        LD A,8AH        ;8255: A 出力 B 入力 C 上 入力・下 出力
        LD (PIOCT),A
        LD A,36H        ;8253 の 0 番: 四角い波
        LD (TIMCT),A
        CALL MSTP
        CALL CLS1
        IN A,(MONA)     ;どちらで起動するか
        CP 3
        JP Z,MON
        JP BASIC
LETNL:  LD A,13
        JP MCHPUT
PRNTS:  LD A,32
        JP MCHPUT
MSG:    PUSH DE
MSG1:   LD A,(DE)
        INC DE
        CP 13
        JR Z,MSG2
        CALL MCHPUT
        JR MSG1
MSG2:   POP DE
        RET
BRKEY:  IN A,(BRKP)
        OR A
        JR Z,BRKEY1
        XOR A
        RET
BRKEY1: INC A
        RET
; ---- 画面 ----
; B 行 C 桁 → HL
SADR:   PUSH DE
        LD L,B          ;40 倍
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        LD E,C
        LD D,VRAM/256
        ADD HL,DE
        POP DE
        RET
SPUT:   PUSH BC
        PUSH DE
        PUSH HL
        LD E,A          ;表示の番号に直す
        LD D,0
        LD HL,CTAB
        ADD HL,DE
        LD E,(HL)
        LD BC,(CX)
        CALL SADR
        LD (HL),E
        POP HL
        POP DE
        POP BC
        RET
SGET:   PUSH DE
        PUSH HL
        CALL SADR
        LD E,(HL)
        LD D,0
        LD HL,DTAB
        ADD HL,DE
        LD A,(HL)
        POP HL
        POP DE
        RET
SCLR:   PUSH BC
        PUSH HL
        CALL SADR
        LD A,40
        SUB C
        LD B,A
SCLR1:  LD (HL),0
        INC HL
        DJNZ SCLR1
        POP HL
        POP BC
        RET
SSCR:   PUSH BC
        PUSH DE
        PUSH HL
        LD HL,VRAM+40
        LD DE,VRAM
        LD BC,960
        LDIR
        LD BC,24*256
        CALL SCLR
        POP HL
        POP DE
        POP BC
        RET
SCUR:   LD A,1          ;(A は使ってよい)
        LD (CURON),A
        RET
SHIDE:  PUSH AF
        XOR A
        LD (CURON),A
        POP AF
        RET
; ---- 点 (80x50。1 文字を 2x2 に分ける) ---- D=x E=y A=色 (8 か 0 なら消す)
DOTAD:  LD B,E
        SRL B
        LD C,D
        SRL C
        CALL SADR
        LD A,1
        BIT 0,D
        JR Z,DOTAD1
        ADD A,A
DOTAD1: BIT 0,E
        JR Z,DOTAD2
        ADD A,A
        ADD A,A
DOTAD2: LD E,A
        LD A,(HL)
        CP 0F0H
        RET NC
        LD A,0F0H       ;図形でなければ、空の図形とみなす
        SCF
        RET
DOTPUT: OR A
        JR Z,DOTP1
        CP 8
        JR NC,DOTP1
        CALL DOTAD
        OR E
        LD (HL),A
        RET
DOTP1:  CALL DOTAD
        RET C
        LD D,A
        LD A,E
        CPL
        AND D
        CP 0F0H
        JR NZ,DOTP2
        XOR A
DOTP2:  LD (HL),A
        RET
DOTGET: CALL DOTAD
        AND E
        RET Z
        LD A,1
        RET
DOTW    EQU 80
DOTH    EQU 50
GCMAX   EQU 8
GCERA   EQU 8
GFAST   EQU 0
; ---- 音 ----
MSTA:   PUSH AF
        PUSH HL
        LD HL,(RATIO)
        LD A,L
        LD (TIM0),A
        LD A,H
        LD (TIM0),A
        LD A,1
        LD (SNDG),A
        POP HL
        POP AF
        RET
MSTP:   PUSH AF
        XOR A
        LD (SNDG),A
        POP AF
        RET
SBELL:  PUSH AF
        PUSH BC
        PUSH HL
        LD HL,1136
        LD (RATIO),HL
        CALL MSTA
        LD BC,100
        CALL WAITMS
        CALL MSTP
        POP HL
        POP BC
        POP AF
        RET
WAITMS: LD A,B          ;BC ミリ秒待つ
        OR C
        RET Z
        LD A,150
WAITM1: DEC A
        JR NZ,WAITM1
        DEC BC
        JR WAITMS
; ---- キー ----
MCHSNS: IN A,(KEYP)
        RET
MBREAK: IN A,(BRKP)
        OR A
        RET
MLPT:   OUT (LPTP),A
        RET
MINIT:  LD A,40
        LD (LINLEN),A
        RET
MTEXT:
GRPRST: RET
MWIDTH: RET
MEMTOP: LD HL,0CFFFH
        RET
