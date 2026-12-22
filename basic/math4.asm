; ============================================================
; その 4: 関数 (単精度)
; ============================================================
; HL=係数 (個数、高い次数から) FAC=x → FAC=多項式
POLY:   CALL PUSHFX     ;x を MPX に
        LD A,(HL)
        INC HL
        PUSH AF
        CALL MOVFM
        POP AF
POLY1:  DEC A
        RET Z
        PUSH AF
        PUSH HL
        LD HL,MPX
        CALL FMULS
        POP HL
        PUSH HL
        CALL FADDS
        POP HL
        LD DE,4
        ADD HL,DE
        POP AF
        JR POLY1
PUSHFX: PUSH HL
        LD HL,MPX
        CALL MOVMF
        POP HL
        RET
; x*P(x^2)
POLYX:  PUSH HL
        CALL MOVRF
        POP HL
        PUSH BC
        PUSH DE
        PUSH HL
        CALL FMULT      ;x^2
        POP HL
        CALL POLY
        POP DE
        POP BC
        JP FMULT
SQR:    CALL FRCSNG
        CALL SIGNF
        RET Z
        JP M,FCERR
        LD A,(FAC)      ;最初の見積もり: 指数を半分に
        LD HL,MPY
        CALL MOVMF
        OR A
        RRA
        ADC A,40H
        LD (FAC),A
        LD B,4
SQR1:   PUSH BC
        LD HL,MPX
        CALL MOVMF
        LD HL,MPY       ;y=(y+x/y)/2
        CALL FDIVS
        LD HL,MPX
        CALL FADDS
        LD HL,FAC
        DEC (HL)
        POP BC
        DJNZ SQR1
        RET
LOG:    CALL FRCSNG
        CALL SIGNF
        JP M,FCERR
        JP Z,FCERR
        LD HL,FAC
        LD A,(HL)
        LD C,80H
        DEC HL
        LD B,(HL)
        LD (HL),B
        INC HL
        LD (HL),C       ;0.5～1
        SUB C
        PUSH AF
        LD BC,8035H     ;√0.5 より小さければ 2 倍して指数を減らす
        LD DE,04F3H
        CALL FCOMP
        INC A
        JR NZ,LOG1
        LD HL,FAC
        INC (HL)
        POP AF
        DEC A
        PUSH AF
LOG1:   LD HL,FONE      ;z=(m-1)/(m+1)
        CALL FADDS
        CALL PUSHF
        LD BC,8200H     ;m-1 = (m+1)-2
        LD DE,0
        CALL FSUB       ;2-(m+1)
        CALL _NEG
        CALL MOVRF
        POP HL
        LD (FAC-1),HL
        POP HL
        LD (FACLO),HL
        CALL FDIV
        LD HL,PLOG
        CALL POLYX
        LD HL,MPX
        CALL MOVMF
        POP AF          ;指数*ln2 を足す
        LD L,A
        RLCA
        SBC A,A
        LD H,A
        LD A,L
        OR A
        RET Z
        CALL CONSIH
        LD HL,FLN2
        CALL FMULS
        LD HL,MPX
        JP FADDS
PLOG:   DB 4,{S:0.29925429882388965},{S:0.39974812769119356},{S:0.6666681559352038},{S:1.9999999986379091}
FLN2:   DB {S:Math.LN2}
FONE:   DB {S:1}
EXP:    CALL FRCSNG
EXPF:   LD HL,FLOG2E    ;2^(x*log2 e)
        CALL FMULS
        LD A,(FAC)
        CP 88H          ;128 以上
        JR C,EXP2
        LD A,(FAC-1)
        OR A
        JP M,ZERO
        XOR A
        LD (MSGN),A
        JP FOVER
EXP2:   CALL PUSHF
        CALL VALSNG
        CALL VINT
        LD HL,MPY
        CALL MOVMF
        CALL FRCINT     ;整数部
        LD A,L
        LD (MTM2),A
        CALL VALSNG
        LD HL,MPY
        CALL MOVFM
        POP BC
        POP DE
        CALL FSUB       ;小数部 0～1
        LD HL,PEXP
        CALL POLY
        LD A,(MTM2)
        LD HL,FAC
        LD C,A
        OR A
        LD A,(HL)
        JP M,EXP3
        ADD A,C
        LD (HL),A
        RET NC
        XOR A
        LD (MSGN),A
        JP FOVER
EXP3:   ADD A,C
        LD (HL),A
        JP NC,ZERO
        RET NZ
        JP ZERO
FLOG2E: DB {S:Math.LOG2E}
PEXP:   DB 8,{S:0.000021659549737218357},{S:0.00014295991592037105},{S:0.0013430389100423325},{S:0.009613487279110267},{S:0.05550531281969592},{S:0.24022635348115975},{S:0.6931471880443191},{S:1}
; ---- べき乗 X^Y ----
FPWRQ:  CALL FRCSNG
FPWRT:  POP BC
        POP DE
FPWR:   LD A,1
        LD (FLGOVC),A
        LD HL,_CLROV
        PUSH HL
        LD A,(FAC)
        OR A
        JR NZ,FPWR1
        LD HL,FONE
        JP MOVFM
FPWR1:  LD A,B
        OR A
        JR NZ,FPWR2
        LD A,(FAC-1)
        OR A
        JP M,DIV0
        JP ZERO
FPWR2:  LD (MPB),DE     ;X を MPB に
        LD (MPB+2),BC
        LD HL,MPY2      ;Y を MPY2 に
        CALL MOVMF
        CALL VINT
        LD HL,MPY2
        CALL MOVRM
        CALL FCOMP
        OR A
        JR NZ,FPWR5     ;整数でない
        LD A,(FAC)
        CP 89H
        JR NC,FPWR4     ;256 以上
        LD A,(FAC-1)
        PUSH AF
        AND 7FH
        LD (FAC-1),A
        CALL FRCINT
        CALL VALSNG
        LD A,L          ;かけ算をくり返す
        PUSH AF
        LD HL,FONE
        CALL MOVFM
        POP AF
FPWR3:  OR A
        JR Z,FPWR3B
        RRA
        PUSH AF
        LD HL,MPB
        CALL C,FMULS
        POP AF
        AND 7FH
        JR Z,FPWR3B
        PUSH AF
        LD HL,MPX
        CALL MOVMF
        LD HL,MPB
        CALL MOVFM
        CALL MOVRF
        CALL FMULT
        LD HL,MPB
        CALL MOVMF
        LD HL,MPX
        CALL MOVFM
        POP AF
        JR FPWR3
FPWR3B: POP AF
        OR A
        RET P
        LD HL,FONE
        JP FDIVS
FPWR4:  LD HL,MPB+2     ;大きい整数: 偶数とみなして絶対値で
        RES 7,(HL)
FPWR5:  LD A,(MPB+2)
        OR A
        JP M,FCERR
        LD HL,MPB
        CALL MOVFM
        CALL LOG
        LD HL,MPY2
        CALL FMULS
        JP EXPF
; ---- 三角関数 ----
COS:    CALL FRCSNG
        CALL COSF
        RET
COSF:   LD HL,FHPI
        CALL FADDS
        JR SINF
SIN:    CALL FRCSNG
SINF:   LD A,(FAC)      ;とても小さければそのまま
        CP 75H
        RET C
        LD HL,F2PI      ;1 周を 1 とする
        CALL FMULS
        LD A,(FAC)      ;1/4 周より小さければ、そのまま式へ
        CP 7FH
        JR C,SIN4
        CALL PUSHF
        CALL VINT
        POP BC
        POP DE
        CALL FSUB       ;0～1
        LD HL,FQTR
        CALL FSUBS      ;1/4-x
        CALL SIGNF
        LD A,1
        JP P,SIN1       ;第 1 象限
        LD HL,FHALF
        CALL FADDS      ;3/4-x
        CALL SIGNF
        LD A,0
        JP P,SIN2
        LD HL,FQTR      ;1-x の符号ちがい
        CALL FADDS
        CALL _NEG
        JR SIN4
SIN2:   LD HL,FQTR      ;1/2-x = (3/4-x)-1/4
        CALL MOVRM
        CALL _NEG
        CALL FADD
        CALL _NEG
        JR SIN4
SIN1:   LD HL,FQTR      ;x = 1/4-(1/4-x)
        CALL FSUBS
SIN4:   LD HL,PSIN
        JP POLYX
TAN:    CALL FRCSNG
        CALL PUSHF
        CALL COSF
        POP BC
        POP HL
        CALL PUSHF      ;(DE はこわれる)
        EX DE,HL
        CALL MOVFR
        CALL SINF
        CALL MOVRF
        POP HL
        LD (FAC-1),HL
        POP HL
        LD (FACLO),HL
        JP FDIV
FHPI:   DB {S:Math.PI/2}
F2PI:   DB {S:.5/Math.PI}
FQTR:   DB {S:.25}
FHALF:  DB {S:.5}
PSIN:   DB 5,{S:39.71135638610827},{S:-76.5750552403851},{S:81.60223428864683},{S:-41.341677533473984},{S:6.283185274064314}
ATN:    CALL FRCSNG
        CALL SIGNF
        RET Z
        PUSH AF
        LD HL,FAC-1
        RES 7,(HL)
        INC HL
        LD A,(HL)
        CP 81H
        JR C,ATN1
        LD HL,FONE      ;1 以上なら π/2-atn(1/x)
        CALL FDIVS
        LD HL,PATN
        CALL POLYX
        LD HL,FHPI
        CALL FSUBS
        JR ATN2
ATN1:   LD HL,PATN
        CALL POLYX
ATN2:   POP AF
        RET P
        JP _NEG
PATN:   DB 9,{S:0.002844428959379131},{S:-0.016046479761801173},{S:0.042654964643040146},{S:-0.07501148183291095},{S:0.10639431953386033},{S:-0.14203255213850677},{S:0.1999257017490624},{S:-0.33333071057265773},{S:0.9999999846529233}
; ---- 乱数 (GW-BASIC と同じ式) ----
RNDMON: CALL CHRGTR
RNDMN2: PUSH HL
        LD HL,FONE
        CALL MOVFM
        CALL VALSNG
        CALL RND
        POP HL
        JP VALSNG
RND:    CALL FRCSNG
        CALL SIGNF
        JR Z,RND3
        JP P,RND1
        LD HL,FACLO     ;負なら種を入れ直す
        LD DE,_RNDX
        LD BC,3
        LDIR
RND1:   LD BC,(_RNDX+1) ;*214013+2531011 の下 24 ビット
        LD A,(_RNDX)
        LD E,A          ;B:C:E = 前の数
        XOR A
        LD H,A
        LD L,A
        LD D,A          ;D:H:L = 積
        LD A,24
        PUSH IY
        LD IY,RNDA+2
RND2:   ADD HL,HL
        RL D
        PUSH AF
        LD A,24         ;A の上のビットから
        POP AF
        PUSH AF
        CALL RNDBT
        JR NC,RND2A
        LD A,L
        ADD A,E
        LD L,A
        LD A,H
        ADC A,C
        LD H,A
        LD A,D
        ADC A,B
        LD D,A
RND2A:  POP AF
        DEC A
        JR NZ,RND2
        POP IY
        LD BC,9EC3H
        ADD HL,BC
        LD A,D
        ADC A,26H
        LD (_RNDX),HL
        LD (_RNDX+2),A
RND3:   LD HL,(_RNDX)
        LD A,(_RNDX+2)
        LD C,80H
        LD B,0
        PUSH AF
        XOR A
        LD (MSGN),A
        POP AF
        JP NORMX
; A=残り (24～1) のとき、214013 の bit(A-1) をキャリーに
RNDBT:  DEC A
        PUSH HL
        PUSH BC
        LD C,A
        SRL C
        SRL C
        SRL C
        LD B,0
        LD HL,RNDA
        ADD HL,BC
        AND 7
        LD B,A
        INC B
        LD A,(HL)
RNDBT1: RRA
        DJNZ RNDBT1
        POP BC
        POP HL
        RET
RNDA:   DB 0FDH,43H,03H
