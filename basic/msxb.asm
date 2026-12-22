; ---- MSX の BASIC の文 ----
; SCREEN 番号[,スプライトの大きさ]
SCREEN: CP ','
        JR Z,SCRN2
        CALL GETBYT
        CP 3
        JP NC,FCERR
        PUSH HL
        CALL CHGMOD
        LD A,(SCW)
        LD (LINLEN),A
        CALL SETCLM
        XOR A
        LD (TTYPOS),A
        POP HL
        LD A,(HL)
        CP ','
        RET NZ
SCRN2:  CALL CHRGTR
        CALL GETBYT
        CP 4
        JP NC,FCERR
        LD B,A          ;0 8x8  1 8x8 2 倍  2 16x16  3 16x16 2 倍
        LD A,(RG1SAV)
        AND 0FCH
        OR B
        LD B,A
        LD C,1
        PUSH HL
        CALL WRTVDP
        LD A,(SCRMOD)
        OR A
        CALL NZ,CLRSPR
        POP HL
        RET
; COLOR 文字,背景,まわり
COLOR:  LD DE,FORCLR
        LD B,3
COLOR1: LD A,(HL)
        OR A
        JR Z,COLOR4
        CP ':'
        JR Z,COLOR4
        CP ','
        JR Z,COLOR2
        PUSH BC
        PUSH DE
        CALL GETBYT
        POP DE
        POP BC
        CP 16
        JP NC,FCERR
        LD (DE),A
        LD A,(HL)
        CP ','
        JR NZ,COLOR4
COLOR2: INC DE
        DEC B
        JP Z,SNERR
        CALL CHRGTR
        JR COLOR1
COLOR4: PUSH HL
        CALL CHGCLR
        POP HL
        RET
BEEPS:  RET NZ
        PUSH HL
        CALL GICINI
        POP HL
        JP SBELL
PRTAT:  JP SNERR
VADR:   CALL FRMQNT     ;VRAM の番地 → DE
        LD A,D
        CP 40H
        RET C
        JP FCERR
VPOKE:  CALL VADR
        PUSH DE
        CALL SYNCHR
        DB ','
        CALL GETBYT
        POP DE
        EX DE,HL
        CALL WRTVRM
        EX DE,HL
        RET
VPEEK:  CALL FRQINT
        LD A,H
        CP 40H
        JP NC,FCERR
        CALL RDVRM
        JP SNGFLT
STICK:  CALL CONINT
        CP 3
        JP NC,FCERR
        CALL GTSTCK
        JP SNGFLT
STRIG:  CALL CONINT
        CP 5
        JP NC,FCERR
        CALL GTTRIG
        JP CONIA
; SOUND 番号,値 (PSG に書く)
SOUNDS: CALL GETBYT
        CP 14
        JP NC,FCERR
        PUSH AF
        CALL SYNCHR
        DB ','
        CALL GETBYT
        LD E,A
        POP AF
        CP 7            ;7 番の上の 2 ビットは変えない
        JR NZ,SOUND1
        LD A,E
        AND 3FH
        OR 80H
        LD E,A
        LD A,7
SOUND1: JP WRTPSG
; SPRITE$(n)="形"
SPRSET: CALL SYNCHR
        DB '('
        CALL GETBYT
        PUSH AF
        CALL SYNCHR
        DB ')'
        CALL SYNCHR
        DB EQULTK
        CALL FRMEVL
        POP AF
        PUSH HL
        LD L,A
        LD H,0
        LD E,8
        LD A,(RG1SAV)
        AND 2
        JR Z,SPRSE1
        LD A,L
        CP 64
        JP NC,FCERR
        LD E,32
        ADD HL,HL
        ADD HL,HL
SPRSE1: ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,H
        ADD A,38H
        LD H,A
        PUSH HL
        PUSH DE
        CALL FRESTR
        CALL GETBCD     ;D=長さ BC=番地
        LD A,D
        POP DE
        LD D,A          ;D=文字の数 E=書く数
        POP HL
        CALL SETWR
SPRSE2: LD A,D
        OR A
        JR Z,SPRSE3
        DEC D
        LD A,(BC)
        INC BC
SPRSE3: OUT (VDPD),A
        DEC E
        JR NZ,SPRSE2
        POP HL
        RET
; PUT SPRITE 面[,(x,y)][,色][,形の番号]
PUTSPR: LD DE,TSPRT
PUTSP1: LD A,(DE)
        OR A
        JR Z,PUTSP2
        CP (HL)
        JP NZ,SNERR
        INC DE
        INC HL
        JR PUTSP1
PUTSP2: DEC HL
        CALL CHRGTR
        CALL GETBYT
        CP 32
        JP NC,FCERR
        PUSH HL
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        LD DE,1B00H
        ADD HL,DE
        LD (SPADR),HL
        LD DE,SPBUF     ;いまの値を読む
        LD BC,4
        CALL LDIRMV
        POP HL
        CALL SPCOM
        JR C,PUTSPX
        CP '('
        JR NZ,PUTSP4
        LD DE,(GX2)
        PUSH DE
        LD DE,(GY2)
        PUSH DE
        CALL GXY
        LD DE,(GY2)
        DEC E
        LD A,E
        LD (SPBUF),A
        LD DE,(GX2)
        LD A,(SPBUF+3)
        AND 0FH
        BIT 7,D         ;x が負なら 32 足して「左へずらす」印
        JR Z,PUTSP3
        LD A,E
        ADD A,32
        LD E,A
        LD A,(SPBUF+3)
        AND 0FH
        OR 80H
PUTSP3: LD (SPBUF+3),A
        LD A,E
        LD (SPBUF+1),A
        POP DE
        LD (GY2),DE
        POP DE
        LD (GX2),DE
        CALL SPCOM
        JR C,PUTSPX
PUTSP4: CP ','
        JR Z,PUTSP5
        CALL GETBYT
        AND 0FH
        LD E,A
        LD A,(SPBUF+3)
        AND 80H
        OR E
        LD (SPBUF+3),A
PUTSP5: CALL SPCOM
        JR C,PUTSPX
        CALL GETBYT
        LD E,A
        LD A,(RG1SAV)
        AND 2
        LD A,E
        JR Z,PUTSP6
        ADD A,A
        ADD A,A
PUTSP6: LD (SPBUF+2),A
PUTSPX: PUSH HL
        LD HL,SPBUF
        LD DE,(SPADR)
        LD BC,4
        CALL LDIRVM
        POP HL
        RET
SPCOM:  LD A,(HL)       ;コンマがあれば次の字。なければキャリー
        CP ','
        SCF
        RET NZ
        CALL CHRGTR
        OR A
        RET
TSPRT:  DB "SPRITE",0
; CIRCLE(x,y),半径[,色]
CIRCLE: CALL GXY
        CALL SYNCHR
        DB ','
        CALL GETBYT
        PUSH AF
        CALL GCOLOR
        POP AF
        PUSH HL
        LD L,A          ;(CIRX,CIRY)=(r,0) CIRD=1-r
        LD H,0
        LD (CIRX),HL
        LD DE,1
        EX DE,HL
        OR A
        SBC HL,DE
        LD (CIRD),HL
        LD HL,0
        LD (CIRY),HL
CIRC1:  LD HL,(CIRX)
        LD DE,(CIRY)
        CALL CIR4
        LD HL,(CIRY)
        LD DE,(CIRX)
        CALL CIR4
        LD HL,(CIRY)
        INC HL
        LD (CIRY),HL
        ADD HL,HL
        INC HL
        LD DE,(CIRD)
        BIT 7,D
        JR NZ,CIRC2
        PUSH HL         ;d≧0: x を 1 つ内へ、d += 2(y-x)+1
        LD HL,(CIRX)
        DEC HL
        LD (CIRX),HL
        ADD HL,HL
        EX DE,HL
        OR A
        SBC HL,DE
        EX DE,HL
        POP HL
CIRC2:  ADD HL,DE
        LD (CIRD),HL
        LD HL,(CIRX)
        LD DE,(CIRY)
        OR A
        SBC HL,DE
        JP P,CIRC1
        POP HL
        JP GSTART
; 中心から (±HL,±DE) の 4 点
CIR4:   PUSH DE
        CALL CIR2
        POP DE
        CALL NEGDE
CIR2:   PUSH HL
        PUSH DE
        CALL CIR1
        POP DE
        POP HL
        PUSH HL
        PUSH DE
        EX DE,HL
        CALL NEGDE
        EX DE,HL
        CALL CIR1
        POP DE
        POP HL
        RET
CIR1:   LD BC,(GX2)
        ADD HL,BC
        LD (GX1),HL
        LD HL,(GY2)
        ADD HL,DE
        LD (GY1),HL
        JP GDOT
NEGDE:  XOR A
        SUB E
        LD E,A
        SBC A,A
        SUB D
        LD D,A
        RET
; ---- PLAY "MML","MML","MML" ---- 終わるまで待つ
CHPTR   EQU 0
CHLEN   EQU 2
CHCNT   EQU 3           ;残り (1/4 刻み)
CHOCT   EQU 5
CHL     EQU 6
CHT     EQU 7
CHV     EQU 8
CHON    EQU 9
CHENV   EQU 10
CHNO    EQU 11
CHSIZ   EQU 12
PLAYS:  XOR A           ;3 つの音の設定を始めの値に
        LD IX,PLCH
PLAY1:  LD (IX+CHNO),A
        LD (IX+CHON),0
        LD (IX+CHLEN),0
        LD (IX+CHCNT),0
        LD (IX+CHCNT+1),0
        LD (IX+CHOCT),4
        LD (IX+CHL),4
        LD (IX+CHT),120
        LD (IX+CHV),8
        LD (IX+CHENV),0
        LD DE,CHSIZ
        ADD IX,DE
        INC A
        CP 3
        JR NZ,PLAY1
        LD IX,PLCH
        LD DE,PLBUF
PLAY2:  PUSH DE
        PUSH IX
        CALL FRMEVL
        PUSH HL
        CALL FRESTR
        CALL GETBCD
        POP HL
        POP IX
        LD A,D
        POP DE
        LD (IX+CHPTR),E
        LD (IX+CHPTR+1),D
        LD (IX+CHLEN),A
        OR A
        JR Z,PLAY4
        LD (IX+CHON),1
        PUSH DE
        PUSH HL
        LD H,B
        LD L,C
        LD C,A
        LD B,0
        LDIR
        POP HL
        POP DE
PLAY4:  LD A,(HL)
        CP ','
        JR NZ,PLAY5
        CALL CHRGTR
        INC D
        LD BC,CHSIZ
        ADD IX,BC
        LD A,D
        CP PLBUF/256+3
        JR NZ,PLAY2
        JP SNERR
PLAY5:  PUSH HL
        CALL GICINI
PLTICK: LD HL,(JIFFY)
        LD (PLTIM),HL
        LD IX,PLCH
        LD C,0          ;まだ鳴っている数
        LD B,3
PLAY6:  PUSH BC
        CALL PLCHAN
        POP BC
        LD A,(IX+CHON)
        ADD A,C
        LD C,A
        LD DE,CHSIZ
        ADD IX,DE
        DJNZ PLAY6
        LD A,C
        OR A
        JR Z,PLAYX
PLWAIT: IN A,(BRKP)
        OR A
        JR NZ,PLAYB
        LD HL,(JIFFY)
        LD DE,(PLTIM)
        OR A
        SBC HL,DE
        JR Z,PLWAIT
        JR PLTICK
PLAYX:  CALL GICINI
        POP HL
        RET
PLAYB:  CALL GICINI
        JP TBRK1
PLERR:  CALL GICINI
        JP FCERR
; 1 つの音を 1/60 秒進める
PLCHAN: LD A,(IX+CHON)
        OR A
        RET Z
PLCH1:  LD L,(IX+CHCNT)
        LD H,(IX+CHCNT+1)
        BIT 7,H
        JR NZ,PLCH2
        LD A,H
        OR A
        JR NZ,PLCH3
        LD A,L
        CP 2
        JR NC,PLCH3
PLCH2:  CALL PLNEXT     ;次の音まで読む。終わりならキャリー
        JR NC,PLCH1
        LD (IX+CHON),0
        JP PLMUTE
PLCH3:  LD DE,-4
        ADD HL,DE
        LD (IX+CHCNT),L
        LD (IX+CHCNT+1),H
        LD A,H          ;終わりの少し前で切る
        OR A
        RET NZ
        LD A,L
        CP 4
        RET NC
        LD A,(IX+CHENV)
        OR A
        RET NZ
PLMUTE: LD E,0
PLVOL:  LD A,(IX+CHNO)
        ADD A,8
        JP WRTPSG
PLNEXT: CALL PLGET
        RET C
        CP ' '
        JR Z,PLNEXT
        LD HL,PLNEXT
        PUSH HL
        CP 'O'
        JR Z,PLO
        CP 'L'
        JR Z,PLL
        CP 'T'
        JR Z,PLT
        CP 'V'
        JR Z,PLV
        CP '>'
        JR Z,PLUP
        CP '<'
        JR Z,PLDN
        CP 'S'
        JP Z,PLS
        CP 'M'
        JP Z,PLM
        POP HL
        CP 'R'
        JP Z,PLR
        SUB 'A'
        CP 7
        JP NC,PLERR
        LD E,A
        LD D,0
        LD HL,NOTE
        ADD HL,DE
        LD C,(HL)       ;C=半音
        CALL PLGET
        JR C,PLNOTE
        CP '#'
        JR Z,PLSH
        CP '+'
        JR Z,PLSH
        CP '-'
        JR Z,PLFL
        CALL PLUNG
        JR PLNOTE
PLO:    CALL PLNUM
        LD A,L
        DEC A
        CP 8
        JP NC,PLERR
        INC A
PLO1:   LD (IX+CHOCT),A
        RET
PLL:    CALL PLNUM
        LD A,L
        DEC A
        CP 64
        JP NC,PLERR
        INC A
        LD (IX+CHL),A
        RET
PLT:    CALL PLNUM
        LD A,L
        CP 32
        JP C,PLERR
        LD (IX+CHT),A
        RET
PLV:    CALL PLNUM
        LD A,L
        CP 16
        JP NC,PLERR
        LD (IX+CHV),A
        LD (IX+CHENV),0
        RET
PLUP:   LD A,(IX+CHOCT)
        INC A
        CP 9
        JP NC,PLERR
        JR PLO1
PLDN:   LD A,(IX+CHOCT)
        DEC A
        JP Z,PLERR
        JR PLO1
PLS:    CALL PLNUM      ;音の大きさの変わり方
        LD A,L
        OR 80H
        LD (IX+CHENV),A
        RET
PLM:    CALL PLNUM      ;その速さ
        LD E,L
        LD A,11
        CALL WRTPSG
        LD E,H
        INC A
        JP WRTPSG
PLSH:   INC C
        JR PLNOTE
PLFL:   DEC C
PLNOTE: LD A,C          ;B# や C- はオクターブをまたぐ
        LD B,(IX+CHOCT)
        CP 12
        JR C,PLNOT2
        SUB 12
        INC B
        CP 12
        JR C,PLNOT2
        ADD A,24
        DEC B
        DEC B
PLNOT2: ADD A,A
        LD E,A
        LD D,0
        LD HL,RATE
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC B
PLNOT3: DEC B
        JR Z,PLNOT4
        LD A,B
        DEC A
        JR Z,PLNOT4
        SRL D
        RR E
        JR PLNOT3
PLNOT4: LD A,(IX+CHNO)
        ADD A,A
        CALL WRTPSG
        LD E,D
        INC A
        CALL WRTPSG
        LD E,(IX+CHV)
        LD A,(IX+CHENV)
        OR A
        JR Z,PLNOT5
        AND 0FH
        LD E,A
        LD A,13
        CALL WRTPSG
        LD E,10H
PLNOT5: CALL PLVOL
        JR PLDUR
PLR:    CALL PLMUTE
; 長さ: 数字があれば その分の 1。「.」で 1.5 倍
PLDUR:  LD E,(IX+CHL)
        CALL PLNUM0
        JR C,PLDUR1
        LD E,L
        LD A,E
        OR A
        JP Z,PLERR
PLDUR1: PUSH DE
        LD HL,57600     ;1/240 秒単位の全音符 = 57600/テンポ
        LD E,(IX+CHT)
        LD D,0
        CALL PUDIV
        POP DE
        LD D,0
        CALL PUDIV
        LD D,H
        LD E,L
PLDUR2: PUSH HL
        CALL PLGET
        POP HL
        JR C,PLDUR3
        CP '.'
        JR NZ,PLDURU
        SRL D
        RR E
        ADD HL,DE
        JR PLDUR2
PLDURU: CALL PLUNG
PLDUR3: LD E,(IX+CHCNT)
        LD D,(IX+CHCNT+1)
        ADD HL,DE
        LD (IX+CHCNT),L
        LD (IX+CHCNT+1),H
        OR A
        RET
PLGET:  LD A,(IX+CHLEN) ;次の字 (大文字に)。なければキャリー
        OR A
        SCF
        RET Z
        DEC (IX+CHLEN)
        PUSH HL
        LD L,(IX+CHPTR)
        LD H,(IX+CHPTR+1)
        LD A,(HL)
        INC HL
        LD (IX+CHPTR),L
        LD (IX+CHPTR+1),H
        POP HL
        CP 'a'
        CCF
        RET NC
        AND 5FH
        RET
PLUNG:  INC (IX+CHLEN)  ;1 字戻す
        PUSH HL
        LD L,(IX+CHPTR)
        LD H,(IX+CHPTR+1)
        DEC HL
        LD (IX+CHPTR),L
        LD (IX+CHPTR+1),H
        POP HL
        RET
PLNUM:  CALL PLNUM0     ;数 → HL。なければエラー
        RET NC
        JP PLERR
PLNUM0: PUSH DE
        LD HL,0
        LD B,0
PLNU1:  CALL PLGET
        JR C,PLNU3
        SUB '0'
        CP 10
        JR NC,PLNU2
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        ADD HL,HL
        LD E,A
        LD D,0
        ADD HL,DE
        INC B
        JR PLNU1
PLNU2:  CALL PLUNG
PLNU3:  POP DE
        LD A,B
        OR A
        RET NZ
        SCF
        RET
PUDIV:   PUSH BC         ;HL/DE → HL (符号なし)
        LD B,H
        LD C,L
        LD HL,0
        LD A,16
PUDIV1:  SLA C
        RL B
        ADC HL,HL
        SBC HL,DE
        JR NC,PUDIV2
        ADD HL,DE
        JR PUDIV3
PUDIV2:  INC C
PUDIV3:  DEC A
        JR NZ,PUDIV1
        LD H,B
        LD L,C
        POP BC
        RET
NOTE:   DB 9,11,0,2,4,5,7
RATE:   DW 3421,3229,3047,2876,2715,2562,2419,2283,2155,2034,1920,1812
; ---- カセット ---- 実機と同じ 1200 ボー: 0 は 1200Hz を 1 つ、1 は 2400Hz を 2 つ。始まり 0、下のビットから 8 つ、終わり 1 1
TWOPEN: CALL TMOTON
        DI
        LD BC,4800      ;2400Hz を続けて出す
TWOP1:  PUSH BC
        CALL TWONE
        CALL TBRK
        POP BC
        DEC BC
        LD A,B
        OR C
        JR NZ,TWOP1
        RET
TROPEN: CALL TMOTON
        DI
        RET
TMOTON: LD A,8          ;C の bit4=0 でモーターが回る
        OUT (0ABH),A
        RET
TOFCAS: LD A,9
        OUT (0ABH),A
        EI
        RET
TWHALF: DJNZ $          ;B だけ待って、出力を反転 (C の bit5)
        IN A,(PPIC)
        XOR 20H
        OUT (PPIC),A
        RET
TWONE:  LD B,48         ;1: 短い半分を 4 つ
        CALL TWHALF
        LD B,50
        CALL TWHALF
        LD B,50
        CALL TWHALF
        LD B,50
        JR TWHALF
TWZERO: LD B,105        ;0: 長い半分を 2 つ
        CALL TWHALF
        LD B,107
        JR TWHALF
TWRITE: PUSH BC
        PUSH DE
        LD E,A
        LD A,(TSUM)
        ADD A,E
        LD (TSUM),A
        CALL TWZERO
        LD D,8
TWRI1:  RRC E
        JR C,TWRI2
        CALL TWZERO
        JR TWRI3
TWRI2:  CALL TWONE
TWRI3:  DEC D
        JR NZ,TWRI1
        CALL TWONE
        CALL TWONE
        LD A,E
        POP DE
        POP BC
        PUSH AF
        CALL TBRK
        POP AF
        RET
; 次の反転までの長さを計る。長い (1200Hz) ならキャリー
TRHALF: LD B,0
        LD A,14
        OUT (PSGA),A
TRHA1:  INC B
        JR Z,TRHA2
        IN A,(PSGR)
        XOR C
        JP P,TRHA1
        LD A,C
        XOR 80H
        LD C,A
        LD A,29         ;1 回 38 サイクル
        CP B
        RET
TRHA2:  CALL TBRK       ;信号がないとき
        JR TRHALF
TREAD:  DI              ;(名前の表示で割り込みが戻るので)
        PUSH BC
        PUSH DE
        LD A,(TPHAS)
        LD C,A
TREA1:  CALL TRHALF     ;始まりの長い半分をさがす
        JR NC,TREA1
        CALL TRHALF
        LD D,8
TREA2:  CALL TRHALF
        JR C,TREA3
        CALL TRHALF     ;短ければあと 3 つで 1
        CALL TRHALF
        CALL TRHALF
        SCF
        JR TREA4
TREA3:  CALL TRHALF
        OR A
TREA4:  RR E
        DEC D
        JR NZ,TREA2
        LD A,C
        LD (TPHAS),A
        LD A,(TSUM)
        ADD A,E
        LD (TSUM),A
        LD A,E
        POP DE
        POP BC
        PUSH AF
        CALL TBRK
        POP AF
        RET
