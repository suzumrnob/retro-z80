; ============================================================
; CP/M 用の BASIC.COM：画面・キーと、BDOS を使うファイル（オリジナル）
; BIOS と BDOS だけを使うので、Z80 の CP/M 2.2 ならどれでも動くはず
; 画面の制御は ADM-3A の書き方 (1AH 消去、ESC = 行 桁)
; ============================================================
BDOS    EQU 5
TBUFF   EQU 80H
        JP CPMST
        DB "GW-BASIC (C) MICROSOFT, MIT LICENSE"
CPMST:  LD SP,(0006H)
        LD HL,RAMBEG    ;作業領域を 0 に
        LD DE,RAMBEG+1
        LD BC,RAMEND-RAMBEG-1
        LD (HL),0
        LDIR
        LD HL,(0001H)   ;BIOS の表の番地を写しておく
        LD DE,3
        LD B,3
        LD IX,BCONST+1
CPMS1:  ADD HL,DE
        LD (IX+0),L
        LD (IX+1),H
        ADD IX,DE
        DJNZ CPMS1
        LD DE,15
        ADD HL,DE
        LD (BLIST+1),HL ;いったん CONOUT+15=SELDSK
        LD HL,(BLIST+1)
        LD (BSELD+1),HL
        LD HL,(0001H)
        LD DE,12
        ADD HL,DE
        LD (BLIST+1),HL
; 「BASIC NAME」なら、起動してから RUN "NAME" と打ったことにする
        LD HL,TBUFF
        LD B,(HL)
        INC B
        DEC B
        JR Z,CPMS5
        INC HL
CPMS2:  LD A,(HL)
        CP 32
        JR NZ,CPMS3
        INC HL
        DJNZ CPMS2
        JR CPMS5
CPMS3:  PUSH HL
        LD HL,INJT
        LD DE,INJ
        LD C,4
CPMS4:  LD A,(HL)
        LD (DE),A
        INC HL
        INC DE
        DEC C
        JR NZ,CPMS4
        POP HL
CPMS6:  LD A,(HL)
        LD (DE),A
        INC HL
        INC DE
        DJNZ CPMS6
        LD A,34
        LD (DE),A
        INC DE
        LD A,13
        LD (DE),A
        LD HL,INJ
        LD (INJP),HL
CPMS5:  JP BASIC
INJT:   DB "RUN",34
; BIOS の入口 (番地は起動時に入る)
BCONST: JP 0
BCONIN: JP 0
BCONO:  JP 0
BLIST:  JP 0
BSELD:  JP 0
; ---- 画面 ----
MCHPUT: PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        CP 32
        JR C,PUTCTL
PUTRAW: LD C,A
        CALL BCONO
PUTX:   POP HL
        POP DE
        POP BC
        POP AF
        RET
PUTCTL: CP 28
        JR C,PUTRAW
        LD C,30         ;28 左上
        JR Z,PUTONE
        CP 29
        LD C,13         ;29 行の頭
        JR Z,PUTONE
        CP 30           ;30 行の終わりまで消す / 31 画面の終わりまで
        LD C,'T'
        JR Z,PUTESC
        LD C,'Y'
PUTESC: PUSH BC
        LD C,27
        CALL BCONO
        POP BC
PUTONE: CALL BCONO
        JP PUTX
MCLS:   PUSH AF
        LD A,1AH
        CALL MCHPUT
        POP AF
        RET
CLS:    RET NZ
        CALL MCLS
        XOR A
        LD (TTYPOS),A
        LD (CROW),A
        RET
BEEPS:  RET NZ
        LD A,7
        JP MCHPUT
LOCATE: CALL GETBYT     ;LOCATE 行,桁 (1 から)
        DEC A
        CP 25
        JP NC,FCERR
        PUSH AF
        CALL SYNCHR
        DB ','
        CALL GETBYT
        DEC A
        CP 80
        JP NC,FCERR
        LD (TTYPOS),A
        LD E,A
        POP AF
        LD (CROW),A
        ADD A,32
        LD D,A
        LD A,27
        CALL MCHPUT
        LD A,'='
        CALL MCHPUT
        LD A,D
        CALL MCHPUT
        LD A,E
        ADD A,32
        JP MCHPUT
MROW:   LD A,(CROW)
        INC A
        RET
COLOR:  CALL GETBYT     ;COLOR 色 (0～7)
        CP 8
        JP NC,FCERR
        LD (CURCOL),A
        LD E,A
        LD D,0
        PUSH HL
        LD HL,ANSIC     ;端末には ESC [ 3n m で伝える
        ADD HL,DE
        LD A,(HL)
        LD (ESCCOL+3),A
        LD HL,ESCCOL
        LD B,5
COLOR1: LD A,(HL)
        CALL MCHPUT
        INC HL
        DJNZ COLOR1
        POP HL
        RET
ANSIC:  DB "04152637"
ESCCOL: DB 27,"[37m"
; 点は、このエミュレータの端末だけの書き方: ESC P 色 x y (どれも +32)
DOTW    EQU 160
DOTH    EQU 100
GCMAX   EQU 8
GCERA   EQU 8
GFAST   EQU 0
DOTPUT: PUSH AF
        LD A,27
        CALL DOTO
        LD A,'P'
        CALL DOTO
        POP AF
        ADD A,32
        CALL DOTO
DOTXY:  LD A,D
        ADD A,32
        CALL DOTO
        LD A,E
        ADD A,32
DOTO:   PUSH DE
        LD C,A
        CALL BCONO
        POP DE
        RET
DOTGET: LD A,27
        CALL DOTO
        LD A,'Q'
        CALL DOTO
        CALL DOTXY
        IN A,(4)
        RET
SOUNDS:
SCREEN:
SCRENF:
PRTAT:  JP SNERR
MWIDTH:
GRPRST:
        RET
MINIT:  LD A,7
        LD (CURCOL),A
        LD A,80
        LD (LINLEN),A
        RET
MLPT:   PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        LD C,A
        CALL BLIST
        JP PUTX
MLINE:  JP STDLIN
MEMTOP: LD HL,(0006H)   ;BDOS の手前まで
        LD L,0
        DEC HL
        RET
MEXIT:  JP 0
; ---- キー ----
MCHSNS: PUSH BC
        PUSH DE
        PUSH HL
        LD HL,(INJP)
        LD A,H
        OR L
        JR NZ,GETINJ
        LD HL,PEND
        LD A,(HL)
        LD (HL),0
        OR A
        JR NZ,GETX
        CALL BCONST
        OR A
        CALL NZ,BCONIN
GETX:   POP HL
        POP DE
        POP BC
        RET
GETINJ: LD A,(HL)
        INC HL
        CP 13
        JR NZ,GETIN1
        LD HL,0
GETIN1: LD (INJP),HL
        JR GETX
MCHGET: CALL GETPND     ;待つときは CONIN を使う
        RET NZ
        PUSH BC
        PUSH DE
        PUSH HL
        CALL BCONIN
        JR GETX
GETPND: LD A,(INJP+1)
        OR A
        JR NZ,GETPN1
        LD A,(PEND)
        OR A
        RET Z
GETPN1: CALL MCHSNS
        OR A
        RET
MBREAK: LD A,(PEND)     ;Ctrl+C なら NZ。ほかの字は取っておく
        OR A
        JR NZ,MBRK1
        PUSH BC
        PUSH DE
        PUSH HL
        CALL BCONST
        OR A
        CALL NZ,BCONIN
        POP HL
        POP DE
        POP BC
        CP 19           ;Ctrl+S は次の字まで止める
        JR NZ,MBRK2
        CALL MCHGET
MBRK2:  LD (PEND),A
MBRK1:  CP 3
        JR Z,MBRK3
        XOR A
        RET
MBRK3:  XOR A
        LD (PEND),A
        INC A
        RET
; ============================================================
; ファイル。glue.asm からは「ディスク装置のポート」の代わりにここを呼ぶ
; 通り道 (IX) の並び: FCB 36 バイト、下の作業、128 バイトの置き場
; ============================================================
CMODE   EQU 36          ;0 閉 1 読 2 書 3 一覧
CPTR    EQU 37          ;置き場の位置 (128 なら空／いっぱい)
CTEXT   EQU 38          ;1 なら文字 (改行と 1AH を直す)
CHDR    EQU 39          ;SAVE・LOAD の見出しの残り
CLAST   EQU 40          ;前に読んだ字
CREC    EQU 41          ;読み書きしたレコード数
CEOF    EQU 43
CBUF    EQU 44
CHSZ    EQU 172
DKOX:   PUSH AF         ;OUT (DKX),A
        AND 7
        LD (DKCH),A
        POP AF
        RET
DKIC:   LD A,(DKST)     ;IN A,(DKC)
        RET
DKOP:   PUSH AF         ;OUT (DKP),A  名前の 1 文字
        PUSH HL
        LD HL,DNLEN
        LD H,(HL)
        LD L,A
        LD A,H
        CP 39
        JR NC,DKOP1
        PUSH DE
        LD E,A
        LD D,0
        INC A
        LD (DNLEN),A
        LD A,L
        LD HL,DNAM
        ADD HL,DE
        LD (HL),A
        POP DE
DKOP1:  POP HL
        POP AF
        RET
DKIP:   PUSH HL         ;IN A,(DKP)  数の下位、上位
        LD HL,(DKQ)
        LD A,L
        LD L,H
        LD (DKQ),HL
        POP HL
        RET
DKIM:   PUSH IX         ;IN A,(DKD+4)  向き
        PUSH BC
        PUSH DE
        PUSH HL
        CALL DKCHN
        LD A,(IX+CMODE)
        JR DKRET
DKCHN:  LD A,(DKCH)     ;IX=今の通り道 (DE を壊す)
        LD IX,CHTAB
        LD DE,CHSZ
        INC A
DKCHN1: DEC A
        RET Z
        ADD IX,DE
        JR DKCHN1
DKRET:  POP HL
        POP DE
        POP BC
        POP IX
        RET
DKIX:   PUSH IX         ;IN A,(DKX)  終わりなら 80H
        PUSH BC
        PUSH DE
        PUSH HL
        CALL DKCHN
        CALL PEEKC
        LD A,0
        JR NC,DKRET
        LD A,80H
        JR DKRET
DKID:   PUSH IX         ;IN A,(DKD)  1 文字読む
        PUSH BC
        PUSH DE
        PUSH HL
        CALL DKCHN
        LD A,(IX+CHDR)
        OR A
        JR NZ,DKID2
        CALL PEEKC
        JR C,DKID1
        INC (IX+CPTR)
        LD (IX+CLAST),A
        JR DKRET
DKID1:  XOR A
        JR DKRET
DKID2:  DEC (IX+CHDR)   ;見出し: 種類 番地(2) 長さ(2)
        CP 5
        LD A,(DKTYP)
        JR Z,DKRET
        LD A,(IX+CHDR)
        CP 2
        JR NC,DKID1
        LD A,(IX+CTEXT)
        OR A
        JR NZ,DKID1
        CALL PEEKC       ;長さはファイルの中にある
        JR C,DKID1
        INC (IX+CPTR)
        JR DKRET
; 次の 1 文字を見る。終わりならキャリー
PEEKC:   LD A,(IX+CMODE)
        CP 3
        JP Z,LSTPK
        CP 1
        SCF
        RET NZ
        LD A,(IX+CEOF)
        OR A
        SCF
        RET NZ
        LD A,(IX+CPTR)
        CP 128
        JR C,PEEK1
        CALL SETBUF     ;次のレコードを読む
        LD C,20
        CALL FBDOS
        OR A
        JR NZ,PEEKE
        CALL INCREC
        XOR A
        LD (IX+CPTR),A
PEEK1:  CALL BUFAD
        LD A,(IX+CTEXT)
        OR A
        LD A,(HL)
        RET Z
        CP 1AH
        JR Z,PEEKE
        CP 10
        JR Z,PEEK2
        AND 7FH
        RET
PEEK2:  LD A,(IX+CLAST) ;CR のあとの LF は読み飛ばす
        CP 13
        LD A,13
        RET NZ          ;(13 は 13 以上なのでキャリーは立たない)
        INC (IX+CPTR)
        LD (IX+CLAST),0
        JR PEEKC
PEEKE:  LD (IX+CEOF),1
        SCF
        RET
BUFAD:  PUSH IX         ;HL=置き場の中の番地 (A=位置)
        POP HL
        LD A,(IX+CPTR)
        ADD A,CBUF
        LD E,A
        LD D,0
        ADD HL,DE
        RET
SETBUF: PUSH IX         ;DMA=置き場
        POP HL
        LD DE,CBUF
        ADD HL,DE
        EX DE,HL
SETDMA: LD C,26
        JR CBDOS
FBDOS:  PUSH IX         ;DE=FCB
        POP DE
CBDOS:  PUSH IX
        PUSH IY
        CALL BDOS
        POP IY
        POP IX
        RET
INCREC: INC (IX+CREC)
        RET NZ
        INC (IX+CREC+1)
        RET
; ---- 書く ----
DKOD:   PUSH AF         ;OUT (DKD),A
        PUSH IX
        PUSH BC
        PUSH DE
        PUSH HL
        LD C,A
        CALL DKCHN
        LD A,(IX+CMODE)
        CP 2
        JR NZ,DKOD9
        LD A,(IX+CHDR)
        OR A
        JR NZ,DKOD5
        LD A,C
        CALL WRB
        CP 13
        JR NZ,DKOD9
        LD A,(IX+CTEXT)
        OR A
        LD A,10
        CALL NZ,WRB
DKOD9:  POP HL
        POP DE
        POP BC
        POP IX
        POP AF
        RET
DKOD5:  DEC (IX+CHDR)   ;SAVE の見出し: 種類 番地(2)
        CP 3
        JR NZ,DKOD9
        LD (IX+CTEXT),1
        LD A,C
        CP 'T'
        JR Z,DKOD9
        LD (IX+CTEXT),0
        LD A,0FFH       ;FFH 長さ(2) 中身
        CALL WRB
        LD HL,(VARTAB)
        LD DE,(TXTTAB)
        OR A
        SBC HL,DE
        PUSH HL
        LD A,L
        CALL WRB
        POP HL
        LD A,H
        CALL WRB
        JR DKOD9
WRB:    PUSH AF         ;A を置き場へ。128 たまったら書く
        LD C,A
        CALL BUFAD
        LD (HL),C
        INC (IX+CPTR)
        LD A,(IX+CPTR)
        CP 128
        CALL NC,WRREC
        POP AF
        RET
WRREC:  CALL SETBUF
        LD (IX+CPTR),0
        LD C,21
        CALL FBDOS
        OR A
        JP Z,INCREC
        LD A,2
        LD (DKST),A
        RET
; ---- 命令 ----
DKOC:   PUSH AF         ;OUT (DKC),A
        PUSH IX
        PUSH BC
        PUSH DE
        PUSH HL
        LD C,A
        XOR A
        LD (DKST),A
        LD A,C
        PUSH AF
        CALL DKCHN
        POP AF
        LD HL,DKCRET
        PUSH HL
        OR A
        JR Z,DKC0
        DEC A
        JP Z,DKC1
        DEC A
        JP Z,DKC2
        DEC A
        JP Z,DKC3
        DEC A
        JP Z,DKC4
        DEC A
        JP Z,DKC5
        DEC A
        JP Z,DKC6
        DEC A
        JP Z,DKC7
        DEC A
        JR Z,DKC8
        DEC A
        JP Z,DKC9
        DEC A
        JP Z,DKC10
        DEC A
        JR Z,DKC11
        DEC A
        JR Z,DKC12
        LD A,(IX+CPTR)  ;13 1 文字戻す
        OR A
        RET Z
        DEC (IX+CPTR)
        RET
DKC0:   LD (DNLEN),A    ;名前を消す
        RET
DKC8:   LD A,(IX+CMODE) ;開いているか
        OR A
        RET NZ
        LD A,5
SETST:  LD (DKST),A
        RET
DKC11:  LD L,(IX+CREC)  ;LOC: いままでのバイト数
        LD H,(IX+CREC+1)
        CALL MUL128
        LD A,(IX+CMODE)
        CP 1
        LD E,(IX+CPTR)
        LD D,0
        JR NZ,DKC11A
        LD A,L          ;読むときは先に 1 レコード読んである
        OR H
        JR Z,DKC11Q
        LD BC,-128
        ADD HL,BC
DKC11A: ADD HL,DE
DKC11Q: LD (DKQ),HL
        RET
DKC12:  LD A,(IX+CMODE) ;LOF: 大きさ (128 バイト単位)
        CP 2
        JR Z,DKC11
        LD C,35
        CALL FBDOS
        LD L,(IX+33)
        LD H,(IX+34)
        CALL MUL128
        JR DKC11Q
MUL128: LD B,7
MUL12:  ADD HL,HL
        DJNZ MUL12
        RET
DKCRET: POP HL
        POP DE
        POP BC
        POP IX
        POP AF
        RET
; ---- 名前 → FCB ---- (DE=FCB、HL=名前。B=拡張子がないとき .BAS を付けるか)
; 正しくなければ呼び出し元の命令ごと終わる
PARSE:  LD A,(DNLEN)
        LD E,A
        LD D,0
        LD HL,DNAM
        ADD HL,DE
        LD (HL),0
        LD HL,DNAM
        PUSH IX
        POP DE
PARSEH: PUSH DE         ;FCB を空に
        PUSH BC
        PUSH HL
        LD H,D
        LD L,E
        LD B,36
        XOR A
PARS1:  LD (HL),A
        INC HL
        DJNZ PARS1
        LD H,D
        LD L,E
        INC HL
        LD B,11
PARS2:  LD (HL),32
        INC HL
        DJNZ PARS2
        POP HL
        POP BC
PARS3:  LD A,(HL)
        CP 32
        JR NZ,PARS4
        INC HL
        JR PARS3
PARS4:  INC HL          ;ドライブ
        LD A,(HL)
        DEC HL
        CP ':'
        JR NZ,PARS5
        LD A,(HL)
        CALL UPPER
        SUB 'A'-1
        JR Z,PARSX
        CP 17
        JR NC,PARSX
        LD (DE),A
        INC HL
        INC HL
        PUSH HL         ;そのドライブがあるか BIOS に聞いて、元に戻す
        PUSH DE
        PUSH BC
        PUSH IX
        DEC A
        LD C,A
        LD E,0FFH
        CALL BSELD
        PUSH HL
        LD C,25
        CALL BDOS
        LD C,A
        LD E,0FFH
        CALL BSELD
        POP HL
        LD A,H
        OR L
        POP IX
        POP BC
        POP DE
        POP HL
        JR NZ,PARS5
        LD A,4
        JR PARSZ
PARS5:  INC DE
        LD C,8
        CALL PARSN
        LD A,(HL)
        CP '.'
        JR NZ,PARS6
        INC HL
        LD C,3
        CALL PARSN
        LD A,(HL)
        JR PARS7
PARS6:  INC B           ;拡張子なし
        DEC B
        JR Z,PARS7
        PUSH AF
        LD A,'B'
        LD (DE),A
        INC DE
        LD A,'A'
        LD (DE),A
        INC DE
        LD A,'S'
        LD (DE),A
        POP AF
PARS7:  OR A            ;余分な字があれば間違い
        JR NZ,PARSX
        POP DE
        PUSH DE
        INC DE
        LD A,(DE)
        CP 32
        JR Z,PARSX
        POP DE
        RET
PARSX:  LD A,3
PARSZ:  LD (DKST),A
        POP DE
        POP AF          ;PARSE の戻り番地
        RET
; C 文字まで写す。DE は次の欄まで進む
PARSN:  LD A,(HL)
        CALL UPPER
        CP '*'
        JR Z,PARN4
        CP 33
        JR C,PARN3
        CP '.'
        JR Z,PARN3
        PUSH HL
        PUSH BC
        LD HL,BADCH
        LD B,BADCHE-BADCH
PARN1:  CP (HL)
        JR Z,PARN2
        INC HL
        DJNZ PARN1
        POP BC
        POP HL
        INC C
        DEC C
        RET Z           ;長すぎる
        LD (DE),A
        INC DE
        INC HL
        DEC C
        JR PARSN
PARN2:  POP BC
        POP HL
PARN3:  INC C           ;残りは空白のまま
PARN5:  DEC C
        JR Z,PARN6
        INC DE
        JR PARN5
PARN6:  LD A,(HL)       ;うしろの空白は捨てる
        CP 32
        RET NZ
        INC HL
        JR PARN6
PARN4:  INC HL          ;* は残りを ? に
        LD A,(FILEOK)
        OR A
        JR Z,PARN6
        INC C
PARN7:  DEC C
        JR Z,PARN6
        LD A,'?'
        LD (DE),A
        INC DE
        JR PARN7
BADCH:  DB "<>,;:=?[]|/",34
BADCHE:
UPPER:  CP 'a'
        RET C
        CP 'z'+1
        RET NC
        SUB 32
        RET
; ---- 開く・閉じる ----
NEWCH:  LD (IX+CMODE),1 ;使い始めの値
        LD (IX+CPTR),128
        LD (IX+CTEXT),1
        LD (IX+CHDR),0
        LD (IX+CLAST),0
        LD (IX+CREC),0
        LD (IX+CREC+1),0
        LD (IX+CEOF),0
        RET
DKC1:   LD B,0          ;1 読む
DKC1A:  CALL DKC3A
        CALL PARSE
        LD C,15
        CALL FBDOS
        INC A
        LD A,1
        JP Z,SETST
        JR NEWCH
DKC5:   LD B,1          ;5 LOAD
        CALL DKC1A
        LD A,(DKST)
        OR A
        RET NZ
        LD (IX+CTEXT),0
        LD A,'T'
        LD (DKTYP),A
        CALL PEEKC
        JR C,DKC5A
        INC A
        JR NZ,DKC5A
        INC (IX+CPTR)
        LD (IX+CHDR),5
        LD A,'B'
        LD (DKTYP),A
        RET
DKC5A:  LD (IX+CTEXT),1
        LD (IX+CEOF),0
        LD (IX+CHDR),5
        RET
DKC2:   LD B,0          ;2 書く
DKC2A:  CALL DKC3A
        CALL PARSE
        LD C,19
        CALL FBDOS
        CALL CLRFCB
DKC2B:  LD C,22
        CALL FBDOS
        INC A
        LD A,7
        JP Z,SETST
        CALL NEWCH
        LD (IX+CMODE),2
        LD (IX+CPTR),0
        RET
CLRFCB: LD (IX+12),0
        LD (IX+14),0
        LD (IX+15),0
        LD (IX+32),0
        RET
DKC4:   LD B,1          ;4 SAVE
        CALL DKC2A
        LD A,(DKST)
        OR A
        RET NZ
        LD (IX+CHDR),3
        RET
DKC7:   LD B,0          ;7 続きを書く
        CALL DKC3A
        CALL PARSE
        LD C,15
        CALL FBDOS
        INC A
        JR Z,DKC2B
        CALL NEWCH
        LD (IX+CMODE),2
        LD (IX+CPTR),0
        LD C,35         ;大きさ → 最後のレコード
        CALL FBDOS
        LD L,(IX+33)
        LD H,(IX+34)
        LD A,H
        OR L
        RET Z
        DEC HL
        LD (IX+33),L
        LD (IX+34),H
        LD (IX+CREC),L
        LD (IX+CREC+1),H
        CALL SETBUF
        LD C,33
        CALL FBDOS
DKC7A:  CALL BUFAD      ;1AH をさがす
        LD A,(HL)
        CP 1AH
        RET Z
        INC (IX+CPTR)
        LD A,(IX+CPTR)
        CP 128
        JR C,DKC7A
        LD (IX+CPTR),0  ;いっぱいなら次のレコードから
        CALL INCREC
        LD C,20
        JP FBDOS
DKC3A:  PUSH BC         ;開いたままなら先に閉じる
        CALL DKC3
        POP BC
        RET
DKC3:   LD A,(IX+CMODE) ;3 閉じる
        LD (IX+CMODE),0
        CP 2
        RET NZ
        LD A,(IX+CPTR)
        OR A
        JR Z,DKC3C
        LD A,(IX+CTEXT)
        OR A
        JR Z,DKC3B
        LD A,1AH
        CALL WRB
        LD A,(IX+CPTR)
        OR A
        JR Z,DKC3C
DKC3B:  CALL BUFAD      ;残りを 1AH で埋める
        LD A,128
        SUB (IX+CPTR)
        LD B,A
DKC3D:  LD (HL),1AH
        INC HL
        DJNZ DKC3D
        CALL WRREC
DKC3C:  LD C,16
        CALL FBDOS
        INC A
        RET NZ
        LD A,2
        JP SETST
; ---- 消す・名前を変える ----
DKC9:   CALL TMPFCB
        CALL PARSEH
        LD DE,WFCB
        LD C,19
        CALL CBDOS
        INC A
        RET NZ
        LD A,1
        JP SETST
TMPFCB: LD A,(DNLEN)    ;HL=名前 DE=作業用の FCB
        LD E,A
        LD D,0
        LD HL,DNAM
        ADD HL,DE
        LD (HL),0
        LD HL,DNAM
        LD DE,WFCB
        LD B,0
        RET
DKC10:  CALL TMPFCB
        PUSH HL
DKC10A: LD A,(HL)       ;TAB で 2 つに分かれている
        INC HL
        OR A
        JR Z,DKC10X
        CP 9
        JR NZ,DKC10A
        DEC HL
        LD (HL),0
        INC HL
        LD DE,WFCB
        CALL PARSEH2    ;新しい名前
        LD HL,WFCB
        LD DE,WFCB2
        LD BC,16
        LDIR
        LD DE,WFCB      ;もうあればエラー
        LD C,15
        CALL CBDOS
        INC A
        JR NZ,DKC10E
        POP HL
        LD DE,WFCB
        CALL PARSEH
        LD HL,WFCB2
        LD DE,WFCB+16
        LD BC,16
        LDIR
        LD DE,WFCB
        LD C,23
        CALL CBDOS
        INC A
        RET NZ
        LD A,1
        JP SETST
DKC10E: LD A,9
        CALL SETST
DKC10X: POP HL
        RET
PARSEH2:LD B,0          ;だめなら DKC10 が積んだ HL も捨てて戻る
        CALL PARSEH
        LD A,(DKST)
        OR A
        RET Z
        POP HL
        POP HL
        RET
; ---- 一覧 ----  1 件ずつ探して、置き場に文字を作る
DKC6:   CALL DKC3
        LD A,1
        LD (FILEOK),A
        LD A,(DNLEN)
        OR A
        JR NZ,DKC6B
DKC6A:  LD HL,DNAM      ;名前がなければ全部
        LD (HL),'*'
        INC HL
        LD (HL),'.'
        INC HL
        LD (HL),'*'
        LD A,3
        LD (DNLEN),A
        JR DKC6C
DKC6B:  CP 2            ;「B:」だけなら B:*.*
        JR NZ,DKC6C
        LD A,(DNAM+1)
        CP ':'
        JR NZ,DKC6C
        LD HL,DNAM+2
        LD (HL),'*'
        INC HL
        LD (HL),'.'
        INC HL
        LD (HL),'*'
        LD A,5
        LD (DNLEN),A
DKC6C:  LD B,0
        CALL PARSE
        XOR A
        LD (FILEOK),A
        LD A,(DKST)
        OR A
        RET NZ
        CALL NEWCH
        LD (IX+CMODE),3
        LD (IX+CPTR),0
        LD (IX+CBUF),0
        XOR A
        LD (LSTN),A
        LD A,17
        LD (LSTFN),A
        RET
LSTPK:  LD A,(IX+CEOF)
        OR A
        SCF
        RET NZ
        CALL BUFAD
        LD A,(HL)
        OR A
        RET NZ
        LD A,(LSTN)
        INC A
        JR Z,LSTEN2
        LD DE,TBUFF     ;次の 1 件
        CALL SETDMA
        LD A,(LSTFN)
        LD C,A
        LD A,18
        LD (LSTFN),A
        CALL FBDOS
        CP 4
        JR NC,LSTEND
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,TBUFF+1
        LD L,A
        LD H,0
        PUSH IX
        POP DE
        PUSH HL
        LD HL,CBUF
        ADD HL,DE
        EX DE,HL
        POP HL
        LD (IX+CPTR),0
        LD A,(LSTN)
        INC A
        LD (LSTN),A
        CP 6            ;1 行に 5 つ
        JR C,LST1
        LD A,1
        LD (LSTN),A
        LD A,13
        LD (DE),A
        INC DE
LST1:   LD B,8
        CALL LSTCP
        LD A,'.'
        LD (DE),A
        INC DE
        LD B,3
        CALL LSTCP
        LD B,3
LST2:   LD A,32
        LD (DE),A
        INC DE
        DJNZ LST2
        XOR A
        LD (DE),A
        JR LSTPK
LSTCP:  LD A,(HL)
        AND 7FH
        LD (DE),A
        INC HL
        INC DE
        DJNZ LSTCP
        RET
LSTEND: LD (IX+CPTR),0  ;最後に改行
        LD (IX+CBUF),13
        LD (IX+CBUF+1),0
        LD A,0FFH
        LD (LSTN),A
        LD A,13
        OR A
        RET
LSTEN2: LD (IX+CEOF),1
        SCF
        RET
