; ---- PC-8001 の BASIC の文 ----
COLOR:  CALL GETBYT     ;COLOR 色 (0～7)
        CP 8
        JP NC,FCERR
        LD (CURCOL),A
        RRCA
        RRCA
        RRCA
        OR 8
        LD (CURATR),A
        RET
BEEPS:  JR NZ,BEEPS1    ;BEEP / BEEP 1 / BEEP 0
        LD A,7
        JP MCHPUT
BEEPS1: CALL GETBYT
        OR A
        JR Z,BEEPS2
        LD A,20H
BEEPS2: LD (P40),A
        OUT (40H),A
        RET
SOUNDS:
SCREEN:
PRTAT:  JP SNERR
; ---- カセット (実機と同じ 600 ボー。uPD8251 で送り受けする) ----
TONCAS: XOR A           ;A を 0 にして 3 回、そのあとリセット
        OUT (21H),A
        OUT (21H),A
        OUT (21H),A
        LD A,40H
        OUT (21H),A
        LD A,0CEH       ;8 ビット・ストップ 2
        OUT (21H),A
        LD A,D          ;D=11H 送る 14H 受ける
        OUT (21H),A
        LD A,(P30)
        OR 8            ;モーターを回す
        LD (P30),A
        OUT (30H),A
        RET
TOFCAS: LD A,(P30)
        AND 0F7H
        LD (P30),A
        OUT (30H),A
        RET
TWRITE: PUSH AF
TWRI1:  CALL TBRK
        IN A,(21H)
        AND 1
        JR Z,TWRI1
        POP AF
        OUT (20H),A
        PUSH BC         ;合計
        LD C,A
        LD A,(TSUM)
        ADD A,C
        LD (TSUM),A
        LD A,C
        POP BC
        RET
TREAD:  CALL TBRK
        IN A,(21H)
        AND 2
        JR Z,TREAD
        IN A,(20H)
        PUSH BC
        LD C,A
        LD A,(TSUM)
        ADD A,C
        LD (TSUM),A
        LD A,C
        POP BC
        RET
TROPEN: LD D,14H
        JR TONCAS
TWOPEN: LD D,11H
        CALL TONCAS
        LD B,3          ;始めに音だけを出す
TWOP1:  LD DE,0
TWOP2:  DEC DE
        LD A,D
        OR E
        JR NZ,TWOP2
        DJNZ TWOP1
        RET
