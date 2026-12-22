; ============================================================
; CP/M 機の ROM（オリジナル）。CP/M を起動する部分とモニター。F800H
; モニターの中身の処理は装置 (devices.js の MonDevice) が受け持つ
; ============================================================
CONS    EQU 00H
COND    EQU 01H
MONC    EQU 0F8H        ;モニター装置
MONA    EQU 0F9H
STK     EQU 0F780H
MONBUF  EQU 0F780H
        ORG 0F800H
        JP START        ;F800 電源を入れたとき
        JP BRKPT        ;F803 ブレークポイント (RST 30H の行き先)
        JP CI           ;F806 1 文字入力 → A
        JP CO           ;F809 C の文字を表示
        JP CSTS         ;F80C 打たれていれば A=FFH
START:  DI
        LD SP,STK
        LD A,0C3H
        LD (0030H),A
        LD HL,BRKPT
        LD (0031H),HL
        IN A,(MONA)     ;どちらで起動するか
        CP 3
        JR Z,MON
; ---- CP/M を起動 ----
CPMBT:  LD A,2          ;C: のトラック 0 レコード 0 を 0080H へ
        OUT (0E0H),A
        XOR A
        OUT (0E1H),A
        OUT (0E2H),A
        OUT (0E3H),A
        OUT (0E6H),A
        LD A,80H
        OUT (0E5H),A
        LD A,1
        OUT (0E7H),A
        IN A,(0E7H)
        OR A
        JR NZ,MON
        JP 0080H
CI:     IN A,(COND)
        OR A
        JR Z,CI
        RET
CO:     LD A,C
PUT:    OUT (COND),A
        RET
CSTS:   IN A,(CONS)
        RET
; ---- モニター ----
MON:    LD SP,STK
        LD HL,MONMSG
        CALL MPRT
MONLP:  LD A,'*'
        CALL PUT
        LD HL,MONBUF
        LD B,0
MONL1:  CALL CI
        CP 13
        JR Z,MONL3
        CP 8
        JR Z,MONL2
        CP 127
        JR Z,MONL2
        CP 32
        JR C,MONL1
        LD C,A
        LD A,B
        CP 74
        JR NC,MONL1
        LD (HL),C
        INC HL
        INC B
        CALL CO
        JR MONL1
MONL2:  LD A,B
        OR A
        JR Z,MONL1
        DEC B
        DEC HL
        PUSH HL
        LD HL,MBS
        CALL MPRT
        POP HL
        JR MONL1
MONL3:  LD (HL),13
        CALL CRLF
        LD HL,MONBUF
MONL4:  LD A,(HL)
        INC HL
        OUT (MONC),A
        CP 13
        JR NZ,MONL4
MONOUT: IN A,(MONC)     ;返事を出す
        OR A
        JR Z,MONL5
        CP 13
        JR NZ,MONO1
        CALL CRLF
        JR MONO2
MONO1:  CALL PUT
MONO2:  IN A,(CONS)     ;何か打てば止める
        OR A
        JR Z,MONOUT
        CALL CRLF
        JR MONLP
MONL5:  IN A,(MONA)
        CP 1
        JR Z,MONGO
        CP 2
        JP Z,CPMBT
        JR MONLP
MONGO:  OUT (0FAH),A    ;装置がレジスタを入れて飛ばす
MONRET: LD SP,STK       ;プログラムが RET した
        CALL CRLF
        JR MONLP
BRKPT:  OUT (MONA),A    ;装置がレジスタを保存する
        LD SP,STK
        JR MONOUT
CRLF:   LD A,13
        CALL PUT
        LD A,10
        JP PUT
MPRT:   LD A,(HL)
        INC HL
        OR A
        RET Z
        CALL PUT
        JR MPRT
MBS:    DB 8,32,8,0
MONMSG: DB 13,10,"RETRO-Z80 MONITOR   ? = HELP   Q = CP/M",13,10,0
        END
