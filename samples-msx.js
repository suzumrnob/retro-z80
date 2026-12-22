// MSX のサンプル
const SAMPLES_MSX=[
{name:'ハローワールド',file:'HELLO',src:`; ハローワールド：BIOS の CHPUT (00A2H) で 1 文字ずつ表示する
; モニターなら  G C000  で実行
CHPUT   EQU 00A2H
        ORG 0C000H
START:  LD HL,MSG
LOOP:   LD A,(HL)
        OR A            ;0 なら終わり
        RET Z
        CALL CHPUT
        INC HL
        JR LOOP
MSG:    DB 13,10,'HELLO, WORLD!  THIS IS A Z80.',13,10,0
        END START
`},
{name:'動くスプライト（ESC で終わり）',file:'SPRITE',src:`; 8 枚のスプライトを、垂直の合図 (HALT) に合わせて動かす
WRTVRM  EQU 004DH
LDIRVM  EQU 005CH
CHGMOD  EQU 005FH
BREAKX  EQU 00B7H
        ORG 0C000H
START:  LD A,1          ;SCREEN 1
        CALL CHGMOD
        LD HL,BALL      ;形
        LD DE,3800H
        LD BC,8
        CALL LDIRVM
        LD HL,INITD     ;X Y DX DY を 8 組
        LD DE,WORK
        LD BC,32
        LDIR
LOOP:   HALT            ;1/60 秒待つ
        LD IX,WORK
        LD HL,1B00H
        LD B,8
NEXT:   LD A,(IX+1)     ;Y
        ADD A,(IX+3)
        LD (IX+1),A
        CP 183
        JR C,YOK
        LD A,(IX+3)
        NEG
        LD (IX+3),A
        ADD A,(IX+1)
        LD (IX+1),A
YOK:    CALL WRTVRM
        INC HL
        LD A,(IX+0)     ;X
        ADD A,(IX+2)
        LD (IX+0),A
        CP 248
        JR C,XOK
        LD A,(IX+2)
        NEG
        LD (IX+2),A
        ADD A,(IX+0)
        LD (IX+0),A
XOK:    LD A,(IX+0)
        CALL WRTVRM
        INC HL
        XOR A
        CALL WRTVRM
        INC HL
        LD A,B          ;色
        ADD A,7
        CALL WRTVRM
        INC HL
        LD DE,4
        ADD IX,DE
        DJNZ NEXT
        CALL BREAKX
        JR NC,LOOP
        XOR A           ;文字の画面に戻す
        JP CHGMOD
BALL:   DB 3CH,7EH,0FFH,0FFH,0FFH,0FFH,7EH,3CH
INITD:  DB 20,30,1,1, 60,90,2,1, 100,20,1,2, 140,120,-1,1
        DB 180,60,-2,1, 220,150,1,-1, 40,140,3,2, 120,80,-1,-2
WORK:   DS 32
        END START
`},
{name:'カートリッジのゲーム（矢印で動かす）',file:'STARS.ROM',src:`; 落ちてくる星を受けるゲーム。4000H から始まり「AB」が付くとカートリッジになる
; C-BIOS の上で動く。5 つ落とすと終わり。スペースでもう一度
WRTVRM  EQU 004DH
LDIRVM  EQU 005CH
INIT32  EQU 006FH
WRTPSG  EQU 0093H
CHPUT   EQU 00A2H
POSIT   EQU 00C6H
GTSTCK  EQU 00D5H
GTTRIG  EQU 00D8H
CLRSPR  EQU 0069H
FORCLR  EQU 0F3E9H
ATR     EQU 1B00H
STX     EQU 0C000H      ;星 4 つ: X Y
MEX     EQU 0C010H
SCORE   EQU 0C011H      ;2 バイト
MISS    EQU 0C013H
SPEED   EQU 0C014H
SEED    EQU 0C015H
        ORG 4000H
        DB 'AB'
        DW START,0,0,0,0,0,0
START:  LD HL,010FH     ;白い字、黒い背景
        LD (FORCLR),HL
        LD A,1
        LD (FORCLR+2),A
        CALL INIT32
        LD A,37
        LD (SEED),A
AGAIN:  CALL CLRSPR
        LD HL,PAT
        LD DE,3800H
        LD BC,16
        CALL LDIRVM
        LD A,12         ;画面を消す
        CALL CHPUT
        LD HL,STX
        LD DE,STX+1
        LD BC,20
        LD (HL),0
        LDIR
        LD A,120
        LD (MEX),A
        LD A,1
        LD (SPEED),A
        LD B,4          ;星の始めの場所
        LD HL,STX
        LD C,0
INIS:   CALL RND
        LD (HL),A
        INC HL
        LD (HL),C
        INC HL
        LD A,C
        ADD A,40
        LD C,A
        DJNZ INIS
        CALL SHOW
MAIN:   EI
        HALT
        XOR A           ;自分を動かす
        CALL GTSTCK
        OR A
        JR NZ,GOT
        LD A,1
        CALL GTSTCK
GOT:    LD C,A
        LD A,(MEX)
        LD B,A
        LD A,C
        CP 3
        JR NZ,NOTR
        LD A,B
        CP 236
        JR NC,NOTR
        ADD A,4
        LD B,A
NOTR:   LD A,C
        CP 7
        JR NZ,NOTL
        LD A,B
        CP 8
        JR C,NOTL
        SUB 4
        LD B,A
NOTL:   LD A,B
        LD (MEX),A
        LD HL,ATR
        LD A,170
        CALL WRTVRM
        INC HL
        LD A,B
        CALL WRTVRM
        INC HL
        XOR A
        CALL WRTVRM
        INC HL
        LD A,7
        CALL WRTVRM
        LD DE,STX       ;星を動かす
        LD B,4
STAR:   PUSH BC
        INC DE
        LD A,(SPEED)
        LD C,A
        LD A,(DE)
        ADD A,C
        LD (DE),A
        CP 164
        JR C,DRAW
        CP 178
        JR NC,LOST
        DEC DE          ;受けたか: X の差が 13 未満
        LD A,(DE)
        INC DE
        LD C,A
        LD A,(MEX)
        SUB C
        JP P,ABS1
        NEG
ABS1:   CP 13
        JR NC,DRAW
        LD HL,(SCORE)
        INC HL
        LD (SCORE),HL
        LD A,L          ;8 個ごとに速く
        AND 7
        JR NZ,SND
        LD HL,SPEED
        INC (HL)
SND:    LD A,60
        CALL BEEP
        JR NEWST
LOST:   LD HL,MISS
        INC (HL)
        LD A,250
        CALL BEEP
NEWST:  XOR A
        LD (DE),A
        DEC DE
        CALL RND
        LD (DE),A
        INC DE
        CALL SHOW
DRAW:   POP BC
        PUSH BC
        LD A,B          ;面の番号 1～4
        ADD A,A
        ADD A,A
        LD L,A
        LD H,1BH
        LD A,(DE)
        CALL WRTVRM
        INC HL
        DEC DE
        LD A,(DE)
        INC DE
        CALL WRTVRM
        INC HL
        LD A,1
        CALL WRTVRM
        INC HL
        LD A,10
        CALL WRTVRM
        INC DE
        POP BC
        DJNZ STAR
        LD A,8          ;音を小さくしていく
        OUT (0A0H),A
        IN A,(0A2H)
        OR A
        JR Z,QUIET
        DEC A
        LD E,A
        LD A,8
        CALL WRTPSG
QUIET:  LD A,(MISS)
        CP 5
        JP C,MAIN
        LD HL,0B0CH     ;終わり
        CALL POSIT
        LD HL,OVER
        CALL PUTS
WAIT:   EI
        HALT
        XOR A
        CALL GTTRIG
        OR A
        JR Z,WAIT
        JP AGAIN
BEEP:   PUSH DE         ;A の高さで鳴らす
        LD E,A
        XOR A
        CALL WRTPSG
        LD E,0
        LD A,1
        CALL WRTPSG
        LD E,0BEH
        LD A,7
        CALL WRTPSG
        LD E,12
        LD A,8
        CALL WRTPSG
        POP DE
        RET
RND:    PUSH HL         ;8～231 の乱数
        LD A,(SEED)
        LD L,A
        ADD A,A
        ADD A,A
        ADD A,L
        ADD A,67
        LD (SEED),A
        LD L,A
        LD A,R
        XOR L
        CP 224
        JR C,RND1
        SUB 224
RND1:   ADD A,8
        POP HL
        RET
SHOW:   PUSH DE         ;得点と残り
        LD HL,0101H
        CALL POSIT
        LD HL,TSCORE
        CALL PUTS
        LD HL,(SCORE)
        LD DE,100
        CALL DIG
        LD DE,10
        CALL DIG
        LD DE,1
        CALL DIG
        LD HL,TMISS
        CALL PUTS
        LD A,(MISS)
        ADD A,'0'
        CALL CHPUT
        POP DE
        RET
DIG:    LD A,'0'-1
DIG1:   INC A
        OR A
        SBC HL,DE
        JR NC,DIG1
        ADD HL,DE
        JP CHPUT
PUTS:   LD A,(HL)
        INC HL
        OR A
        RET Z
        CALL CHPUT
        JR PUTS
TSCORE: DB 'STARS ',0
TMISS:  DB '   MISS ',0
OVER:   DB 'GAME OVER - SPACE',0
PAT:    DB 00H,00H,81H,81H,0C3H,0FFH,7EH,3CH
        DB 10H,10H,38H,0FEH,7CH,38H,6CH,44H
        DS 4800H-$,0FFH
        END
`}];
const BASIC_MSX=[
{name:'円と線（止める: ESC）',file:'CIRCLE',src:`10 COLOR 15,1,1:SCREEN 2
20 FOR I=0 TO 191 STEP 12
30 LINE(0,I)-(255,191-I),4+(I/12) MOD 4
40 NEXT
50 FOR R=10 TO 80 STEP 10
60 CIRCLE(128,96),R,R/10+7
70 NEXT
80 LINE(100,84)-(155,107),1,BF
90 LOCATE 13,14:COLOR 11:PRINT "ハロー!"
100 GOTO 100
`},
{name:'スプライト（矢印で動かす。止める: ESC）',file:'SPRITE',src:`10 SCREEN 1,1:COLOR 15,4,4
20 FOR I=1 TO 8:READ D:A$=A$+CHR$(D):NEXT
30 SPRITE$(0)=A$
40 DATA 60,126,219,255,255,219,102,60
50 X=120:Y=90
60 PRINT "やじるし キーで うごかす"
70 S=STICK(0)
80 IF S>=2 AND S<=4 THEN X=X+4
90 IF S>=6 THEN X=X-4
100 IF S=1 OR S=2 OR S=8 THEN Y=Y-4
110 IF S>=4 AND S<=6 THEN Y=Y+4
120 IF X<0 THEN X=0
130 IF X>240 THEN X=240
140 IF Y<0 THEN Y=0
150 IF Y>176 THEN Y=176
160 PUT SPRITE 0,(X,Y),10,0
170 IF STRIG(0) THEN BEEP
180 GOTO 70
`},
{name:'3 つの音の曲',file:'MUSIC',src:`10 PRINT "カエルの うた (りんしょう)"
20 A$="T120O4L4V11CDEFEDC2EFGAGFE2CRCRCRCRL8CCDDEEFFL4EDC2"
30 C$="T120O3L2V8CGCGCGCGCGCGCGCGCGCG"
40 B$="T120O4L4V9R1R1"+"CDEFEDC2EFGAGFE2CRCRCRCRL8CCDDEEFFL4EDC2"
50 PLAY A$,B$,C$
`},
{name:'サインの曲線（止める: ESC）',file:'SINE',src:`10 COLOR 15,1,1:SCREEN 2
20 LINE(0,96)-(255,96),14:LINE(128,0)-(128,191),14
30 FOR X=0 TO 255
40 PSET(X,96-80*SIN(X/255*6.2832*2)),10
50 PSET(X,96-80*COS(X/255*6.2832*2)),7
60 NEXT
70 GOTO 70
`},
{name:'数当てゲーム',file:'GUESS',src:`10 SCREEN 0:COLOR 15,4,4
20 PRINT "1から 100までの かずを あててください"
30 INPUT "すきな かず (たね)";S:RANDOMIZE S
40 N=INT(RND*100)+1:T=0
50 INPUT "いくつ";G:T=T+1
60 IF G<N THEN PRINT "もっと おおきい":GOTO 50
70 IF G>N THEN PRINT "もっと ちいさい":GOTO 50
80 PRINT "あたり!";T;"かい":PLAY "L8O5CEGO6C4"
`},
{name:'ファイルの読み書き',file:'FILE',src:`10 OPEN "SCORE" FOR OUTPUT AS #1
20 FOR I=1 TO 5:WRITE #1,"PLAYER"+STR$(I),I*100:NEXT
30 CLOSE #1
40 OPEN "SCORE" FOR INPUT AS #1
50 IF EOF(1) THEN CLOSE:END
60 INPUT #1,N$,S:PRINT N$;TAB(15);S
70 GOTO 50
`}];
