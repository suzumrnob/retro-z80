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
TBRK:   IN A,(BRKP)
        OR A
        RET Z
        CALL TOFCAS
        LD SP,(SAVSTK)
        LD HL,(SAVTXT)
        LD DE,NEWSTT
        PUSH DE
        JP STPCC
; 名前 6 文字 → TNAM (足りなければ 0)
TNAME:  PUSH HL
        LD HL,TNAM
        LD B,6
TNAM1:  LD (HL),0
        INC HL
        DJNZ TNAM1
        POP HL
        LD A,(HL)
        OR A
        RET Z
        CP ':'
        RET Z
        CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD
        LD HL,TNAM
        LD E,6
        INC D
TNAM2:  DEC D
        JR Z,TNAM3
        LD A,(BC)
        LD (HL),A
        INC BC
        INC HL
        DEC E
        JR NZ,TNAM2
TNAM3:  POP HL
        RET
; CSAVE "NAME": D3H を 10、名前 6、長さ 2、中身、合計
CSAVE:  CALL TNAME
        PUSH HL
        LD HL,(TXTTAB)
        LD A,(HL)
        INC HL
        OR (HL)
        JP Z,FCERR
        CALL SCCPTR
        LD D,11H
        CALL TONCAS
        LD B,3          ;始めに音だけを出す
CSAV0:  LD DE,0
CSAV1:  DEC DE
        LD A,D
        OR E
        JR NZ,CSAV1
        DJNZ CSAV0
        LD B,10
CSAV2:  LD A,0D3H
        CALL TWRITE
        DJNZ CSAV2
        LD HL,TNAM
        LD B,6
CSAV3:  LD A,(HL)
        CALL TWRITE
        INC HL
        DJNZ CSAV3
        LD HL,(TXTTAB)
        EX DE,HL
        LD HL,(VARTAB)
        OR A
        SBC HL,DE
        LD B,H
        LD C,L
        EX DE,HL
        LD A,C
        CALL TWRITE
        LD A,B
        CALL TWRITE
        XOR A
        LD (TSUM),A
CSAV4:  LD A,(HL)
        CALL TWRITE
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,CSAV4
        LD A,(TSUM)
        CALL TWRITE
        LD B,4
CSAV5:  XOR A
        CALL TWRITE
        DJNZ CSAV5
        CALL TOFCAS
        POP HL
        RET
; CLOAD ["NAME"]
CLOAD:  CALL TNAME
        CALL SCRTCH
        LD D,14H
        CALL TONCAS
CLOA1:  LD B,10
CLOA2:  CALL TREAD
        CP 0D3H
        JR NZ,CLOA1
        DJNZ CLOA2
        LD HL,TNAM2B
        LD B,6
CLOA3:  CALL TREAD
        LD (HL),A
        INC HL
        DJNZ CLOA3
        LD HL,TNAM2B
        LD DE,TNAM
        LD B,6
        LD A,(DE)
        OR A
        JR Z,CLOA5
CLOA4:  LD A,(DE)
        CP (HL)
        JR NZ,CLOSK
        INC HL
        INC DE
        DJNZ CLOA4
CLOA5:  LD HL,CLFND
        CALL CLMSG
        CALL TREAD
        LD C,A
        CALL TREAD
        LD B,A
        LD HL,(TXTTAB)
        PUSH HL
        ADD HL,BC
        JR C,CLOAE
        LD DE,(FRETOP)
        CALL CPHLDE
        JR NC,CLOAE
        POP HL
        XOR A
        LD (TSUM),A
CLOA6:  CALL TREAD
        LD (HL),A
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,CLOA6
        LD A,(TSUM)
        LD C,A
        CALL TREAD
        PUSH AF
        CALL TOFCAS
        POP AF
        CP C
        JR NZ,CLOAE
        LD (VARTAB),HL
        CALL LINKER
        CALL RUNC
        JP READY
CLOSK:  LD HL,CLSKP
        CALL CLMSG
        JR CLOA1
CLOAE:  CALL TOFCAS
        CALL SCRTCH
        LD E,ERRDIO
        JP ERROR
CLMSG:  CALL STROUT
        LD HL,TNAM2B
        LD B,6
CLMSG1: LD A,(HL)
        INC HL
        CP 32
        CALL NC,OUTDO
        DJNZ CLMSG1
        JP CRDO
CLFND:  DB "Found:",0
CLSKP:  DB "Skip :",0
