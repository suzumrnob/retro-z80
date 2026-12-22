; ============================================================
; その 2: 倍精度の四則 (FAC と ARG、結果は FAC)
; 仮数 7 バイトの下に 1 バイトの余りを置いて計算する。FACG=DFACLO-1 ARGG=ARGLO-1
; ============================================================
FACG    EQU DFACLO-1
ARGG    EQU ARGLO-1
; HL の指す数を ARG に入れて演算
DADDM:  CALL MOVAM
        JR DADD
DMULM:  CALL MOVAM
        JP DMULT
MOVAM:  LD DE,ARGLO
        LD BC,8
        LDIR
        RET
DSUB:   LD HL,ARG-1
        LD A,(HL)
        XOR 80H
        LD (HL),A
DADD:   LD A,(ARG)
        OR A
        RET Z
        LD A,(FAC)
        OR A
        JP Z,DARGF
        LD HL,ARG
        SUB (HL)
        JR NC,DADD1
        NEG
        PUSH AF
        CALL DSWAP
        POP AF
DADD1:  CP 58
        RET NC
        PUSH AF
        XOR A
        LD (FACG),A
        LD (ARGG),A
        LD HL,FAC-1
        LD A,(HL)
        LD (MSGN),A
        SET 7,(HL)
        LD HL,ARG-1
        XOR (HL)
        LD (MSUB),A
        SET 7,(HL)
        POP AF
        LD HL,ARG-1
        CALL DSHR       ;桁をそろえる
        LD A,(MSUB)
        RLA
        LD DE,ARGG
        LD HL,FACG
        LD B,8
        JR C,DADD3
        OR A
DADD2:  LD A,(DE)
        ADC A,(HL)
        LD (HL),A
        INC HL
        INC DE
        DJNZ DADD2
        JR NC,DROUND
        LD HL,FAC       ;けた上がり
        INC (HL)
        JP Z,FOVER
        SCF
        DEC HL
        CALL DRR8
        JR DROUND
DADD3:  OR A
DADD4:  LD A,(DE)
        LD C,A
        LD A,(HL)
        SBC A,C
        LD (HL),A
        INC HL
        INC DE
        DJNZ DADD4
        JR NC,DNORM
        LD A,(MSGN)     ;符号を反す
        XOR 80H
        LD (MSGN),A
        LD HL,FACG
        LD B,8
        OR A
DADD5:  LD A,0
        SBC A,(HL)
        LD (HL),A
        INC HL
        DJNZ DADD5
; 正規化
DNORM:  LD C,8
DNORM1: LD A,(FAC-1)
        OR A
        JP M,DROUND
        JR NZ,DNORM3
        LD HL,FAC-2     ;1 バイトまとめて
        LD DE,FAC-1
        PUSH BC
        LD BC,7
        LDDR
        POP BC
        XOR A
        LD (FACG),A
        LD A,(FAC)
        SUB 8
        JR C,DZ
        JR Z,DZ
        LD (FAC),A
        DEC C
        JR NZ,DNORM1
DZ:     JP _DZERO
DNORM3: CALL DRL8
        LD HL,FAC
        DEC (HL)
        JR Z,DZ
        LD A,(FAC-1)
        OR A
        JP P,DNORM3
DROUND: LD A,(FACG)
        ADD A,80H
        JR NC,DPACK
        LD HL,DFACLO
        LD B,7
DROU1:  INC (HL)
        JR NZ,DPACK
        INC HL
        DJNZ DROU1
        LD (HL),80H     ;全部 0 になった: HL=FAC
        LD A,80H
        LD (FAC-1),A
        LD A,(MEXSV)
DPACK:  LD HL,FAC-1
        LD A,(MSGN)
        AND 80H
        LD C,A
        LD A,(HL)
        AND 7FH
        OR C
        LD (HL),A
        RET
DARGF:  LD HL,ARGLO
        LD DE,DFACLO
        LD BC,8
        LDIR
        RET
DSWAP:  LD HL,ARGLO
        LD DE,DFACLO
        LD B,8
DSWAP1: LD A,(DE)
        LD C,(HL)
        LD (HL),A
        LD A,C
        LD (DE),A
        INC HL
        INC DE
        DJNZ DSWAP1
        RET
; HL=最上位バイト。A ビット右へ (8 バイト)
DSHR:   CP 8
        JR C,DSHR3
        PUSH AF
        PUSH HL
        LD B,7
        LD C,(HL)
        LD (HL),0
DSHR1:  DEC HL
        LD A,(HL)
        LD (HL),C
        LD C,A
        DJNZ DSHR1
        POP HL
        POP AF
        SUB 8
        JR DSHR
DSHR3:  OR A
        RET Z
        LD C,A
DSHR4:  PUSH HL
        OR A
        CALL DRR8
        POP HL
        DEC C
        JR NZ,DSHR4
        RET
DRR8:   LD B,8          ;キャリーを上から入れて 1 ビット右へ
DRR:    RR (HL)
        DEC HL
        DJNZ DRR
        RET
DRL8:   LD HL,FACG
        LD B,8
        OR A
DRL:    RL (HL)
        INC HL
        DJNZ DRL
        RET
; ---- 乗算 ----
DMULT:  LD A,(FAC)
        OR A
        RET Z
        LD A,(ARG)
        OR A
        JP Z,_DZERO
        LD B,A
        LD HL,FAC-1
        LD A,(ARG-1)
        XOR (HL)
        LD (MSGN),A
        LD A,(FAC)
        CALL MEXPA
        LD (FAC),A
        LD HL,ARG-1
        SET 7,(HL)
        LD HL,FAC-1
        SET 7,(HL)
        LD HL,DFACLO    ;掛ける数を写し、積を 0 に
        LD DE,MDTMP
        LD BC,7
        LDIR
        XOR A
        LD HL,FACG
        LD B,8
DMUL0:  LD (HL),A
        INC HL
        DJNZ DMUL0
        LD DE,MDTMP
        LD C,7
DMUL1:  LD A,(DE)
        INC DE
        PUSH DE
        OR A
        JR Z,DMUL5
        LD D,8
DMUL2:  RRA
        LD E,A
        JR NC,DMUL3
        PUSH DE
        LD DE,ARGLO
        LD HL,DFACLO
        LD B,7
        OR A
DMULA:  LD A,(DE)
        ADC A,(HL)
        LD (HL),A
        INC HL
        INC DE
        DJNZ DMULA
        POP DE
DMUL3:  LD HL,FAC-1
        CALL DRR8       ;キャリーごと右へ
        LD A,E
        DEC D
        JR NZ,DMUL2
DMUL4:  POP DE
        DEC C
        JR NZ,DMUL1
        JP DNORM
DMUL5:  LD HL,DFACLO    ;8 ビットぶん 0
        LD DE,FACG
        PUSH BC
        LD BC,7
        LDIR
        POP BC
        XOR A
        LD (DE),A
        JR DMUL4
; ---- 除算 FAC=FAC/ARG ----
DDIV:   LD A,(ARG)
        OR A
        JR NZ,DDIV0
        LD A,(FAC-1)
        LD C,A
        JP DIV0
DDIV0:  LD A,(FAC)
        OR A
        RET Z
        LD B,A
        LD HL,FAC-1
        LD A,(ARG-1)
        XOR (HL)
        LD (MSGN),A
        LD A,(ARG)
        CALL MEXPD
        LD (FAC),A
        LD HL,ARG-1
        SET 7,(HL)
        LD HL,FAC-1
        SET 7,(HL)
        LD HL,DFACLO    ;余り=FAC
        LD DE,MDTMP
        LD BC,7
        LDIR
        LD C,64
        XOR A
DDIV1:  OR A            ;A≠0 なら上にあふれている
        JR NZ,DDIV3
        LD HL,MDTMP+6   ;余り>=割る数か
        LD DE,ARGLO+6
        LD B,7
DDIV2:  LD A,(DE)
        CP (HL)
        JR C,DDIV3
        JR NZ,DDIV5
        DEC HL
        DEC DE
        DJNZ DDIV2
DDIV3:  LD HL,MDTMP
        LD DE,ARGLO
        LD B,7
        OR A
DDIV4:  LD A,(DE)
        EX AF,AF'
        LD A,(DE)
        EX AF,AF'
        CALL DSBCB
        INC HL
        INC DE
        DJNZ DDIV4
        SCF
        JR DDIV6
DDIV5:  OR A
DDIV6:  LD HL,FACG
        LD B,8
        CALL DRL
        DEC C
        JR Z,DDIV7
        LD HL,MDTMP
        LD B,7
        OR A
        CALL DRL
        SBC A,A
        JR DDIV1
DDIV7:  JP DNORM
; (HL)=(HL)-(DE)-キャリー
DSBCB:  PUSH BC
        LD A,(DE)
        LD B,A
        LD A,(HL)
        SBC A,B
        LD (HL),A
        POP BC
        RET
; ---- 比較: FAC<ARG なら 1、同じ 0、大きい -1 ----
DCOMP:  LD A,(ARG)
        OR A
        JR NZ,DCMP1
        CALL SIGNF
DCMPN:  CPL             ;-1→0 0→-1 1→-2 なので 1 足して符号を反す
        INC A
        JP SIGNA
DCMP1:  LD A,(FAC)
        OR A
        LD A,(ARG-1)
        JP Z,ICOMPS
        LD HL,FAC-1
        LD C,A
        XOR (HL)
        LD A,C
        JP M,ICOMPS
        LD HL,ARG
        LD DE,FAC
        LD B,8
DCMP2:  LD A,(DE)
        CP (HL)
        JR NZ,DCMP3
        DEC HL
        DEC DE
        DJNZ DCMP2
        XOR A
        RET
DCMP3:  CCF             ;キャリー=FAC の絶対値が大きい
        RRA
        XOR C
        RLA
        JP SIGNS
; A の符号に合わせてフラグを作る (負ならキャリー)
SIGNA:  OR A
        RET Z
        JP ICOMPS
