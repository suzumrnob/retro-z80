; ============================================================
; モニターの画面側（オリジナル）。PC-8001・MZ-80K・MSX で共用
; 中身の処理は装置 (devices.js の MonDevice) が受け持つ
; 機種側が用意するもの: MSTK スタック  MONBUF  MONC MONA BRKP ポート
; ============================================================
MEXIT:
MON:    LD SP,MSTK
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
MONRET: LD SP,MSTK      ;プログラムが RET した。行の途中なら改行する
        LD A,(CX)
        OR A
        LD A,13
        CALL NZ,MCHPUT
        JR MONLP
BRKPT:  OUT (MONA),A    ;装置がレジスタを保存する
        LD SP,MSTK
        JR MONOUT
MONMSG: DB 13,"RETRO-Z80 MONITOR   ? = HELP",13,0
MPRT:   LD A,(HL)
        INC HL
        OR A
        RET Z
        CALL MCHPUT
        JR MPRT
