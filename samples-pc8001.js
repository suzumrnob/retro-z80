// PC-8001 のサンプル
const SAMPLES_PC8001=[
{name:'ハローワールド',file:'HELLO',src:`; ハローワールド：0257H で 1 文字ずつ表示する
; モニターなら  G C000  で実行
PUTC    EQU 0257H
        ORG 0C000H
START:  LD HL,MSG
LOOP:   LD A,(HL)
        OR A            ;0 なら終わり
        RET Z
        CALL PUTC
        INC HL
        JR LOOP
MSG:    DB 13,'HELLO, WORLD!  THIS IS A Z80.',13,0
        END START
`},
{name:'文字の表と色',file:'CHARS',src:`; 画面のメモリに 256 種類の文字と、行ごとの色を直接書く
VRAM    EQU 0F300H      ;1 行 120 バイト: 文字 80 と属性 20 組
        ORG 0C000H
START:  CALL 0260H      ;画面を消す
        LD HL,VRAM+120*2+8
        LD C,0          ;文字の番号
        LD D,8          ;8 行
ROW:    LD B,32
        PUSH HL
COL:    LD (HL),C
        INC C
        INC HL
        INC HL
        DJNZ COL
        POP HL
        PUSH HL
        LD BC,72        ;この行の属性 (桁 0 から D の色)
        ADD HL,BC
        LD (HL),0
        INC HL
        LD A,D
        DEC A
        RRCA            ;色はビット 7～5
        RRCA
        RRCA
        OR 08H
        CP 08H          ;黒は見えないので白に
        JR NZ,SET
        LD A,0E8H
SET:    LD (HL),A
        POP HL
        LD A,(COUNT)    ;文字の番号を戻す
        ADD A,32
        LD (COUNT),A
        LD C,A
        PUSH DE
        LD DE,240       ;2 行下へ
        ADD HL,DE
        POP DE
        DEC D
        JR NZ,ROW
        LD B,19         ;表の下までカーソルを送る
NL:     LD A,13
        CALL 0257H
        DJNZ NL
        RET
COUNT:  DB 0
        END START
`},
{name:'キーボードの行列（ESC で終わり）',file:'KEYS',src:`; ポート 0～9 を読んで、押されているキーのビットを表示する
VRAM    EQU 0F300H
        ORG 0C000H
START:  CALL 0260H
LOOP:   LD HL,VRAM+120*3+20
        LD C,0
ROW:    IN A,(C)
        LD E,A
        LD B,8
BIT8:   RL E
        LD A,'.'
        JR C,PUT        ;1 なら押されていない
        LD A,87H
PUT:    LD (HL),A
        INC HL
        INC HL
        DJNZ BIT8
        LD DE,240-16
        ADD HL,DE
        INC C
        LD A,C
        CP 10
        JR NZ,ROW
        IN A,(9)
        RLA             ;bit7 = ESC
        JR C,LOOP
        RET
        END START
`}];
const BASIC_PC8001=[
{name:'カタカナと色',file:'KANA',src:`10 REM カナト イロ
20 CLS
30 FOR C=1 TO 7
40 COLOR C
50 PRINT "コンニチハ PC-8001  ♠♥♦♣ ●○ 1979年9月"
60 PRINT
70 NEXT
80 COLOR 7
`},
{name:'線の模様',file:'LINES',src:`10 REM 160x100 DOTS, 8 COLORS
20 CLS
30 FOR I=0 TO 99 STEP 9
40 LINE(0,I)-(I*1.6,99),I/9 MOD 7+1
50 LINE(159,I)-(159-I*1.6,99),I/9 MOD 7+1
60 NEXT
70 LINE(50,10)-(110,40),6,B
80 LINE(56,14)-(104,36),2,BF
90 LOCATE 1,34:PRINT "グラフィック"
100 LOCATE 15,1
`},
{name:'サインの曲線',file:'SINE',src:`10 CLS
20 LINE(0,50)-(159,50),1
30 FOR X=0 TO 159
40 PSET(X,50-45*SIN(X/159*6.2832*2)),6
50 NEXT
60 LOCATE 1,1
`},
{name:'弾むボール（止める: ESC）',file:'BALL',src:`10 WIDTH 40,25:CLS
20 X=5:Y=5:A=1:B=1
30 P=X:Q=Y
40 X=X+A:Y=Y+B
50 IF X<2 OR X>38 THEN A=-A:BEEP 1:BEEP 0
60 IF Y<2 OR Y>23 THEN B=-B:BEEP 1:BEEP 0
70 COLOR (X+Y) MOD 7+1
80 LOCATE Q,P:PRINT " ";:LOCATE Y,X:PRINT "●";
90 FOR W=1 TO 40:NEXT
100 GOTO 30
`},
{name:'数当てゲーム',file:'GUESS',src:`10 WIDTH 80,25
20 PRINT "1 カラ 100 マデノ カズヲ アテテ クダサイ"
30 INPUT "スキナ カズ (タネ)";S:RANDOMIZE S
40 N=INT(RND*100)+1:T=0
50 INPUT "イクツ";G:T=T+1
60 IF G<N THEN PRINT "モット オオキイ":GOTO 50
70 IF G>N THEN PRINT "モット チイサイ":GOTO 50
80 COLOR 6:PRINT "アタリ!";T;"カイ":BEEP:COLOR 7
`},
{name:'ファイルの読み書き',file:'FILE',src:`10 OPEN "SCORE" FOR OUTPUT AS #1
20 FOR I=1 TO 5:WRITE #1,"PLAYER"+STR$(I),I*100:NEXT
30 CLOSE #1
40 OPEN "SCORE" FOR INPUT AS #1
50 IF EOF(1) THEN CLOSE:END
60 INPUT #1,N$,S:PRINT N$;TAB(15);S
70 GOTO 50
`}];
