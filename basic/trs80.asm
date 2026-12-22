; ============================================================
; TRS-80 Model I 用ファームウェア（オリジナル。Radio Shack の ROM は含まない）
; よく使われた入口の番地 002BH 0033H 0049H 0060H 01C9H は実機に合わせてある
; ============================================================
VRAM    EQU 3C00H
CURPTR  EQU 4020H       ;カーソルの番地
CURON   EQU 4022H       ;0 でなければカーソルを出す
WIDE    EQU 4023H       ;1 なら 32 桁
MONBUF  EQU 4100H
CASPRT  EQU 0FFH
DKC     EQU 0E0H
DKP     EQU 0E1H
DKD     EQU 0E2H
DKX     EQU 0E3H
MONC    EQU 0E8H
MONA    EQU 0E9H
KEYP    EQU 0ECH        ;打った文字 (なければ 0)
BRKP    EQU 0EDH        ;BREAK が押されたら 0 以外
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
        DS 2,0
        JP KBSCAN       ;2BH キーを調べる (なければ 0)
        DS 2,0
        JP BRKPT        ;30H ブレークポイント
        JP DSPCHR       ;33H 1 文字表示
        DS 2,0
        RET             ;38H 割り込み (使わない)
        DS 16,0
        JP MCHGET       ;49H キーを待つ
        DS 20,0
        DEC BC          ;60H 待つ
        LD A,B
        OR C
        JR NZ,$-3
        RET
        RETN            ;66H NMI
START:  DI
        LD SP,42F0H
        CALL CLS1
        IN A,(MONA)     ;どちらで起動するか
        CP 3
        JP Z,MON
        JP BASIC
KBSCAN: JP MCHSNS
DSPCHR: JP MCHPUT
        DS 01C9H-$,0
CLS1:   PUSH AF         ;1C9H 画面を消す
        PUSH BC
        PUSH DE
        PUSH HL
        LD HL,VRAM
        LD (CURPTR),HL
        LD DE,VRAM+1
        LD BC,1023
        LD (HL),32
        LDIR
        XOR A
        LD (WIDE),A
        LD (PFF),A
        OUT (CASPRT),A
        POP HL
        POP DE
        POP BC
        POP AF
        RET
PFF     EQU 4024H
MCLS:   JP CLS1
CLS:    RET NZ
        CALL CLS1
        XOR A
        LD (TTYPOS),A
        RET
; ---- 画面に 1 文字 ----
MCHPUT: PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        LD HL,(CURPTR)
        CP 32
        JR C,PUTCTL
        LD (HL),A
        INC HL
        LD A,(WIDE)
        OR A
        JR Z,PUTSC
        INC HL
PUTSC:  LD A,H          ;画面の下まで行ったら 1 行上げる
        CP 40H
        JR C,PUTX
        LD HL,VRAM+64
        LD DE,VRAM
        LD BC,960
        LDIR
        LD H,D
        LD L,E
        LD B,64
PUTSC1: LD (HL),32
        INC HL
        DJNZ PUTSC1
        LD HL,VRAM+960
PUTX:   LD (CURPTR),HL
        POP HL
        POP DE
        POP BC
        POP AF
        RET
PUTCTL: CP 13
        JR Z,PUTCR
        CP 8
        JR Z,PUTBS
        CP 28
        JR Z,PUTHOM
        CP 29
        JR Z,PUTBOL
        CP 30
        JR Z,PUTEOL
        CP 31
        JR Z,PUTEOS
        CP 23
        JR NZ,PUTX
        LD A,8          ;32 桁
        LD (PFF),A
        OUT (CASPRT),A
        LD A,1
        LD (WIDE),A
        JR PUTX
PUTCR:  LD A,L
        AND 0C0H
        LD L,A
        LD DE,64
        ADD HL,DE
        JR PUTSC
PUTBS:  LD A,L
        OR A
        JR NZ,PUTBS1
        LD A,H
        CP 3CH
        JR Z,PUTX
PUTBS1: DEC HL
        JR PUTX
PUTHOM: LD HL,VRAM
        JR PUTX
PUTBOL: LD A,L
        AND 0C0H
        LD L,A
        JR PUTX
PUTEOL: PUSH HL
PUTEO1: LD (HL),32
        INC HL
        LD A,L
        AND 3FH
        JR NZ,PUTEO1
        POP HL
        JR PUTX
PUTEOS: PUSH HL
PUTEO2: LD (HL),32
        INC HL
        LD A,H
        CP 40H
        JR C,PUTEO2
        POP HL
        JR PUTX
; ---- キー ----
MCHSNS: IN A,(KEYP)
        RET
MCHGET: LD A,1
        LD (CURON),A
MCHGE1: IN A,(KEYP)
        OR A
        JR Z,MCHGE1
        PUSH AF
        XOR A
        LD (CURON),A
        POP AF
        RET
MBREAK: IN A,(BRKP)
        OR A
        RET
MLPT:   OUT (LPTP),A
        RET
MLINE:  JP STDLIN
MROW:   PUSH HL
        LD HL,(CURPTR)
        ADD HL,HL
        ADD HL,HL
        LD A,H
        AND 15
        INC A
        POP HL
        RET
MWIDTH: LD A,(LINLEN)   ;WIDTH 32 なら大きい字
        CP 33
        RET NC
        LD A,23
        JP MCHPUT
MINIT:  LD A,64
        LD (LINLEN),A
        RET
GRPRST: RET
MEMTOP: LD HL,0FFFEH
        RET
; ============================================================
; モニター。中身の処理は装置 (devices.js の MonDevice) が受け持つ
; ============================================================
MEXIT:
MON:    LD SP,42F0H
        LD HL,MONMSG
        CALL MPRT
MONLP:  LD A,'*'
        CALL MCHPUT
        LD HL,MONBUF
        LD B,0
MONL1:  CALL MCHGET
        CP 13
        JR Z,MONL3
        CP 8
        JR Z,MONL2
        CP 32
        JR C,MONL1
        LD C,A
        LD A,B
        CP 60
        JR NC,MONL1
        LD A,C
        LD (HL),A
        INC HL
        INC B
        CALL MCHPUT
        JR MONL1
MONL2:  LD A,B
        OR A
        JR Z,MONL1
        DEC B
        DEC HL
        LD A,8
        CALL MCHPUT
        LD A,32
        CALL MCHPUT
        LD A,8
        CALL MCHPUT
        JR MONL1
MONL3:  LD (HL),13
        CALL MCHPUT
        LD HL,MONBUF
MONL4:  LD A,(HL)
        INC HL
        OUT (MONC),A
        CP 13
        JR NZ,MONL4
MONOUT: IN A,(MONC)     ;返事を出す
        OR A
        JR Z,MONL5
        CALL MCHPUT
        IN A,(BRKP)
        OR A
        JR Z,MONOUT
        JR MONLP
MONL5:  IN A,(MONA)
        CP 1
        JR Z,MONGO
        CP 2
        JP Z,BASIC
        JR MONLP
MONGO:  OUT (MONC+2),A  ;装置がレジスタを入れて飛ばす
MONRET: LD SP,42F0H     ;プログラムが RET した。行の途中なら改行する
        LD A,(CURPTR)
        AND 3FH
        LD A,13
        CALL NZ,MCHPUT
        JR MONLP
BRKPT:  OUT (MONA),A    ;装置がレジスタを保存する
        LD SP,42F0H
        JR MONOUT
MONMSG: DB 13,"RETRO-Z80 MONITOR   ? = HELP",13,0
MPRT:   LD A,(HL)
        INC HL
        OR A
        RET Z
        CALL MCHPUT
        JR MPRT
