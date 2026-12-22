; ============================================================
; その 3: 数字の読み取り (FIN) と書き出し (FOUT、PRINT USING)、変数さがし
; ============================================================
FIN:    XOR A
        JR FIN0
FINDBL: LD A,1
FIN0:   LD (MFDBL),A
        LD A,1
        LD (FLGOVC),A
        LD DE,FINOVC
        PUSH DE
        CALL _DZERO
        LD A,(MFDBL)
        OR A
        LD A,2
        JR Z,FIN1
        LD A,8
FIN1:   LD (VALTYP),A
        LD A,(HL)
        CP '&'
        JP Z,_OHCNS
        PUSH HL
        LD HL,0
        LD (MPT),HL     ;MPT=小数点を見た MDEC=小数の桁数
        LD (MEX),HL
        POP HL
        LD A,(HL)
        CP '-'
        PUSH AF
        JR Z,FIN2
        CP '+'
        JR Z,FIN2
        DEC HL
FIN2:   CALL CHRGTR
        JR NC,FIN3
        SUB '0'
        CALL FDIG
        JR FIN2
FIN3:   CP '.'
        JR Z,FINPT
        CP 'E'
        JR Z,FINE
        CP 'e'
        JR Z,FINE
        CP 'D'
        JR Z,FIND
        CP 'd'
        JR Z,FIND
        CALL FSCALE
        LD A,(HL)
        CP '%'
        JR Z,FINPC
        CP '#'
        JR Z,FINDB
        CP '!'
        JR NZ,FINZ
        CALL FRCSNS
        INC HL
        JR FINZ
FINPC:  INC HL
        JR FINZ
FINDB:  PUSH HL
        CALL FRCDBL
        POP HL
        INC HL
FINZ:   POP AF
        JR NZ,FINZ2
        PUSH HL
        CALL VNEG
        CALL _GETYP
        CALL C,FCHK16
        POP HL
FINZ2:  LD A,(HL)
        RET
FINPT:  LD A,(MPT)      ;2 つ目の小数点なら終わり
        OR A
        JR NZ,FINPT2
        INC A
        LD (MPT),A
        CALL _GETYP
        JP P,FIN2
        PUSH HL
        CALL _CSI
        POP HL
        JR FIN2
FINPT2: CALL FSCALE
        JR FINZ
FINE:   PUSH HL         ;ELSE や EQV の E ではないか
        INC HL
        LD A,(HL)
        POP HL
        AND 5FH
        CP 'L'
        JR Z,FINPT2
        CP 'Q'
        JR Z,FINPT2
        CALL FEXPN
        CALL FSCALE
        CALL FRCSNS
        JR FINZ
FIND:   CALL FEXPN
        PUSH HL
        CALL FRCDBL
        POP HL
        CALL FSCALE
        JR FINZ
FRCSNS: PUSH HL
        CALL FRCSNG
        POP HL
        RET
; -32768 だけは整数に戻す
FCHK16: LD HL,(FAC-1)
        LD DE,9080H
        OR A
        SBC HL,DE
        RET NZ
        LD HL,(FACLO)
        LD A,H
        OR L
        RET NZ
        LD HL,8000H
        JP MAKINT
; 指数部を読む
FEXPN:  LD D,0
        CALL CHRGTR
        CALL MINPLS
        LD E,0
FEXP1:  CALL CHRGTR
        JR NC,FEXP2
        SUB '0'
        LD B,A
        LD A,E
        CP 20
        JR NC,FEXP1A
        ADD A,A
        LD E,A
        ADD A,A
        ADD A,A
        ADD A,E
        ADD A,B
        LD E,A
        JR FEXP1
FEXP1A: LD E,120
        JR FEXP1
FEXP2:  INC D
        LD A,E
        JR NZ,FEXP3
        NEG
FEXP3:  LD (MEX),A
        RET
; 桁を 1 つ足す (A=0～9)。入りきらなくなったら型を上げる
FDIG:   PUSH HL
        LD (MDIGT),A
        LD A,(MPT)
        OR A
        JR Z,FDIG1
        LD HL,MDEC
        INC (HL)
FDIG1:  CALL _GETYP
        JP P,FDIG4
        LD HL,(FACLO)
        LD DE,3276
        OR A
        SBC HL,DE
        ADD HL,DE
        JR C,FDIG2
        JR NZ,FDIG3
        LD A,(MDIGT)
        CP 8
        JR NC,FDIG3
FDIG2:  LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE
        ADD HL,HL
        LD A,(MDIGT)
        LD E,A
        LD D,0
        ADD HL,DE
        LD (FACLO),HL
        POP HL
        RET
FDIG3:  CALL _CSI
        CALL _GETYP
FDIG4:  JR NC,FDIG6
        LD BC,9474H     ;100 万以上なら倍精度に
        LD DE,2400H
        CALL FCOMP
        INC A
        JR NZ,FDIG5
        CALL FMUL10
        LD A,(MDIGT)
        CALL FLTA
        CALL FADD
        POP HL
        RET
FDIG5:  CALL _CSD
FDIG6:  LD A,(FAC)
        CP 0B5H         ;17 桁目からは桁の位置だけ
        JR C,FDIG7
        LD HL,MDEC
        DEC (HL)
        POP HL
        RET
FDIG7:  CALL DMUL10
        LD A,(MDIGT)
        OR A
        JR Z,FDIG8
        CALL FLTA
        LD HL,ARG
        LD (HL),B
        DEC HL
        LD (HL),C
        DEC HL
        LD (HL),D
        DEC HL
        LD (HL),E
        LD HL,0
        LD (ARGLO),HL
        LD (ARGLO+2),HL
        CALL DADD
FDIG8:  POP HL
        RET
; A (0～9) → BCDE
FLTA:   LD B,A
        LD C,A
        OR A
        LD DE,0
        RET Z
        LD B,88H
FLTA1:  RLA
        JR C,FLTA2
        DEC B
        JR FLTA1
FLTA2:  RRA
        AND 7FH
        LD C,A
        RET
FMUL10: CALL MOVRF      ;10 倍 = (x*4+x)*2
        LD A,B
        OR A
        RET Z
        ADD A,2
        JP C,FOVERP
        LD B,A
        CALL FADD
        LD HL,FAC
        INC (HL)
        JP Z,FOVERP
        RET
DMUL10: LD A,(FAC)
        OR A
        RET Z
        CALL VMOVAF
        LD HL,ARG
        INC (HL)
        INC (HL)
        CALL DADD
        LD HL,FAC
        INC (HL)
        RET NZ
FOVERP: LD A,(FAC-1)
        LD (MSGN),A
        JP FOVER
; 指数と小数の桁数を合わせて 10 のべきを掛ける
FSCALE: LD A,(MDEC)
        LD B,A
        LD A,(MEX)
        SUB B
        RET Z
        PUSH HL
        PUSH AF
        CALL _GETYP
        CALL M,_CSI
        POP AF
        CALL FSCL
        POP HL
        RET
; FAC に 10^A を掛ける (A は符号つき)
FSCL:   OR A
        RET Z
        PUSH AF
        CALL _GETYP
        JP NC,FSCLD
        POP AF
        JP M,FSCL2
FSCL1:  CP 11
        JR C,FSCL1A
        SUB 10
        PUSH AF
        LD A,10
        CALL P10S
        CALL FMULT
        POP AF
        JR FSCL1
FSCL1A: CALL P10S
        JP FMULT
FSCL2:  NEG
FSCL3:  CP 11
        JR C,FSCL3A
        SUB 10
        PUSH AF
        LD A,10
        CALL FSCL3A
        POP AF
        JR FSCL3
FSCL3A: CALL P10S
        PUSH BC
        PUSH DE
        CALL MOVRF
        LD H,B
        LD L,C
        POP BC
        LD (FACLO),BC
        POP BC
        LD (FAC-1),BC
        LD B,H
        LD C,L
        JP FDIV
P10S:   LD L,A          ;10^A (0～10) → BCDE
        LD H,0
        ADD HL,HL
        ADD HL,HL
        LD DE,TP10S
        ADD HL,DE
        JP MOVRM
TP10S:  DB {S:1},{S:10},{S:100},{S:1e3},{S:1e4},{S:1e5},{S:1e6},{S:1e7},{S:1e8},{S:1e9},{S:1e10}
FSCLD:  POP AF
        JP M,FSCLD3
FSCLD1: CP 16
        JR C,FSCLD2
        SUB 16
        PUSH AF
        LD HL,TP10D+32
        CALL DMULM
        POP AF
        JR FSCLD1
FSCLD2: CALL P10D
        RET Z
        JP DMULT
FSCLD3: NEG
FSCLD4: CP 16
        JR C,FSCLD5
        SUB 16
        PUSH AF
        LD HL,TP10D+32
        CALL MOVAM
        CALL DDIV
        POP AF
        JR FSCLD4
FSCLD5: CALL P10D
        RET Z
        JP DDIV
; 10^A (0～15) → ARG。A=0 ならゼロフラグ
P10D:   OR A
        RET Z
        LD HL,DFACLO    ;FAC をよける
        LD DE,MSAVD
        LD BC,8
        LDIR
        LD HL,TP10D
        LD D,0
P10D1:  RRA
        JR NC,P10D3
        PUSH AF
        PUSH HL
        LD A,D
        OR A
        LD D,1
        PUSH DE
        JR NZ,P10D2
        LD DE,DFACLO
        LD BC,8
        LDIR
        JR P10D2A
P10D2:  CALL DMULM
P10D2A: POP DE
        POP HL
        POP AF
P10D3:  LD BC,8
        ADD HL,BC
        OR A
        JR NZ,P10D1
        CALL VMOVAFD
        LD HL,MSAVD
        LD DE,DFACLO
        LD BC,8
        LDIR
        OR 1
        RET
VMOVAFD: LD HL,DFACLO
        LD DE,ARGLO
        LD BC,8
        LDIR
        RET
TP10D:  DB {D:10}
        DB {D:100}
        DB {D:1e4}
        DB {D:1e8}
        DB {D:1e16}
; ============================================================
; 書き出し
; ============================================================
FOUT:   LD A,20H
        LD (FBUFFR+1),A
        CALL VSIGN
        JP P,FOUT1
        LD A,'-'
        LD (FBUFFR+1),A
        CALL VNEG
FOUT1:  CALL _GETYP
        JP M,FOUTI
        CALL DIGITS
        LD A,(MND)      ;後ろの 0 を取る
        LD C,A
        LD B,0
        LD HL,MDIG-1
        ADD HL,BC
FOUT2:  LD A,(HL)
        CP '0'
        JR NZ,FOUT3
        DEC HL
        DEC C
        JR NZ,FOUT2
        LD HL,FBUFFR+2  ;ゼロ
        LD (HL),'0'
        INC HL
        LD (HL),0
        LD HL,FBUFFR+1
        RET
FOUT3:  LD A,(MND)      ;C=残った桁数 B=小数点の位置
        LD D,A
        LD A,(MXP)
        LD B,A
        LD HL,FBUFFR+2
        OR A
        JP M,FOUT5
        JR Z,FOUT5
        CP D
        JR Z,FOUT4
        JR NC,FOUTE
FOUT4:  LD DE,MDIG      ;整数部のある固定小数点
FOUT4A: LD A,C
        OR A
        LD A,'0'
        JR Z,FOUT4B
        LD A,(DE)
        INC DE
        DEC C
FOUT4B: LD (HL),A
        INC HL
        DJNZ FOUT4A
        LD A,C
        OR A
        JR Z,FOUTX
        LD (HL),'.'
        INC HL
        JR FOUTC
FOUT5:  LD A,C          ;1 より小さい。桁数に収まるなら固定小数点
        SUB B
        CP D
        JR Z,FOUT6
        JR NC,FOUTE
FOUT6:  LD (HL),'.'
        INC HL
        LD A,B
        OR A
        JR Z,FOUT8
FOUT7:  LD (HL),'0'
        INC HL
        INC B
        JR NZ,FOUT7
FOUT8:  LD DE,MDIG
FOUTC1: LD A,(DE)
        LD (HL),A
        INC HL
        INC DE
        DEC C
        JR NZ,FOUTC1
FOUTX:  LD (HL),0
        LD HL,FBUFFR+1
        RET
FOUTC:  JR FOUTC1
FOUTE:  LD DE,MDIG      ;指数つき
        LD A,(DE)
        LD (HL),A
        INC HL
        INC DE
        DEC C
        JR Z,FOUTE2
        LD (HL),'.'
        INC HL
FOUTE1: LD A,(DE)
        LD (HL),A
        INC HL
        INC DE
        DEC C
        JR NZ,FOUTE1
FOUTE2: LD A,(MXP)
        DEC A
        CALL PUTEX
        JR FOUTX
; 指数を書く (A=指数)
PUTEX:  LD B,A
        LD A,(MND)
        CP 16
        LD (HL),'D'
        JR Z,PUTEX1
        LD (HL),'E'
PUTEX1: INC HL
        LD A,B
        OR A
        LD (HL),'+'
        JP P,PUTEX2
        LD (HL),'-'
        NEG
PUTEX2: INC HL
        LD (HL),'0'-1
PUTEX3: INC (HL)
        SUB 10
        JR NC,PUTEX3
        INC HL
        ADD A,'0'+10
        LD (HL),A
        INC HL
        RET
; 整数
FOUTI:  LD HL,(FACLO)
FOUTU:  LD DE,FBUFFR+2
        LD IX,TP10I
        LD C,0          ;先頭の 0 を飛ばす印
FOUTI1: LD A,'0'-1
        PUSH BC
        LD C,(IX)
        LD B,(IX+1)
        OR A
FOUTI2: INC A
        OR A
        SBC HL,BC
        JR NC,FOUTI2
        ADD HL,BC
        LD B,C          ;最後の位か
        POP BC
        CP '0'
        JR NZ,FOUTI3
        LD A,C
        OR A
        LD A,'0'
        JR NZ,FOUTI3
        LD A,(IX)
        DEC A
        LD A,'0'
        JR NZ,FOUTI4
FOUTI3: LD C,1
        LD (DE),A
        INC DE
FOUTI4: LD A,(IX)
        INC IX
        INC IX
        DEC A
        JR NZ,FOUTI1
        LD (DE),A
        LD HL,FBUFFR+1
        RET
TP10I:  DW 10000,1000,100,10,1
INPRT:  PUSH HL
        LD HL,INTXT
        CALL STROUT
        POP HL
LINPRT: LD A,20H
        LD (FBUFFR+1),A
        CALL FOUTU
        JP STROUI
STROUL: CALL OUTDO
STROUT: LD A,(HL)
        INC HL
        OR A
        JR NZ,STROUL
        RET
; 8 進と 16 進
FOUTH:  CALL FRQINT
        LD DE,FBUFFR+1
        LD BC,0400H
FOUTH1: XOR A
        ADD HL,HL
        RLA
        ADD HL,HL
        RLA
        ADD HL,HL
        RLA
        ADD HL,HL
        RLA
        CALL PUTHX
        DJNZ FOUTH1
FOUTHZ: XOR A
        LD (DE),A
        LD HL,FBUFFR+1
        RET
FOUTO:  CALL FRQINT
        LD DE,FBUFFR+1
        LD BC,0600H
        XOR A
        JR FOUTO2
FOUTO1: XOR A
        ADD HL,HL
        RLA
        ADD HL,HL
        RLA
FOUTO2: ADD HL,HL
        RLA
        CALL PUTHX
        DJNZ FOUTO1
        JR FOUTHZ
PUTHX:  OR A
        JR NZ,PUTHX1
        LD A,B
        DEC A
        JR Z,PUTHX0
        LD A,C
        OR A
        RET Z
PUTHX0: XOR A
PUTHX1: LD C,1
        ADD A,90H
        DAA
        ADC A,40H
        DAA
        LD (DE),A
        INC DE
        RET
; ------------------------------------------------------------
; FAC (正) → MDIG に数字 MND 個 (7 か 16)、値=0.数字×10^MXP。FAC はこわれる
DIGITS: LD A,7
        CALL _GETYP
        LD B,7
        JR C,DIGI1
        LD B,16
DIGI1:  LD A,B
        LD (MND),A
        CALL _GETYP     ;正確に丸めるため、いつも倍精度で
        CALL C,_CSD
        LD A,(FAC)
        OR A
        JR NZ,DIGI2
        LD (MXP),A      ;ゼロ
        LD HL,MDIG
        LD (HL),'0'
        LD DE,MDIG+1
        LD BC,15
        LDIR
        RET
DIGI2:  LD HL,DFACLO
        LD DE,MSAV2
        LD BC,8
        LDIR
        SUB 129         ;log10 の見積もり
        LD L,A
        SBC A,A
        LD H,A
        LD D,H
        LD E,L
        ADD HL,HL       ;*77
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE       ;9
        ADD HL,HL
        ADD HL,DE       ;19
        ADD HL,HL
        ADD HL,HL
        ADD HL,DE       ;77
        SRA D
        RR E
        SRA D
        RR E
        SRA D
        RR E
        SRA D
        RR E
        ADD HL,DE
        LD A,H
        INC A
        LD (MXP),A
DIGI3:  LD A,(MND)      ;10^(桁数-MXP) を掛けて整数にする
        LD HL,MXP
        SUB (HL)
        CALL FSCL
        LD HL,FAC-1     ;四捨五入して右づめの整数に
        SET 7,(HL)
        LD A,(FAC)
        LD B,A
        LD A,0B8H
        SUB B
        LD HL,FAC-1
        PUSH AF
        XOR A
        LD (FACG),A
        POP AF
        CALL DSHR
        LD A,(FACG)
        RLA
        JR NC,DIGI6
        LD HL,DFACLO
DIGI5:  INC (HL)
        INC HL
        JR Z,DIGI5
DIGI6:  LD A,(MND)      ;10^MND 以上なら見積もりが 1 小さい
        CP 16
        LD DE,TI16
        JR Z,DIGI7
        LD DE,TI7
DIGI7:  LD HL,TP10-7    ;使う表の 1 つ上
        CP 16
        JR Z,DIGI8
        LD HL,TP10+56
DIGI8:  PUSH HL
        CALL ICMP7
        POP HL
        JR C,DIGI9
        LD HL,MSAV2     ;やり直し
        LD DE,DFACLO
        LD BC,8
        LDIR
        LD HL,MXP
        INC (HL)
        JR DIGI3
DIGI9:  LD DE,7
        ADD HL,DE
        LD DE,MDIG
        LD A,(MND)
        LD B,A
DIGIA:  PUSH BC
        LD A,'0'-1
DIGIB:  INC A
        PUSH AF
        PUSH DE
        PUSH HL
        LD DE,DFACLO    ;FAC -= 表
        EX DE,HL
        LD B,7
        OR A
DIGIC:  LD A,(DE)
        LD C,A
        LD A,(HL)
        SBC A,C
        LD (HL),A
        INC HL
        INC DE
        DJNZ DIGIC
        POP HL
        POP DE
        JR C,DIGID
        POP AF
        JR DIGIB
DIGID:  PUSH DE         ;引きすぎを戻す
        LD DE,DFACLO
        LD B,7
        OR A
DIGIE:  LD A,(DE)
        ADC A,(HL)
        LD (DE),A
        INC HL
        INC DE
        DJNZ DIGIE
        POP DE
        POP AF
        LD (DE),A
        INC DE
        POP BC
        DJNZ DIGIA
        RET
; FAC の 7 バイト整数と (DE) の比較。小さければキャリー
ICMP7:  LD HL,6
        ADD HL,DE
        LD DE,DFACLO+6
        LD B,7
ICMP71: LD A,(DE)
        CP (HL)
        RET NZ
        DEC DE
        DEC HL
        DJNZ ICMP71
        RET
TI16:   DB {I:10000000000000000}
TP10:   DB {I:1000000000000000}
        DB {I:100000000000000}
        DB {I:10000000000000}
        DB {I:1000000000000}
        DB {I:100000000000}
        DB {I:10000000000}
        DB {I:1000000000}
        DB {I:100000000}
TI7:    DB {I:10000000}
        DB {I:1000000}
        DB {I:100000}
        DB {I:10000}
        DB {I:1000}
        DB {I:100}
        DB {I:10}
        DB {I:1}
; ------------------------------------------------------------
; PRINT USING。A=書式 (bit7 6=コンマ 5=* 4=$ 3=+ 2=符号を後ろ 0=指数) B=左の桁 C=右の桁 (小数点こみ)
PUFOUT: LD (MFMT),A
        LD (MFCX),BC
        CALL _GETYP
        CALL M,_CSI
        LD A,(FAC)
        LD B,0
        OR A
        JR Z,PUF1
        LD A,(FAC-1)
        AND 80H
        LD B,A
        CALL NZ,VNEG
PUF1:   LD A,B
        LD (MNEG),A
        CALL DIGITS
        LD A,(MFMT)
        RRA
        JP C,PUFE
        CALL PUFN       ;小数の桁数
        LD B,A
        LD A,(MXP)
        ADD A,B         ;残す桁数
        CALL DROUN
        LD HL,MSTR      ;数字の並びを作る
        LD A,(MXP)
        OR A
        JR Z,PUF3
        JP M,PUF3
        LD B,A          ;整数部
        LD DE,MDIG
        LD C,0
PUF2:   LD A,(MFMT)
        AND 40H
        CALL NZ,PUFCM
        CALL PUFDG
        LD (HL),A
        INC HL
        DJNZ PUF2
        JR PUF4
PUF3:   LD (HL),'0'
        INC HL
        LD DE,MDIG
        LD C,0
PUF4:   LD A,(MFCX)
        OR A
        JR Z,PUF7
        LD (HL),'.'
        INC HL
        DEC A
        JR Z,PUF7
        LD B,A
        LD A,(MXP)
        OR A
        JP P,PUF6
        NEG
PUF5:   LD (HL),'0'
        INC HL
        DEC B
        JR Z,PUF7
        DEC A
        JR NZ,PUF5
PUF6:   CALL PUFDG
        LD (HL),A
        INC HL
        DJNZ PUF6
PUF7:   LD (HL),0
; MSTR に符号などを付けて幅をそろえる
PUFX:   LD DE,-MSTR
        ADD HL,DE       ;L=長さ
        LD A,L
        LD (MTM),A
        LD A,(MFMT)     ;前に付ける文字の数
        LD B,0
        BIT 4,A
        JR Z,PUFX1
        INC B
PUFX1:  CALL PUFSG
        JR Z,PUFX2
        BIT 2,A
        JR NZ,PUFX2
        INC B
PUFX2:  LD A,(MTM)      ;いる幅
        ADD A,B
        LD B,A
        LD A,(MFCX+1)   ;ある幅
        LD HL,MFCX
        ADD A,(HL)
        SUB B
        LD DE,MSTR
        JR NC,PUFX3
        LD L,A          ;入らない: 先頭の 0 を省けるか
        INC L
        JR NZ,PUFX2A
        LD A,(DE)
        CP '0'
        JR NZ,PUFX2A
        INC DE
        LD A,(DE)
        CP '.'
        JR NZ,PUFX2B
        XOR A
        JR PUFX3
PUFX2B: DEC DE
PUFX2A: LD HL,FBUFFR+1
        LD (HL),'%'
        INC HL
        JR PUFX5
PUFX3:  LD HL,FBUFFR+1
        LD B,A
        OR A
        JR Z,PUFX5
        LD A,(MFMT)
        AND 20H
        LD A,20H
        JR Z,PUFX4
        LD A,'*'
PUFX4:  LD (HL),A
        INC HL
        DJNZ PUFX4
PUFX5:  CALL PUFSG
        JR Z,PUFX6
        BIT 2,A
        JR NZ,PUFX6
        LD (HL),C
        INC HL
PUFX6:  LD A,(MFMT)
        BIT 4,A
        JR Z,PUFX7
        LD (HL),CURNCY
        INC HL
PUFX7:  LD A,(DE)
        LD (HL),A
        INC DE
        INC HL
        OR A
        JR NZ,PUFX7
        DEC HL
        LD A,(MFMT)
        BIT 2,A
        JR Z,PUFX9
        CALL PUFSG
        JR NZ,PUFX8
        LD C,20H
PUFX8:  LD (HL),C
        INC HL
PUFX9:  LD (HL),0
        LD HL,FBUFFR+1
        RET
; 符号の文字 → C。なしならゼロ。A=書式
PUFSG:  LD A,(MNEG)
        OR A
        LD A,(MFMT)
        JR Z,PUFSG1
        LD C,'-'
        OR A
        RET
PUFSG1: BIT 3,A
        LD C,'+'
        RET
; 小数の桁数 → A
PUFN:   LD A,(MFCX)
        OR A
        RET Z
        DEC A
        RET
; 次の数字 → A (なくなったら 0)。DE=場所 C=出した数
PUFDG:  LD A,(MND)
        CP C
        LD A,'0'
        RET Z
        LD A,(DE)
        INC DE
        INC C
        RET
; 3 桁ごとのコンマ (B=残りの桁)
PUFCM:  LD A,C
        OR A
        RET Z
        LD A,B
PUFCM1: SUB 3
        JR Z,PUFCM2
        JR NC,PUFCM1
        RET
PUFCM2: LD (HL),','
        INC HL
        RET
; MDIG を上から A 桁に四捨五入 (A は負もある)
DROUN:  LD HL,MND
        CP 80H
        JR NC,DROUZ
        CP (HL)
        RET NC
        LD E,A
        LD D,0
        LD HL,MDIG
        ADD HL,DE
        LD B,(HL)
        PUSH HL
        LD A,(MND)      ;それより下は 0
        SUB E
        LD C,A
DROU2:  LD (HL),'0'
        INC HL
        DEC C
        JR NZ,DROU2
        POP HL
        LD A,B
        CP '5'
        RET C
        INC E
DROU3:  DEC E
        JR Z,DROU4
        DEC HL
        INC (HL)
        LD A,(HL)
        CP '9'+1
        RET C
        LD (HL),'0'
        JR DROU3
DROU4:  LD A,'1'        ;けた上がり
        LD (MDIG),A
        LD HL,MXP
        INC (HL)
        RET
DROUZ:  LD A,(MND)      ;全部消える
        LD B,A
        LD HL,MDIG
DROUZ1: LD (HL),'0'
        INC HL
        DJNZ DROUZ1
        RET
; 指数つきの書式
PUFE:   LD A,(MFMT)
        BIT 2,A
        LD A,(MFCX+1)
        LD B,A
        JR NZ,PUFE1
        OR A
        JR Z,PUFE1
        DEC B           ;符号の場所
PUFE1:  LD A,B
        LD (MTM),A
        CALL PUFN
        LD HL,MTM
        ADD A,(HL)
        CALL DROUN
        LD HL,MSTR
        LD DE,MDIG
        LD C,0
        LD A,(MTM)
        OR A
        JR Z,PUFE3
        LD B,A
PUFE2:  CALL PUFDG
        LD (HL),A
        INC HL
        DJNZ PUFE2
PUFE3:  LD A,(MFCX)
        OR A
        JR Z,PUFE5
        LD (HL),'.'
        INC HL
        DEC A
        JR Z,PUFE5
        LD B,A
PUFE4:  CALL PUFDG
        LD (HL),A
        INC HL
        DJNZ PUFE4
PUFE5:  LD A,(MDIG)
        CP '0'
        LD A,0
        JR Z,PUFE6
        LD A,(MTM)
        LD B,A
        LD A,(MXP)
        SUB B
PUFE6:  CALL PUTEX
        LD (HL),0
        LD A,(MFCX)     ;幅に指数の 4 文字を足す
        ADD A,4
        LD (MFCX),A
        JP PUFX
; ============================================================
; 変数さがし。HL=先頭 BC=名前 (C=1 文字目 B=2 文字目)
; 並び: 型・1 文字目・2 文字目・残りの長さ・残り・値
LOPFND: LD DE,(ARYTA2)
        OR A
        SBC HL,DE
        ADD HL,DE
        JP Z,NOTFNS
        LD A,(HL)       ;型
        LD E,A
        INC HL
        LD A,(VALTYP)
        CP E
        JR NZ,LOPF3
        LD A,(HL)
        CP C
        JR NZ,LOPF3
        INC HL
        LD A,(HL)
        CP B
        JR NZ,LOPF4
        INC HL
        CALL LCMPN
        JR NZ,LOPF5
        EX DE,HL        ;見つけた
        POP HL
        RET
LOPF3:  INC HL
LOPF4:  INC HL
        LD D,0
        LD A,E
        LD E,(HL)
        INC HL
        ADD HL,DE
        LD E,A
        ADD HL,DE
        JR LOPFND
LOPF5:  LD D,0          ;HL は値の先頭
        ADD HL,DE
        JR LOPFND
; 名前の残りを比べる。HL は残りの次へ進む。DE は E=型のまま
LCMPN:  PUSH DE
        PUSH BC
        LD A,(HL)
        INC HL
        LD E,A
        LD D,0
        PUSH HL
        ADD HL,DE
        EX (SP),HL
        LD A,(NAMCNT)
        CP E
        JR NZ,LCMP2
        OR A
        JR Z,LCMP2
        LD B,A
        LD DE,NAMBUF
LCMP1:  LD A,(DE)
        CP (HL)
        JR NZ,LCMP2
        INC HL
        INC DE
        DJNZ LCMP1
LCMP2:  POP HL
        POP BC
        POP DE
        RET
; 配列
LOPFD1: LD DE,(STREND)
        OR A
        SBC HL,DE
        ADD HL,DE
        JP Z,NOTFDD
        LD A,(VALTYP)
        CP (HL)
        INC HL
        JR NZ,LOPD3
        LD A,(HL)
        CP C
        JR NZ,LOPD3
        INC HL
        LD A,(HL)
        CP B
        JR NZ,LOPD4
        INC HL
        CALL LCMPN
        JR NZ,LOPD5
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        JP ARYEXT
LOPD3:  INC HL
LOPD4:  INC HL
        LD E,(HL)
        LD D,0
        INC HL
        ADD HL,DE
LOPD5:  LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        ADD HL,DE
        JR LOPFD1
