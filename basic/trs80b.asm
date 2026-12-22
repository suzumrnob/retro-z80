; ---- TRS-80 の BASIC の文 ----
PRTAT:  CALL CHRGTR     ;PRINT @n,
        CALL GETBYW
        LD A,D
        AND 0FCH
        JP NZ,FCERR
        LD A,D
        OR 3CH
        LD D,A
        LD (CURPTR),DE
        LD A,E
        AND 3FH
        LD (TTYPOS),A
        CALL SYNCHR
        DB ','
        JP PRINT1
GETBYW: CALL FRMQNT     ;0 以上の整数 → DE
        BIT 7,D
        RET Z
        JP FCERR
; (x,y) → HL は文の続き、DE=画面の番地、A=ビット
GRXY:   CALL SYNCHR
        DB '('
        CALL GETBYT
        CP 128
        JP NC,FCERR
        PUSH AF
        CALL SYNCHR
        DB ','
        CALL GETBYT
        CP 48
        JP NC,FCERR
        CALL SYNCHR
        DB ')'
        POP BC          ;B=x E=y
        PUSH HL
        LD D,0
        LD A,E
GRXY1:  SUB 3
        JR C,GRXY2
        INC D
        JR GRXY1
GRXY2:  ADD A,3         ;D=行 A=0～2
        ADD A,A
        LD C,A
        LD A,B
        AND 1
        ADD A,C
        LD C,A          ;ビットの番号
        LD L,D
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,B
        RRA
        AND 3FH
        OR L
        LD L,A
        LD A,H
        OR 3CH
        LD H,A
        EX DE,HL
        LD A,1
        INC C
GRXY3:  DEC C
        JR Z,GRXY4
        ADD A,A
        JR GRXY3
GRXY4:  POP HL
        RET
SETP:   CALL GRXY
        LD B,A
        LD A,(DE)
        CP 128
        JR NC,SETP1
        LD A,128
SETP1:  OR B
        LD (DE),A
        RET
RESETP: CALL GRXY
        CPL
        LD B,A
        LD A,(DE)
        CP 128
        JR NC,RESET1
        LD A,128
RESET1: AND B
        LD (DE),A
        RET
PSET    EQU SETP
PRESET  EQU RESETP
POINT:  CALL CHRGTR
        CALL GRXY
        PUSH HL
        LD B,A
        LD A,(DE)
        CP 128
        JR C,POINT0
        AND B
        LD A,0FFH
        JR NZ,POINT1
POINT0: XOR A
POINT1: CALL CONIA
        POP HL
        RET
LOCATE: CALL GETBYT     ;LOCATE 行,桁 (1 から)
        DEC A
        CP 16
        JP NC,FCERR
        PUSH AF
        CALL SYNCHR
        DB ','
        CALL GETBYT
        DEC A
        CP 64
        JP NC,FCERR
        LD (TTYPOS),A
        LD C,A
        POP AF
        PUSH HL
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,L
        OR C
        LD L,A
        LD A,H
        OR 3CH
        LD H,A
        LD (CURPTR),HL
        POP HL
        RET
; SOUND 周波数,長さ(1/50 秒) カセット端子の音
BEEPS:  LD DE,1000
        LD BC,8
        JR SOUND1
SOUNDS: CALL GETBYW
        LD A,D
        OR E
        JP Z,FCERR
        PUSH DE
        CALL SYNCHR
        DB ','
        CALL GETBYW
        LD B,D
        LD C,E
        POP DE
SOUND1: PUSH HL
        LD A,B
        OR C
        JR Z,SOUNDX
        PUSH BC
        PUSH DE
        LD HL,3         ;半周期の数 = 周波数*長さ/25、待ち = 34118/周波数
        LD HL,34118
        CALL UDIV
        LD (GTMP),HL
        POP DE
        POP BC
        CALL SMUL       ;BC*DE/25 → BC
SOUND2: LD A,(PFF)
        OR 1
        OUT (CASPRT),A
        CALL SWAIT
        LD A,(PFF)
        OR 2
        OUT (CASPRT),A
        CALL SWAIT
        DEC BC
        LD A,B
        OR C
        JR NZ,SOUND2
        LD A,(PFF)
        OUT (CASPRT),A
SOUNDX: POP HL
        RET
SWAIT:  LD HL,(GTMP)
SWAIT1: DEC HL
        LD A,H
        OR L
        JR NZ,SWAIT1
        RET
SMUL:   LD A,B          ;周期の数 = 周波数*長さ/50 (あふれたら 65535)
        OR A
        JR NZ,SMULO
        LD B,C
        LD HL,0
        XOR A
SMUL1:  ADD HL,DE
        ADC A,0
        DJNZ SMUL1
        LD BC,0
SMUL2:  LD DE,50
        OR A
        SBC HL,DE
        SBC A,0
        JR C,SMUL3
        INC BC
        JR SMUL2
SMUL3:  LD A,B
        OR C
        RET NZ
        INC BC
        RET
SMULO:  LD BC,0FFFFH
        RET
COLOR:
SCREEN:
SCRENF:
GLINE:  JP SNERR
; ---- カセット (Level II と同じ 500 ボーの信号。中身は GW-BASIC の形) ----
TONCAS: LD A,(PFF)
        OR 4
        LD (PFF),A
        OUT (CASPRT),A
        RET
TOFCAS: LD A,(PFF)
        AND 0F8H
        LD (PFF),A
        OUT (CASPRT),A
        RET
TPULSE: LD A,(PFF)      ;1 つの山
        OR 1
        OUT (CASPRT),A
        LD B,13
        DJNZ $
        LD A,(PFF)
        OR 2
        OUT (CASPRT),A
        LD B,13
        DJNZ $
        LD A,(PFF)
        OUT (CASPRT),A
        LD B,115
        DJNZ $
        RET
TWRITE: PUSH AF         ;A を書く (上のビットから)
        PUSH BC
        LD C,8
        LD D,A
TWR1:   CALL TPULSE
        RLC D
        JR NC,TWR2
        CALL TPULSE
        JR TWR3
TWR2:   LD B,141
        DJNZ $
TWR3:   DEC C
        JR NZ,TWR1
        POP BC
        POP AF
        RET
TRBIT:  IN A,(BRKP)
        OR A
        JP NZ,TBREAK
        IN A,(CASPRT)
        RLA
        JR NC,TRBIT     ;時計の山
        LD B,110
        DJNZ $
        LD A,(PFF)
        OUT (CASPRT),A  ;受けた印を消す
        LD B,152
        DJNZ $
        IN A,(CASPRT)
        LD B,A
        LD A,(PFF)
        OUT (CASPRT),A
        LD A,B
        RLA
        RL D
        RET
TREAD:  PUSH BC
        LD C,8
TRD1:   CALL TRBIT
        DEC C
        JR NZ,TRD1
        LD A,D
        POP BC
        RET
TBREAK: CALL TOFCAS
        LD SP,(SAVSTK)
        LD HL,(SAVTXT)
        LD DE,NEWSTT
        PUSH DE
        JP STPCC
; CSAVE "A"
CSAVE:  CALL TNAME
        PUSH HL
        LD HL,(TXTTAB)
        LD A,(HL)
        INC HL
        OR (HL)
        JP Z,FCERR
        CALL SCCPTR
        CALL TONCAS
        LD E,0
        LD B,0
CSAV1:  PUSH BC
        XOR A
        CALL TWRITE
        POP BC
        DJNZ CSAV1
        LD A,0A5H
        CALL TWRITE
        LD A,0D3H
        CALL TWRITE
        CALL TWRITE
        CALL TWRITE
        LD A,(GTMPA)
        CALL TWRITE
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
CSAV2:  LD A,(HL)
        CALL TWRITE
        LD A,(TSUM)
        ADD A,(HL)
        LD (TSUM),A
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,CSAV2
        LD A,(TSUM)
        CALL TWRITE
        CALL TWRITE
        CALL TOFCAS
        POP HL
        RET
TNAME:  LD A,'A'
        LD (GTMPA),A
        LD A,(HL)
        OR A
        RET Z
        CP ':'
        RET Z
        CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD
        LD A,D
        OR A
        JP Z,FCERR
        LD A,(BC)
        LD (GTMPA),A
        POP HL
        RET
; CLOAD または CLOAD "A"
CLOAD:  LD A,(HL)
        OR A
        LD A,0
        LD (GTMPA),A
        CALL NZ,TNAME
        LD A,(GTMPA)
        LD (TWANT),A
        CALL SCRTCH
        CALL TONCAS
        LD D,0
CLOA1:  CALL TRBIT      ;A5 をさがす
        LD A,D
        CP 0A5H
        JR NZ,CLOA1
        CALL TREAD
        CP 0D3H
        JR NZ,CLOA1
        CALL TREAD
        CALL TREAD
        CALL TREAD
        LD (3C3EH),A    ;見つけた名前を右上に
        LD E,A
        LD A,(TWANT)
        OR A
        JR Z,CLOA2
        CP E
        JR NZ,CLOA1
CLOA2:  CALL TREAD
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
CLOA3:  CALL TREAD
        LD (HL),A
        LD E,A
        LD A,(TSUM)
        ADD A,E
        LD (TSUM),A
        INC HL
        DEC BC
        LD A,C
        OR A
        JR NZ,CLOA4
        LD A,(3C3FH)    ;読んでいる印
        XOR 10
        OR 32
        LD (3C3FH),A
CLOA4:  LD A,B
        OR C
        JR NZ,CLOA3
        PUSH HL
        CALL TREAD
        LD E,A
        CALL TOFCAS
        POP HL
        LD A,(TSUM)
        CP E
        JR NZ,CLOAE
        LD (VARTAB),HL
        CALL LINKER
        CALL RUNC
        JP READY
CLOAE:  CALL TOFCAS
        CALL SCRTCH
        LD E,ERRDIO
        JP ERROR
TBRTN:  RET
