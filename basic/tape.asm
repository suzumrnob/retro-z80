; ============================================================
; CSAVE と CLOAD（オリジナル）。PC-8001・MZ-80K・MSX で共用
; 機種側が用意するもの: TWOPEN TROPEN 始める  TOFCAS 終わる  TWRITE TREAD A を書く・読む (TSUM に足す。BC DE HL を変えない)
;                       BRKP ポート。待つ間は TBRK を呼ぶ
; ============================================================
TBRK:   IN A,(BRKP)
        OR A
        RET Z
        CALL TOFCAS
TBRK1:  LD SP,(SAVSTK)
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
; CSAVE "NAME": D3H を 10、名前 6、長さ 2、0 を 40、FFH、中身、合計
CSAVE:  CALL TNAME
        PUSH HL
        LD HL,(TXTTAB)
        LD A,(HL)
        INC HL
        OR (HL)
        JP Z,FCERR
        CALL SCCPTR
        CALL TWOPEN     ;モーターを回して、始めの音を出す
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
        PUSH BC
        LD B,40
CSAV3A: XOR A           ;読むときに名前を表示する間
        CALL TWRITE
        DJNZ CSAV3A
        POP BC
        LD A,0FFH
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
        CALL TROPEN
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
CLOA5:  CALL TREAD
        LD C,A
        CALL TREAD
        LD B,A
        PUSH BC
        LD HL,CLFND
        CALL CLMSG
        POP BC
CLOA5A: CALL TREAD      ;表示の間の 0 を読み飛ばす。FFH の次から中身
        INC A
        JR NZ,CLOA5A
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
        JP CLOA1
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
