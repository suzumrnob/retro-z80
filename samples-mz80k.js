// MZ-80K のサンプル
const SAMPLES_MZ80K=[
{name:'ハローワールド',file:'HELLO',src:`; ハローワールド：0015H で DE から 13 (0DH) までを表示する
; 13 は終わりの印で、改行はしない。改行は 0006H
; モニターなら  G C000  で実行
NL      EQU 0006H
MSG     EQU 0015H
        ORG 0C000H
START:  LD DE,TEXT
        CALL MSG
        CALL NL         ;改行
        CALL 003EH      ;ベル
        RET
TEXT:   DB 'HELLO, WORLD!  THIS IS A Z80.',13
        END START
`},
{name:'画面の文字の表',file:'CHARS',src:`; 画面のメモリに 256 種類の文字を直接書く（1 行 16 文字）
VRAM    EQU 0D000H
        ORG 0C000H
START:  LD A,12         ;画面を消す
        CALL 0012H
        LD HL,VRAM+40*2+4
        LD DE,40-32
        LD C,0
ROW:    LD B,16
COL:    LD (HL),C
        INC C
        INC HL
        INC HL
        DJNZ COL
        ADD HL,DE
        LD A,C
        OR A
        JR NZ,ROW
        LD B,20
NL:     CALL 0006H
        DJNZ NL
        RET
        END START
`},
{name:'宇宙っぽい音（ESC で終わり）',file:'SPACE',src:`; 8253 に入れる数を変えながら音を出す
RATIO   EQU 11A1H
        ORG 0C000H
START:  LD HL,300
LOOP:   LD (RATIO),HL
        CALL 0044H      ;音を出す
        LD B,0
WAIT:   DJNZ WAIT
        LD DE,16
        ADD HL,DE
        LD A,H
        CP 12
        JR C,NEXT
        LD HL,300
NEXT:   CALL 001EH      ;BREAK なら Z
        JR NZ,LOOP
        JP 0047H        ;音を止めて戻る
        END START
`}];
const BASIC_MZ80K=[
{name:'カエルの歌',file:'KAERU',src:`10 REM カエル ノ ウタ
20 CLS:PRINT "カエルノ ウタ"
30 TEMPO 4
40 A$="C5D5E5F5E5D5C6R3"
50 B$="E5F5G5A5G5F5E6R3"
60 C$="C5R5C5R5C5R5C5R5"
70 D$="C3C3D3D3E3E3F3F3E5D5C6"
80 MUSIC A$:MUSIC B$:MUSIC C$:MUSIC D$
`},
{name:'サインの曲線',file:'SINE',src:`10 CLS
20 LINE(0,25)-(79,25)
30 FOR X=0 TO 79
40 SET(X,25-22*SIN(X/79*6.2832*2))
50 NEXT
60 LOCATE 1,1
`},
{name:'線の模様',file:'LINES',src:`10 CLS
20 FOR I=0 TO 48 STEP 6
30 LINE(0,I)-(I*1.6,49)
40 LINE(79,49-I)-(79-I*1.6,0)
50 NEXT
60 LINE(28,18)-(51,31),1,BF
70 LINE(30,20)-(49,29),0,BF
80 LOCATE 13,18:PRINT "MZ-80K"
90 LOCATE 1,1
`},
{name:'弾むボール（止める: ESC）',file:'BALL',src:`10 CLS:LINE(0,0)-(79,49),1,B
20 X=5:Y=9:A=1:B=1
30 P=X:Q=Y:X=X+A:Y=Y+B
40 IF X<2 OR X>77 THEN A=-A:SOUND 440,1
50 IF Y<2 OR Y>47 THEN B=-B:SOUND 660,1
60 RESET(P,Q):SET(X,Y)
70 GOTO 30
`},
{name:'数当てゲーム',file:'GUESS',src:`10 CLS:PRINT "1 カラ 100 マデノ カズヲ アテテ クダサイ"
20 INPUT "スキナ カズ (タネ)";S:RANDOMIZE S
30 N=INT(RND*100)+1:T=0
40 INPUT "イクツ";G:T=T+1
50 IF G<N THEN PRINT "モット オオキイ":GOTO 40
60 IF G>N THEN PRINT "モット チイサイ":GOTO 40
70 PRINT "アタリ!";T;"カイ":MUSIC "C1E1G1+C5"
`},
{name:'ファイルの読み書き',file:'FILE',src:`10 OPEN "SCORE" FOR OUTPUT AS #1
20 FOR I=1 TO 5:WRITE #1,"PLAYER"+STR$(I),I*100:NEXT
30 CLOSE #1
40 OPEN "SCORE" FOR INPUT AS #1
50 IF EOF(1) THEN CLOSE:END
60 INPUT #1,N$,S:PRINT N$;TAB(15);S
70 GOTO 50
`}];
