; ============================================================
; MSX (MSX1) 用ファームウェア（オリジナル。MSX の BIOS と MSX-BASIC は含まない）
; 0000H～7FFFH の ROM。よく使われる BIOS の入口と作業領域の番地は実機に合わせてある
; 文字の形は C-BIOS のもの（LICENSES/C-BIOS.txt）
; ============================================================
VDPD    EQU 98H
VDPC    EQU 99H
PSGA    EQU 0A0H
PSGW    EQU 0A1H
PSGR    EQU 0A2H
PPIA    EQU 0A8H        ;スロット
PPIB    EQU 0A9H        ;キーの列
PPIC    EQU 0AAH        ;キーの行・カセット
RG0SAV  EQU 0F3DFH      ;VDP に書いた値
RG1SAV  EQU 0F3E0H
STATFL  EQU 0F3E7H
FORCLR  EQU 0F3E9H      ;文字・背景・まわりの色
BAKCLR  EQU 0F3EAH
BDRCLR  EQU 0F3EBH
CURCOL  EQU FORCLR
SCRMOD  EQU 0FCAFH
JIFFY   EQU 0FC9EH      ;1/60 秒ごとに増える
HTIMI   EQU 0FD9FH      ;割り込みのたびに呼ばれる所
SYSV    EQU 0F400H
CX      EQU SYSV        ;桁
CY      EQU SYSV+1      ;行
CURON   EQU SYSV+2
SCW     EQU SYSV+3
SCH     EQU SYSV+4
EDX     EQU SYSV+5
EDY     EQU SYSV+6
MARG    EQU SYSV+7      ;左の余白
WID0    EQU SYSV+8      ;SCREEN 0・1 の桁数
WID1    EQU SYSV+9
LINK    EQU SYSV+10     ;25 バイト
LINB    EQU SYSV+64     ;行を写すときの置き場
PLBUF   EQU 0F500H      ;PLAY の文字 (256 x 3)
MSTK    EQU 0FBF0H
MONBUF  EQU 0FC00H
DKC     EQU 0E0H
DKP     EQU 0E1H
DKD     EQU 0E2H
DKX     EQU 0E3H
MONC    EQU 0E8H
MONA    EQU 0E9H
KEYP    EQU 0ECH        ;打った文字 (なければ 0)
BRKP    EQU 0EDH
LPTP    EQU 0EEH
        DI
        JP START
        DW CGFONT       ;04H 文字の形
        DB VDPD,VDPD
        RET             ;08H
        DS 18H-$,0
        JP MCHPUT       ;18H OUTDO
        DS 20H-$,0
        LD A,H          ;20H DCOMPR: HL と DE を比べる
        SUB D
        RET NZ
        LD A,L
        SUB E
        RET
        DS 30H-$,0
        JP BRKPT        ;30H ブレークポイント
        DS 38H-$,0
        JP ISR          ;38H 1/60 秒の割り込み
        DS 41H-$,0
        JP DISSCR       ;41H
        JP ENASCR       ;44H
        JP WRTVDP       ;47H B を VDP の C 番へ
        JP RDVRM        ;4AH HL → A
        JP WRTVRM       ;4DH A → HL
        JP SETRD        ;50H
        JP SETWR        ;53H
        JP FILVRM       ;56H HL から BC バイトを A に
        JP LDIRMV       ;59H VRAM HL → メモリ DE
        JP LDIRVM       ;5CH メモリ HL → VRAM DE
        JP CHGMOD       ;5FH
        JP CHGCLR       ;62H
        RETN            ;66H NMI
        DS 69H-$,0
        JP CLRSPR       ;69H
        JP INITXT       ;6CH
        JP INIT32       ;6FH
        JP INIGRP       ;72H
        DS 90H-$,0
        JP GICINI       ;90H PSG を止める
        JP WRTPSG       ;93H E を PSG の A 番へ
        JP RDPSG        ;96H
        DS 9CH-$,0
        JP CHSNS        ;9CH 打たれていれば NZ
        JP MCHGET       ;9FH
        JP MCHPUT       ;A2H
        DS 0B7H-$,0
        JP BREAKX       ;B7H Ctrl+STOP ならキャリー
        DS 0C0H-$,0
        JP SBELL        ;C0H
        JP CLS1         ;C3H
        JP POSIT        ;C6H H=桁 L=行 (1 から)
        DS 0D5H-$,0
        JP GTSTCK       ;D5H
        JP GTTRIG       ;D8H
        DS 141H-$,0
        JP SNSMAT       ;141H キーの行 A → A
        DS 150H-$,0
START:  LD A,0F0H       ;0000～7FFF は ROM、8000～FFFF は RAM
        OUT (PPIA),A
        LD SP,MSTK
        LD HL,0F380H
        LD DE,0F381H
        LD BC,0C7EH
        LD (HL),0
        LDIR
        LD A,0C9H
        LD (HTIMI),A
        LD A,82H
        OUT (0ABH),A
        LD A,50H
        OUT (PPIC),A
        CALL GICINI
        LD HL,040FH     ;白・暗い青・暗い青
        LD (FORCLR),HL
        LD A,4
        LD (BDRCLR),A
        LD HL,2028H
        LD (WID0),HL    ;40 桁と 32 桁
        IM 1
        XOR A
        CALL CHGMOD
        EI
        IN A,(MONA)     ;どちらで起動するか
        CP 3
        JP Z,MON
        JP BASIC
ISR:    PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        IN A,(VDPC)
        LD (STATFL),A
        OR A
        JP P,ISR1
        LD HL,(JIFFY)
        INC HL
        LD (JIFFY),HL
        CALL HTIMI
ISR1:   POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        EI
        RET
; ---- VDP ----
WRTVDP: PUSH AF
        PUSH HL
        LD A,C
        LD HL,RG0SAV
        ADD A,L
        LD L,A
        LD (HL),B
        DI
        LD A,B
        OUT (VDPC),A
        LD A,C
        OR 80H
        OUT (VDPC),A
        EI
        POP HL
        POP AF
        RET
SETWR:  PUSH AF
        LD A,L
        DI
        OUT (VDPC),A
        LD A,H
        AND 3FH
        OR 40H
        OUT (VDPC),A
        EI
        POP AF
        RET
SETRD:  PUSH AF
        LD A,L
        DI
        OUT (VDPC),A
        LD A,H
        AND 3FH
        OUT (VDPC),A
        EI
        POP AF
        RET
RDVRM:  CALL SETRD
        IN A,(VDPD)
        RET
WRTVRM: CALL SETWR
        OUT (VDPD),A
        RET
FILVRM: PUSH BC
        PUSH DE
        CALL SETWR
        LD E,A
FILVR1: LD A,E
        OUT (VDPD),A
        DEC BC
        LD A,B
        OR C
        JR NZ,FILVR1
        LD A,E
        POP DE
        POP BC
        RET
LDIRVM: EX DE,HL
        CALL SETWR
        EX DE,HL
LDIRV1: LD A,(HL)
        OUT (VDPD),A
        INC HL
        INC DE
        DEC BC
        LD A,B
        OR C
        JR NZ,LDIRV1
        RET
LDIRMV: CALL SETRD
LDIRM1: IN A,(VDPD)
        LD (DE),A
        INC DE
        INC HL
        DEC BC
        LD A,B
        OR C
        JR NZ,LDIRM1
        RET
DISSCR: LD A,(RG1SAV)
        AND 0BFH
        JR ENASC1
ENASCR: LD A,(RG1SAV)
        OR 40H
ENASC1: LD B,A
        LD C,1
        JP WRTVDP
INITXT: XOR A
        JR CHGMOD
INIT32: LD A,1
        JR CHGMOD
INIGRP: LD A,2
; 画面を A (0～2) に切り替えて消す
CHGMOD: PUSH AF
        LD (SCRMOD),A
        CALL DISSCR
        LD A,(RG1SAV)   ;スプライトの大きさは変えない
        AND 3
        LD D,A
        POP AF
        LD HL,MODTAB
        PUSH AF
        ADD A,A
        LD E,A
        ADD A,A
        ADD A,A
        SUB E           ;6 倍... 1 組 6 バイト
        LD C,A
        LD B,0
        ADD HL,BC
        LD B,(HL)       ;R0
        LD C,0
        CALL WRTVDP
        INC HL
        LD A,(HL)       ;R1
        AND 0BFH
        OR D
        LD B,A
        INC C
        CALL WRTVDP
        INC HL
        LD D,4
CHGMO1: INC C
        LD B,(HL)
        CALL WRTVDP
        INC HL
        DEC D
        JR NZ,CHGMO1
        LD BC,0706H     ;R6=7
        CALL WRTVDP
        POP AF
        PUSH AF
        LD D,40         ;桁数と余白
        LD HL,WID0
        OR A
        JR Z,CHGMO2
        LD D,32
        INC HL
        CP 2
        JR NZ,CHGMO2
        LD A,32
        JR CHGMO3
CHGMO2: LD A,(HL)
CHGMO3: LD (SCW),A
        LD E,A
        LD A,D
        SUB E
        SRL A
        LD (MARG),A
        LD A,24
        LD (SCH),A
        POP AF
        CP 2
        JR Z,CHGMO5
        LD DE,0000H     ;文字の形を VRAM へ
        OR A
        JR NZ,CHGMO4
        LD D,08H
CHGMO4: LD HL,CGFONT
        LD BC,2048
        CALL LDIRVM
        JR CHGMO7
CHGMO5: LD HL,1800H     ;SCREEN 2 の並び: 0～255 を 3 回
        CALL SETWR
        LD B,3
        XOR A
CHGMO6: OUT (VDPD),A
        INC A
        JR NZ,CHGMO6
        DJNZ CHGMO6
CHGMO7: CALL CHGCLR
        LD A,(SCRMOD)
        OR A
        CALL NZ,CLRSPR
        CALL CLS1
        JP ENASCR
MODTAB: DB 0,0F0H,0,0,1,0
        DB 0,0E0H,6,80H,0,36H
        DB 2,0E0H,6,0FFH,3,36H
; 色を VDP に伝える
CHGCLR: LD A,(SCRMOD)
        OR A
        JR NZ,CHGCL1
        LD A,(BAKCLR)
        LD B,A
        LD A,(FORCLR)
        CALL FGBG
        LD B,A
        JR CHGCL2
CHGCL1: DEC A
        JR NZ,CHGCL3
        CALL ATTR
        LD HL,2000H
        LD BC,32
        CALL FILVRM
CHGCL3: LD A,(BDRCLR)
        LD B,A
CHGCL2: LD C,7
        JP WRTVDP
ATTR:   PUSH BC         ;A=文字の色*16+背景の色
        LD A,(BAKCLR)
        LD B,A
        LD A,(FORCLR)
        CALL FGBG
        POP BC
        RET
FGBG:   ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        OR B
        RET
CLRSPR: LD HL,1B00H     ;スプライトを画面の外へ、形を空に
        CALL SETWR
        LD B,32
CLRSP1: LD A,209
        OUT (VDPD),A
        XOR A
        OUT (VDPD),A
        LD A,32
        SUB B
        OUT (VDPD),A
        LD A,(FORCLR)
        OUT (VDPD),A
        DJNZ CLRSP1
        LD HL,3800H
        LD BC,2048
        XOR A
        JP FILVRM
; ---- 画面 ----
; B 行 C 桁 → HL=VRAM の番地 (文字の画面)
SADR:   PUSH DE
        LD L,B
        LD H,0
        ADD HL,HL       ;8 倍
        ADD HL,HL
        ADD HL,HL
        LD D,H
        LD E,L
        ADD HL,HL
        ADD HL,HL       ;32 倍
        LD A,(SCRMOD)
        OR A
        JR Z,SADR1
        LD DE,1800H
SADR1:  ADD HL,DE
        LD A,(MARG)
        ADD A,C
        LD E,A
        LD D,0
        ADD HL,DE
        POP DE
        RET
GADR:   LD H,B          ;SCREEN 2 の 8x8 の升: B*256+C*8
        LD A,C
        ADD A,A
        ADD A,A
        ADD A,A
        LD L,A
        RET
SPUT:   PUSH BC
        PUSH DE
        PUSH HL
        LD E,A
        LD BC,(CX)
        LD A,(SCRMOD)
        CP 2
        JR Z,SPUTG
        CALL SADR
        LD A,E
        CALL WRTVRM
SPUTX:  POP HL
        POP DE
        POP BC
        RET
SPUTG:  CALL GADR       ;SCREEN 2 では、その升に字の形を描く
        PUSH HL
        LD L,E
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD DE,CGFONT
        ADD HL,DE
        POP DE
        PUSH DE
        LD BC,8
        CALL LDIRVM
        POP HL
        LD DE,2000H
        ADD HL,DE
        LD BC,8
        CALL ATTR
        CALL FILVRM
        JR SPUTX
SGET:   LD A,(SCRMOD)
        CP 2
        LD A,32
        RET Z
        PUSH HL
        CALL SADR
        CALL RDVRM
        POP HL
        OR A
        RET NZ
        LD A,32
        RET
SCLR:   PUSH BC
        PUSH DE
        PUSH HL
        LD A,(SCRMOD)
        CP 2
        JR Z,SCLRG
        CALL SADR
        LD A,(SCW)
        SUB C
        LD C,A
        LD B,0
        LD A,32
        CALL FILVRM
        JR SPUTX
SCLRG:  CALL GADR
        LD A,32
        SUB C
        LD C,A
        LD B,0
        SLA C
        SLA C
        SLA C
        RL B
        LD A,C
        OR B
        JR NZ,SCLRG1
        INC B
SCLRG1: XOR A
        CALL FILVRM
        LD DE,2000H
        ADD HL,DE
        CALL ATTR
        CALL FILVRM
        JR SPUTX
SSCR:   PUSH BC
        PUSH DE
        PUSH HL
        LD A,(SCRMOD)
        CP 2            ;SCREEN 2 では上げない。下の行を消すだけ
        JR Z,SSCR2
        LD BC,0100H
SSCR1:  PUSH BC
        CALL SADR
        LD DE,LINB
        LD A,(SCW)
        LD C,A
        LD B,0
        CALL LDIRMV
        POP BC
        PUSH BC
        DEC B
        CALL SADR
        EX DE,HL
        LD HL,LINB
        LD A,(SCW)
        LD C,A
        LD B,0
        CALL LDIRVM
        POP BC
        INC B
        LD A,B
        CP 24
        JR NZ,SSCR1
SSCR2:  LD BC,1700H
        CALL SCLR
        JP SPUTX
SCUR:   LD A,1
        LD (CURON),A
        RET
SHIDE:  PUSH AF
        XOR A
        LD (CURON),A
        POP AF
        RET
POSIT:  DEC H
        DEC L
        LD A,H
        LD (CX),A
        LD A,L
        LD (CY),A
        RET
; ---- 点 ---- D=x E=y A=色
DOTW    EQU 256
DOTH    EQU 192
GCMAX   EQU 16
GCERA   EQU 255
GFAST   EQU 1
DOTPUT: LD C,A
        CALL MASK
        LD B,A
; D=x E=y の升に、B のビットだけ C の色で打つ
MPUT:   CALL GCHK
        INC C           ;GCERA なら背景の色
        JR NZ,MPUT0
        LD A,(BAKCLR)
        LD C,A
        INC C
MPUT0:  DEC C
        CALL DADR       ;HL=形の番地
        CALL RDVRM
        LD D,A          ;D=形
        PUSH HL
        LD A,H
        ADD A,20H
        LD H,A
        CALL RDVRM
        LD E,A          ;E=色
        RRCA
        RRCA
        RRCA
        RRCA
        AND 15
        CP C
        JR Z,MPUTS      ;文字の色と同じ → 1 に
        LD A,E
        AND 15
        CP C
        JR Z,MPUTC      ;背景の色と同じ → 0 に
        LD A,D          ;残りの点が全部 1 なら、背景の色を変えて 0 に
        OR B
        INC A
        JR NZ,MPUT1
        LD A,B
        INC A
        JR Z,MPUT1
        LD A,E
        AND 0F0H
        OR C
        LD E,A
MPUTC:  LD A,B
        CPL
        AND D
        JR MPUT2
MPUT1:  LD A,C          ;文字の色を変えて 1 に
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        LD C,A
        LD A,E
        AND 15
        OR C
        LD E,A
MPUTS:  LD A,D
        OR B
MPUT2:  LD D,A
        LD A,E
        CALL WRTVRM
        POP HL
        LD A,D
        JP WRTVRM
GCHK:   LD A,(SCRMOD)   ;SCREEN 2 でなければエラー
        CP 2
        RET Z
        JP FCERR
MASK:   LD A,D          ;80H を x の下 3 ビットだけ右へ
        AND 7
        LD B,A
        INC B
        LD A,1
MASK1:  RRCA
        DJNZ MASK1
        RET
DADR:   LD A,E          ;HL=(y の上 5 ビット)*32+(x の上 5 ビット)+y の下 3 ビット
        RRCA
        RRCA
        RRCA
        AND 1FH
        LD H,A
        LD A,D
        AND 0F8H
        LD L,A
        LD A,E
        AND 7
        OR L
        LD L,A
        RET
DOTGET: CALL GCHK
        CALL MASK
        LD B,A
        CALL DADR
        CALL RDVRM
        AND B
        LD B,A
        LD A,H
        ADD A,20H
        LD H,A
        CALL RDVRM
        INC B
        DEC B
        JR Z,DOTG1
        RRCA
        RRCA
        RRCA
        RRCA
DOTG1:  AND 15
        RET
GHLIN:  LD A,(GX1)      ;GX1～GX2 を 8 点ずつ
        LD D,A
GHLI1:  LD A,(GX2)
        SUB D           ;残り-1
        LD L,A
        LD A,D
        AND 7
        LD H,A
        LD A,7
        SUB H
        CP L
        JR C,GHLI2
        LD A,L          ;この升で終わり
GHLI2:  LD L,A          ;L=打つ数-1 H=始まりのビット
        LD A,80H
        INC L
        LD B,L
GHLI3:  SRA A
        DJNZ GHLI3
        ADD A,A         ;上から L ビットが 1
        BIT 3,L
        JR Z,GHLI4
        LD A,0FFH
GHLI4:  INC H
GHLI5:  DEC H
        JR Z,GHLI6
        SRL A
        JR GHLI5
GHLI6:  LD B,A
        LD A,(GCOL)
        LD C,A
        LD A,(GY1)
        LD E,A
        PUSH DE
        PUSH HL
        CALL MPUT
        POP HL
        POP DE
        LD A,D
        ADD A,L
        LD D,A
        RET C           ;右の端
        LD A,(GX2)
        CP D
        JR NC,GHLI1
        RET
; ---- 音 ----
WRTPSG: OUT (PSGA),A
        PUSH AF
        LD A,E
        OUT (PSGW),A
        POP AF
        RET
RDPSG:  OUT (PSGA),A
        IN A,(PSGR)
        RET
GICINI: PUSH AF
        PUSH DE
        LD E,0
        LD A,13
GICIN1: CALL WRTPSG
        DEC A
        JP P,GICIN1
        LD E,0B8H
        LD A,7
        CALL WRTPSG
        LD E,8FH        ;ジョイスティック 1
        LD A,15
        CALL WRTPSG
        POP DE
        POP AF
        RET
SBELL:  PUSH AF
        PUSH BC
        PUSH DE
        LD E,55H
        XOR A
        CALL WRTPSG
        LD E,A
        INC A
        CALL WRTPSG
        LD E,0BEH
        LD A,7
        CALL WRTPSG
        LD E,9
        INC A
        CALL WRTPSG
        LD BC,7000
SBELL1: DEC BC
        LD A,B
        OR C
        JR NZ,SBELL1
        LD E,A
        LD A,8
        CALL WRTPSG
        POP DE
        POP BC
        POP AF
        RET
; ---- キーとジョイスティック ----
MCHSNS: IN A,(KEYP)
        RET
CHSNS:  IN A,(0EFH)     ;打った文字があるか (取り出さない)
        OR A
        RET
MBREAK: IN A,(BRKP)
        OR A
        RET
BREAKX: IN A,(BRKP)
        OR A
        RET Z
        SCF
        RET
SNSMAT: PUSH BC
        LD C,A
        IN A,(PPIC)
        AND 0F0H
        OR C
        OUT (PPIC),A
        IN A,(PPIB)
        POP BC
        RET
GTSTCK: OR A            ;0 矢印キー 1・2 ジョイスティック → 0～8 (上から右まわり)
        JR Z,GTST1
        CALL JOY
        CPL
        AND 15
        LD HL,JOYTAB
        JR GTST2
GTST1:  LD A,8
        CALL SNSMAT
        CPL
        RRCA
        RRCA
        RRCA
        RRCA
        AND 15
        LD HL,KEYTAB
GTST2:  LD E,A
        LD D,0
        ADD HL,DE
        LD A,(HL)
        RET
JOYTAB: DB 0,1,5,0,7,8,6,7,3,2,4,3,0,1,5,0
KEYTAB: DB 0,7,1,8,5,6,0,7,3,0,2,1,4,5,3,0
JOY:    PUSH DE         ;A=1 か 2 番のスティック
        LD E,8FH
        DEC A
        JR Z,JOY1
        LD E,0CFH
JOY1:   LD A,15
        CALL WRTPSG
        LD A,14
        CALL RDPSG
        POP DE
        RET
GTTRIG: OR A            ;0 スペース 1～4 ボタン → 押されていれば FFH
        JR Z,GTTR1
        DEC A
        LD B,A
        AND 1
        INC A
        CALL JOY
        BIT 1,B
        JR Z,GTTR2
        RRCA
GTTR2:  AND 10H
        JR GTTR3
GTTR1:  LD A,8
        CALL SNSMAT
        AND 1
GTTR3:  SUB 1
        SBC A,A
        RET
MLPT:   OUT (LPTP),A
        RET
MINIT:  LD A,(SCW)
        LD (LINLEN),A
        RET
GRPRST: RET
MEMTOP: LD HL,0F37FH
        RET
MWIDTH: LD A,(LINLEN)
        LD C,A
        LD A,(SCRMOD)
        CP 2
        JP Z,FCERR
        PUSH HL
        LD HL,WID0
        LD B,40
        OR A
        JR Z,MWID1
        INC HL
        LD B,32
MWID1:  LD A,B
        CP C
        JP C,FCERR
        LD (HL),C
        LD A,(SCRMOD)
        CALL CHGMOD
        XOR A
        LD (TTYPOS),A
        POP HL
        RET
; 入力やエラーのときは文字の画面に戻す (どのレジスタも変えない)
MTEXT:  PUSH AF
        LD A,(SCRMOD)
        CP 2
        JR C,MTEXT1
        PUSH BC
        PUSH DE
        PUSH HL
        XOR A
        CALL CHGMOD
        LD A,(SCW)
        LD (LINLEN),A
        CALL SETCLM
        XOR A
        LD (TTYPOS),A
        POP HL
        POP DE
        POP BC
MTEXT1: POP AF
        RET
