// TRS-80 のサンプル
const SAMPLES_TRS80=[
{name:'ハローワールド',file:'HELLO',src:`; ハローワールド：0033H で 1 文字ずつ表示する
; モニターなら  G C000  で実行
DSPCHR  EQU 0033H
        ORG 0C000H
START:  LD HL,MSG
LOOP:   LD A,(HL)
        OR A            ;0 なら終わり
        RET Z
        CALL DSPCHR
        INC HL
        JR LOOP
MSG:    DB 13,'HELLO, WORLD!  THIS IS A Z80.',13,0
        END START
`},
{name:'文字と図形の表',file:'CHARS',src:`; 画面のメモリに 256 種類の文字を直接書く
VRAM    EQU 3C00H
        ORG 0C000H
START:  CALL 01C9H      ;画面を消す
        LD HL,VRAM
        LD C,0          ;文字の番号
ROW:    LD B,32         ;1 行に 32 種類、1 文字おき
COL:    LD (HL),C
        INC HL
        INC HL
        INC C
        DJNZ COL
        LD DE,64        ;1 行あける
        ADD HL,DE
        LD A,C
        OR A
        JR NZ,ROW
        CALL 0049H      ;キーを待つ
        JP 01C9H
        END START
`},
{name:'流れる模様（ESC で終わり）',file:'WAVE',src:`; 図形文字を毎回ずらして、画面全体を動かす
VRAM    EQU 3C00H
        ORG 0C000H
START:  LD C,0          ;ずらす量
FRAME:  LD HL,VRAM
        LD D,0          ;行
YLOOP:  LD E,0          ;桁
XLOOP:  LD A,E          ;(桁+行*2+ずれ) を図形文字に
        ADD A,D
        ADD A,D
        ADD A,C
        AND 0FH
        PUSH HL
        LD HL,TABLE
        ADD A,L
        LD L,A
        LD A,(HL)
        POP HL
        LD (HL),A
        INC HL
        INC E
        BIT 6,E
        JR Z,XLOOP
        INC D
        BIT 4,D
        JR Z,YLOOP
        INC C
        LD A,(3840H)    ;キーの行列: BREAK は 3840H のビット 2
        AND 4
        JR Z,FRAME
        JP 01C9H
        ORG 0C080H      ;下位の番地だけ足せるように場所をそろえる
TABLE:  DB 128,128,144,176,180,188,189,191,191,191,190,188,180,176,144,128
        END START
`}];
const BASIC_TRS80=[
{name:'九九の表',file:'KUKU',src:`10 REM *** KUKU ***
20 CLS
30 FOR I=1 TO 9
40 FOR J=1 TO 9
50 PRINT USING "####";I*J;
60 NEXT J:PRINT
70 NEXT I
`},
{name:'サイン曲線',file:'SINE',src:`10 REM *** SINE CURVE ***
20 CLS
30 FOR X=0 TO 127:SET(X,23):NEXT
40 FOR Y=0 TO 47:SET(63,Y):NEXT
50 FOR X=0 TO 127
60 Y=23-20*SIN((X-63)/127*4*3.14159)
70 SET(X,Y)
80 NEXT
90 PRINT@0,"Y=SIN(X)";
100 IF INKEY$="" THEN 100
110 CLS
`},
{name:'はねる玉と音',file:'BALL',src:`10 REM *** BOUNCING BALL ***  ESC TO STOP
20 DEFINT A-Z:CLS
30 FOR X=0 TO 127:SET(X,0):SET(X,47):NEXT
40 FOR Y=0 TO 47:SET(0,Y):SET(127,Y):NEXT
50 X=20:Y=10:DX=2:DY=1
60 SET(X,Y):SET(X+1,Y)
70 RESET(X,Y):RESET(X+1,Y)
80 X=X+DX:Y=Y+DY
90 IF X<3 OR X>123 THEN DX=-DX:SOUND 800,1
100 IF Y<2 OR Y>45 THEN DY=-DY:SOUND 500,1
110 GOTO 60
`},
{name:'シェルピンスキーの三角形',file:'SIERP',src:`10 REM *** SIERPINSKI ***
20 DEFINT A-Z:CLS
30 AX=63:AY=0:BX=0:BY=47:CX=127:CY=47
40 X=63:Y=20
50 FOR N=1 TO 3000
60 ON INT(RND*3)+1 GOTO 70,80,90
70 X=(X+AX)\\2:Y=(Y+AY)\\2:GOTO 100
80 X=(X+BX)\\2:Y=(Y+BY)\\2:GOTO 100
90 X=(X+CX)\\2:Y=(Y+CY)\\2
100 IF N>10 THEN SET(X,Y)
110 NEXT
`},
{name:'数当てゲーム',file:'GUESS',src:`10 REM *** NUMBER GUESSING ***
20 CLS:RANDOMIZE PEEK(&H4020)+ASC(CHR$(RND*200+20))
30 N=INT(RND*100)+1:C=0
40 PRINT "I AM THINKING OF A NUMBER FROM 1 TO 100."
50 INPUT "YOUR GUESS";G:C=C+1
60 IF G<N THEN PRINT "TOO SMALL":GOTO 50
70 IF G>N THEN PRINT "TOO BIG":GOTO 50
80 PRINT "RIGHT! YOU TOOK";C;"TURNS."
90 SOUND 523,8:SOUND 659,8:SOUND 784,16
100 LINE INPUT "PLAY AGAIN (Y/N)? ";A$
110 IF A$="Y" OR A$="y" THEN 30
`},
{name:'音階とメロディー',file:'MUSIC',src:`10 REM *** TWINKLE, TWINKLE (TRADITIONAL) ***
20 FOR I=1 TO 14
30 READ F,L:SOUND F,L
40 FOR W=1 TO 60:NEXT W
50 NEXT I
60 DATA 262,16,262,16,392,16,392,16,440,16,440,16,392,32
70 DATA 349,16,349,16,330,16,330,16,294,16,294,16,262,32
`},
{name:'ファイルの読み書き',file:'FILE',src:`10 REM *** SEQUENTIAL FILE ***
20 OPEN "D1:FRUIT" FOR OUTPUT AS #1
30 FOR I=1 TO 4:READ N$,P
40 WRITE #1,N$,P:NEXT
50 CLOSE #1
60 OPEN "D1:FRUIT" FOR INPUT AS #1
70 IF EOF(1) THEN 100
80 INPUT #1,N$,P:T=T+P
90 PRINT N$;TAB(12);USING "$##.##";P:GOTO 70
100 CLOSE #1:PRINT "TOTAL";TAB(12);USING "$##.##";T
110 DATA APPLE,1.25,BANANA,.6,CHERRY,3.5,DURIAN,12
`}];

