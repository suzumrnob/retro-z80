; ============================================================
; 点と線（オリジナル）。CP/M と PC-8001 で共用
; 機種側が用意するもの: DOTW DOTH 点の数  DOTPUT D=x E=y A=色 (GCERA なら消す)  GCMAX 色の数  GFAST 1 なら GHLIN もある  DOTGET D=x E=y → A=色 (なければ 0)
;                       CURCOL いまの文字の色
; ============================================================
GXY:    CALL SYNCHR     ;(x,y) → GX2 GY2
        DB '('
        CALL FRMQNT
        LD (GX2),DE
        CALL SYNCHR
        DB ','
        CALL FRMQNT
        LD (GY2),DE
        CALL SYNCHR
        DB ')'
        RET
GCOLOR: LD A,(CURCOL)   ;色を省いたとき
        LD (GCOL),A
        LD A,(HL)
        CP ','
        RET NZ
        CALL CHRGTR
        CP ','
        RET Z
        CALL GETBYT
        CP GCMAX
        JP NC,FCERR
        LD (GCOL),A
        LD A,(HL)
        RET
PSET:   CALL GXY
        CALL GCOLOR
        JR PSET1
PRESET: CALL GXY
        LD A,GCERA
        LD (GCOL),A
PSET1:  CALL GSTART
        PUSH HL
        CALL GDOT
        POP HL
        RET
GSTART: PUSH HL         ;GX1,GY1 = GX2,GY2
        LD HL,(GX2)
        LD (GX1),HL
        LD HL,(GY2)
        LD (GY1),HL
        POP HL
        RET
; GX1,GY1 に点を打つ。画面の外なら何もしない
GDOT:   LD HL,(GX1)
        LD DE,(GY1)
        LD A,H
        OR D
        RET NZ
        LD A,L
        IF DOTW LT 256
        CP DOTW
        RET NC
        ENDIF
        LD A,E
        CP DOTH
        RET NC
        LD D,L
        LD A,(GCOL)
        JP DOTPUT
POINT:  CALL CHRGTR
        LD DE,(GX2)     ;LINE の途中の値を壊さない
        PUSH DE
        LD DE,(GY2)
        PUSH DE
        CALL GXY
        LD DE,(GY2)
        LD BC,(GX2)
        EX (SP),HL
        LD (GY2),HL
        POP HL
        EX (SP),HL
        LD (GX2),HL
        POP HL
        PUSH HL
        LD A,D
        OR B
        LD A,0FFH
        JR NZ,POINT1
        LD A,C
        IF DOTW LT 256
        CP DOTW
        LD A,0FFH
        JR NC,POINT1
        ENDIF
        LD A,E
        CP DOTH
        LD A,0FFH
        JR NC,POINT1
        LD D,C
        CALL DOTGET
POINT1: CALL CONIA
        POP HL
        RET
; LINE [(x,y)]-(x,y)[,色][,B か BF]
GLINE:  LD A,(HL)
        CP '('
        JR NZ,GLIN1
        CALL GXY
        CALL GSTART
GLIN1:  CALL SYNCHR
        DB MINUTK
        CALL GXY
        CALL GCOLOR
        LD C,0
        LD A,(HL)
        CP ','
        JR NZ,GLIN3
        CALL CHRGTR
        CP 'B'
        JP NZ,SNERR
        INC C
        CALL CHRGTR
        CP 'F'
        JR NZ,GLIN3
        INC C
        CALL CHRGTR
GLIN3:  PUSH HL
        LD HL,(GX2)     ;次の LINE - は終わりの点から
        PUSH HL
        LD HL,(GY2)
        PUSH HL
        LD A,C
        OR A
        JR Z,GLIN4
        DEC A
        JR Z,GBOX
        CALL GFILL
        JR GLIN5
GLIN4:  CALL GSEG
GLIN5:  POP HL
        LD (GY1),HL
        LD (GY2),HL
        POP HL
        LD (GX1),HL
        LD (GX2),HL
        POP HL
        RET
GBOX:   LD HL,(GX1)     ;4 本の線
        PUSH HL
        LD HL,(GY1)
        PUSH HL
        LD HL,(GY2)
        PUSH HL
        LD HL,(GY1)     ;上 (GY2=GY1)
        LD (GY2),HL
        CALL GSEG
        POP HL          ;右 (いま X=X2)
        LD (GY2),HL
        CALL GSEG
        POP DE
        POP HL
        LD (GX2),HL     ;下
        PUSH DE
        CALL GSEG
        POP HL          ;左
        LD (GY2),HL
        CALL GSEG
        JR GLIN5
; 線を引く。終わると GX1,GY1 は終わりの点
GSEG:   LD HL,(GX2)
        LD DE,(GX1)
        CALL GDIST
        LD (GDX),HL
        LD (GSX),BC
        LD HL,(GY2)
        LD DE,(GY1)
        CALL GDIST
        LD (GDY),HL
        LD (GSY),BC
        EX DE,HL
        LD HL,(GDX)
        OR A
        SBC HL,DE
        LD (GER),HL
GSEG1:  CALL GDOT
        LD HL,(GX1)
        LD DE,(GX2)
        OR A
        SBC HL,DE
        JR NZ,GSEG2
        LD HL,(GY1)
        LD DE,(GY2)
        OR A
        SBC HL,DE
        RET Z
GSEG2:  LD HL,(GER)
        LD D,H
        LD E,L
        ADD HL,HL
        PUSH HL         ;2e > -dy なら x を進める
        LD BC,(GDY)
        ADD HL,BC
        LD A,H
        OR A
        JP M,GSEG3
        OR L
        JR Z,GSEG3
        EX DE,HL
        OR A
        SBC HL,BC
        LD (GER),HL
        LD HL,(GX1)
        LD BC,(GSX)
        ADD HL,BC
        LD (GX1),HL
GSEG3:  POP HL          ;2e < dx なら y を進める
        LD BC,(GDX)
        OR A
        SBC HL,BC
        BIT 7,H
        JR Z,GSEG1
        LD HL,(GER)
        ADD HL,BC
        LD (GER),HL
        LD HL,(GY1)
        LD BC,(GSY)
        ADD HL,BC
        LD (GY1),HL
        JR GSEG1
GDIST:  LD BC,1         ;HL=|HL-DE| BC=向き。離れすぎはエラー
        OR A
        SBC HL,DE
        JP PE,FCERR
        BIT 7,H
        RET Z
        LD BC,-1
        XOR A
        SUB L
        LD L,A
        SBC A,A
        SUB H
        LD H,A
        RET
; 中を塗った四角
GFILL:  LD HL,GX1
        LD DE,GX2
        LD B,DOTW-1
        CALL GSORT
        RET C
        LD HL,GY1
        LD DE,GY2
        LD B,DOTH-1
        CALL GSORT
        RET C
GFIL1:  LD HL,(GX1)
        PUSH HL
        IF GFAST
        CALL GHLIN       ;1 行をまとめて塗る (機種側)
        ELSE
GFIL2:  CALL GDOT
        LD HL,(GX1)
        LD A,(GX2)
        CP L
        INC HL
        LD (GX1),HL
        JR NZ,GFIL2
        ENDIF
        POP HL
        LD (GX1),HL
        LD HL,(GY1)
        LD A,(GY2)
        CP L
        INC HL
        LD (GY1),HL
        JR NZ,GFIL1
        RET
; (HL)≦(DE) に並べて 0～B に収める。画面の外だけならキャリー
GSORT:  PUSH HL
        PUSH DE
        LD A,(HL)
        INC HL
        LD H,(HL)
        LD L,A
        EX DE,HL
        LD A,(HL)
        INC HL
        LD H,(HL)
        LD L,A          ;DE=1 つ目 HL=2 つ目
        LD A,H
        XOR D
        JP P,GSOR2
        BIT 7,H         ;符号が違うとき
        JR Z,GSOR3
        EX DE,HL
        JR GSOR3
GSOR2:  PUSH HL
        OR A
        SBC HL,DE
        POP HL
        JR NC,GSOR3
        EX DE,HL
GSOR3:  BIT 7,H         ;大きいほうが負
        JR NZ,GSORX
        LD C,B
        LD B,0
        BIT 7,D
        JR Z,GSOR4
        LD DE,0
GSOR4:  PUSH HL
        LD H,B
        LD L,C
        OR A
        SBC HL,DE
        POP HL
        JR C,GSORX
        PUSH HL
        OR A
        SBC HL,BC
        POP HL
        JR C,GSOR5
        LD H,B
        LD L,C
GSOR5:  EX DE,HL        ;DE=大 HL=小
        EX (SP),HL
        LD (HL),E
        INC HL
        LD (HL),D
        POP DE
        POP HL
        LD (HL),E
        INC HL
        LD (HL),D
        OR A
        RET
GSORX:  POP DE
        POP HL
        SCF
        RET
