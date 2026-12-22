; ---- MZ-80K の BASIC の文 ----
SETP    EQU PSET        ;SET(x,y) RESET(x,y)
RESETP  EQU PRESET
COLOR:
SCREEN:
PRTAT:  JP SNERR
BEEPS:  RET NZ
        JP SBELL
GETBYW: CALL FRMQNT     ;0 以上の整数 → DE
        BIT 7,D
        RET Z
        JP FCERR
; SOUND 周波数,長さ (1/50 秒)
SOUNDS: CALL GETBYW
        LD A,D
        OR A
        JR NZ,SOUND1
        LD A,E
        CP 20
        JP C,FCERR
SOUND1: PUSH DE
        CALL SYNCHR
        DB ','
        CALL GETBYW
        POP BC          ;BC=周波数 DE=長さ
        PUSH HL
        PUSH DE
        LD D,B
        LD E,C
        LD A,0FH        ;1000000/周波数。A:C を左へ送りながら引く
        LD BC,4240H
        LD HL,0
        LD (GTMP),A
        LD A,24
SOUND2: PUSH AF
        SLA C
        RL B
        LD A,(GTMP)
        RLA
        LD (GTMP),A
        ADC HL,HL
        OR A
        SBC HL,DE
        JR NC,SOUND3
        ADD HL,DE
        JR SOUND4
SOUND3: INC C
SOUND4: POP AF
        DEC A
        JR NZ,SOUND2
        LD (RATIO),BC
        CALL MSTA
        POP DE
SOUND5: LD A,D          ;1/50 秒ずつ待つ
        OR E
        JR Z,SOUND6
        IN A,(BRKP)
        OR A
        JP NZ,SOUNDB
        LD BC,20
        CALL WAITMS
        DEC DE
        JR SOUND5
SOUND6: CALL MSTP
        POP HL
        RET
SOUNDB: CALL MSTP
        JP TBRK1
; TEMPO 1～7 (大きいほど速い。4 が標準)
TEMPOS: CALL GETBYT
        DEC A
        CP 7
        JP NC,FCERR
        INC A
        LD (TEMPOV),A
        RET
; MUSIC "C3D3E3": 音名 A～G、# 半音上、+ 上の段 - 下の段、R 休み、0～9 長さ (5=4 分音符)
MUSIC:  CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD     ;D=長さ BC=番地
        LD H,B
        LD L,C
        LD B,D
        LD A,5
        LD (MULEN),A
        LD A,250        ;32 分音符のミリ秒 = 250/テンポ
        LD C,0
        LD D,A
        LD A,(TEMPOV)
        OR A
        JR NZ,MUS0
        LD A,4
MUS0:   LD E,A
        LD A,D
MUS1:   INC C
        SUB E
        JR NC,MUS1
        DEC C
        LD A,C
        LD (MUUNIT),A
MUSLP:  INC B
        DEC B
        JP Z,MUSX
        CALL MUSCH      ;段
        LD C,1
        CP '+'
        JR Z,MUS2
        CP '-'
        JR NZ,MUS3
        LD C,2
MUS2:   PUSH BC
        CALL MUSCH
        POP DE          ;D は古い B なので使わない
        LD C,E
        JR MUS4
MUS3:   LD C,0
MUS4:   LD E,0          ;半音
        CP '#'
        JR NZ,MUS5
        INC E
        CALL MUSCH
MUS5:   CP 'R'
        JR Z,MUSR
        SUB 'A'
        CP 7
        JP NC,MUSE
        PUSH HL
        LD HL,NOTE
        PUSH DE
        LD E,A
        LD D,0
        ADD HL,DE
        LD A,(HL)
        POP DE
        ADD A,E
        ADD A,A
        LD HL,RATE
        LD E,A
        LD D,0
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        LD A,C
        DEC A
        JR NZ,MUS6
        SRL D           ;上の段は半分
        RR E
MUS6:   DEC A
        JR NZ,MUS7
        SLA E           ;下の段は 2 倍
        RL D
MUS7:   LD (RATIO),DE
        POP HL
        CALL MUSLN
        CALL MSTA
        JR MUS8
MUSR:   CALL MUSLN
        CALL MSTP
MUS8:   PUSH BC         ;長さの分だけ待つ
        LD A,(MULEN)
        LD E,A
        LD D,0
        PUSH HL
        LD HL,DUR
        ADD HL,DE
        LD E,(HL)
        POP HL
MUS9:   IN A,(BRKP)
        OR A
        JP NZ,SOUNDB
        LD A,(MUUNIT)
        LD C,A
        LD B,0
        CALL WAITMS
        DEC E
        JR NZ,MUS9
        CALL MSTP
        LD BC,8
        CALL WAITMS
        POP BC
        JP MUSLP
MUSX:   POP HL
        RET
MUSE:   CALL MSTP
        JP FCERR
MUSCH:  INC B           ;次の字 (なければエラー)。大文字に
        DEC B
        JR Z,MUSE
        LD A,(HL)
        INC HL
        DEC B
        CP 'a'
        RET C
        AND 5FH
        RET
MUSLN:  INC B           ;長さの数字があれば覚える
        DEC B
        RET Z
        LD A,(HL)
        SUB '0'
        RET C
        CP 10
        RET NC
        LD (MULEN),A
        INC HL
        DEC B
        RET
NOTE:   DB 9,11,0,2,4,5,7
RATE:   DW 3822,3608,3405,3214,3034,2863,2703,2551,2408,2273,2145,2025,1911
DUR:    DB 1,2,3,4,6,8,12,16,24,32
; ---- カセット ---- 1 は長い山 (464us)、0 は短い山 (240us)。1 バイトは 1 と 8 ビット (上から)
TROPEN: CALL TMOTOR
        RET
TWOPEN: CALL TMOTOR
        LD BC,3000      ;短い山を続けて出す
TWOP1:  PUSH BC
        OR A
        CALL TWBIT
        CALL TBRK
        POP BC
        DEC BC
        LD A,B
        OR C
        JR NZ,TWOP1
        RET
TMOTOR: LD A,(PIOC)     ;bit4=1 なら回っている
        AND 10H
        RET NZ
        LD A,6          ;C の bit3 を 0→1 にすると切り替わる
        LD (PIOCT),A
        INC A
        LD (PIOCT),A
        RET
TOFCAS: LD A,(PIOC)
        AND 10H
        RET Z
        LD A,6
        LD (PIOCT),A
        INC A
        LD (PIOCT),A
        RET
TWBIT:  LD A,3          ;キャリーを 1 ビット書く。C の bit1
        LD (PIOCT),A
        LD B,33
        JR NC,TWBI1
        LD B,68
TWBI1:  DJNZ $
        LD A,2
        LD (PIOCT),A
        LD B,33
        JR NC,TWBI2
        LD B,70
TWBI2:  DJNZ $
        RET
TWRITE: PUSH BC
        PUSH DE
        LD E,A
        LD A,(TSUM)
        ADD A,E
        LD (TSUM),A
        SCF
        CALL TWBIT
        LD D,8
TWRI1:  RLC E
        CALL TWBIT
        DEC D
        JR NZ,TWRI1
        LD A,E
        POP DE
        POP BC
        PUSH AF
        CALL TBRK
        POP AF
        RET
TRBIT:  LD A,(PIOC)     ;低い → 高い を待って、少しあとにまた見る
        AND 20H
        JR Z,TRBI1
        CALL TBRK
        JR TRBIT
TRBI1:  LD A,(PIOC)
        AND 20H
        JR NZ,TRBI2
        CALL TBRK
        JR TRBI1
TRBI2:  LD B,47
        DJNZ $
        LD A,(PIOC)
        AND 20H
        RET Z
        SCF
        RET
TREAD:  PUSH BC
        PUSH DE
TREA1:  CALL TRBIT      ;始まりの 1 をさがす
        JR NC,TREA1
        LD D,8
TREA2:  CALL TRBIT
        RL E
        DEC D
        JR NZ,TREA2
        LD A,(TSUM)
        ADD A,E
        LD (TSUM),A
        LD A,E
        POP DE
        POP BC
        RET
