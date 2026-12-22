// CP/M のサンプル。C の言語のものは BDS C 用
const BASIC_CPM=[
{name:'九九の表',file:'KUKU.BAS',src:`10 REM MULTIPLICATION TABLE
20 CLS
30 FOR Y=1 TO 9
40 COLOR Y MOD 7+1
50 FOR X=1 TO 9
60 PRINT USING "####";X*Y;
70 NEXT X:PRINT:PRINT
80 NEXT Y
90 COLOR 7
`},
{name:'線の模様',file:'LINES.BAS',src:`10 REM 160x100 DOTS, 8 COLORS
20 CLS
30 FOR I=0 TO 99 STEP 9
40 LINE(0,I)-(I*1.6,99),I/9 MOD 7+1
50 LINE(159,I)-(159-I*1.6,99),I/9 MOD 7+1
60 NEXT
70 LINE(50,10)-(110,40),6,B
80 LINE(56,14)-(104,36),2,BF
90 PSET(80,25),7
100 LOCATE 1,34:PRINT "PC-8001 STYLE"
110 LOCATE 24,1
`},
{name:'サインの曲線',file:'SINE.BAS',src:`10 CLS
20 LINE(0,50)-(159,50),1
30 FOR X=0 TO 159
40 Y=50-45*SIN(X/159*6.2832*2)
50 PSET(X,Y),6
60 PSET(X,50-45*COS(X/159*6.2832*2)),4
70 NEXT
80 LOCATE 24,1
`},
{name:'ファイルに書いて読む',file:'FILE.BAS',src:`10 REM SAVE DATA ON THE CP/M DISK
20 OPEN "SCORE.TXT" FOR OUTPUT AS #1
30 FOR I=1 TO 5
40 WRITE #1,"PLAYER"+STR$(I),INT(RND*1000)
50 NEXT:CLOSE #1
60 OPEN "SCORE.TXT" FOR INPUT AS #1
70 IF EOF(1) THEN CLOSE:PRINT "OK. TRY  TYPE SCORE.TXT  IN CP/M":END
80 INPUT #1,N$,S
90 PRINT N$;TAB(15);S
100 GOTO 70
`},
{name:'数当てゲーム',file:'GUESS.BAS',src:`10 RANDOMIZE PEEK(&H80)+VAL(RIGHT$(STR$(FRE(0)),2))
20 N=INT(RND*100)+1:T=0
30 PRINT "I HAVE A NUMBER FROM 1 TO 100."
40 INPUT "YOUR GUESS";G
50 T=T+1
60 IF G<N THEN PRINT "TOO SMALL.":GOTO 40
70 IF G>N THEN PRINT "TOO BIG.":GOTO 40
80 PRINT "RIGHT! YOU TOOK";T;"TRIES.":BEEP
`}];
const SAMPLES_CPM=[
{name:'ハローワールド',file:'HELLOZ.ASM',src:`; ハローワールド：BDOS の 9 番で文字を出す
; .COM は 0100H から始まり、RET で CP/M に戻る
BDOS    EQU 5
        ORG 0100H
        LD DE,MSG
        LD C,9          ;$ までを表示
        CALL BDOS
        RET
MSG:    DB 13,10,'HELLO, WORLD!  THIS IS A Z80.',13,10,'$'
        END
`},
{name:'色と点',file:'COLORS.ASM',src:`; 端末の制御：ESC [ 3n m で色、ESC P 色 x y で点
BDOS    EQU 5
        ORG 0100H
        LD E,1AH        ;画面を消す
        CALL PUT
        LD B,8          ;8 色の文字
        LD C,'0'
COL:    LD HL,ESC1
        CALL PUTS
        LD E,C
        CALL PUT
        LD HL,ESC2
        CALL PUTS
        INC C
        DJNZ COL
        LD D,8          ;斜めの線
DOT:    LD E,27
        CALL PUT
        LD E,'P'
        CALL PUT
        LD A,D
        RRCA
        RRCA
        RRCA
        AND 7
        OR 32+1         ;色
        LD E,A
        CALL PUT
        LD A,D
        ADD A,32
        LD E,A
        CALL PUT        ;x
        LD A,D
        ADD A,32
        LD E,A
        CALL PUT        ;y
        INC D
        LD A,D
        CP 96
        JR NZ,DOT
        RET
PUTS:   LD A,(HL)
        INC HL
        OR A
        RET Z
        LD E,A
        CALL PUT
        JR PUTS
PUT:    PUSH BC         ;E の文字を BIOS で表示（BDOS は 80H 以上を直す）
        PUSH DE
        PUSH HL
        LD C,E
        LD HL,(1)
        LD L,0CH        ;CONOUT
        LD DE,PUTR
        PUSH DE
        JP (HL)
PUTR:   POP HL
        POP DE
        POP BC
        RET
ESC1:   DB 27,'[3',0
ESC2:   DB 'mCOLOR  ',0
        END
`},
{name:'一覧の数を数える',file:'COUNT.ASM',src:`; BDOS の 17・18 番で、いまのドライブのファイルを数える
BDOS    EQU 5
        ORG 0100H
        LD HL,0
        LD (N),HL
        LD C,17         ;最初をさがす
LOOP:   LD DE,FCB
        CALL BDOS
        INC A
        JR Z,DONE       ;FFH なら終わり
        LD HL,(N)
        INC HL
        LD (N),HL
        LD C,18         ;次をさがす
        JR LOOP
DONE:   LD HL,(N)       ;10 進で表示
        LD DE,100
        CALL DIG
        LD DE,10
        CALL DIG
        LD DE,1
        CALL DIG
        LD DE,MSG
        LD C,9
        CALL BDOS
        RET
DIG:    LD B,'0'-1
DIG1:   INC B
        OR A
        SBC HL,DE
        JR NC,DIG1
        ADD HL,DE
        PUSH HL
        LD E,B
        LD C,2
        CALL BDOS
        POP HL
        RET
MSG:    DB ' FILES',13,10,'$'
N:      DW 0
FCB:    DB 0,'???????????',0
        DS 24
        END
`}];
const PLM_CPM=[
{name:'ハローワールド',file:'PHELLO.PLM',src:`/* PHELLO.PLM: HELLO WORLD FOR CP/M, WRITTEN IN PL/M-80.
   COMPILE:  PLM80 PHELLO      (MAKES PHELLO.COM)
   RUN:      PHELLO */
DECLARE CR LITERALLY '0DH', LF LITERALLY '0AH';

/* CP/M BDOS CALLS: MON1 (NO VALUE), MON2 (BYTE VALUE), MON3 (ADDRESS VALUE) */
MON1: PROCEDURE (F, A) EXTERNAL;
	DECLARE F BYTE, A ADDRESS;
END MON1;

DECLARE I BYTE;

CALL MON1(9, .('HELLO FROM PL/M-80 ON CP/M 2.2!', CR, LF, '$'));
DO I = 1 TO 5;
	CALL MON1(2, '0' + I);
	CALL MON1(2, ' ');
END;
CALL MON1(9, .(CR, LF, '$'));
`},
{name:'行と語を数える（WCOUNT ファイル名）',file:'WCOUNT.PLM',args:'HELLO.ASM',src:`/* WCOUNT.PLM: COUNT LINES, WORDS AND CHARACTERS OF A TEXT FILE.
   CP/M SAMPLE IN PL/M-80 (READS THE FILE NAMED ON THE COMMAND LINE).
   COMPILE:  PLM80 WCOUNT
   RUN:      WCOUNT HELLO.ASM */
DECLARE CR LITERALLY '0DH', LF LITERALLY '0AH', TRUE LITERALLY '0FFH', FALSE LITERALLY '0';

MON1: PROCEDURE (F, A) EXTERNAL;
	DECLARE F BYTE, A ADDRESS;
END MON1;
MON2: PROCEDURE (F, A) BYTE EXTERNAL;
	DECLARE F BYTE, A ADDRESS;
END MON2;

/* THE CCP PUTS THE FIRST FILE NAME INTO THE DEFAULT FCB AT 005CH */
DECLARE FCB(33) BYTE AT (5CH), BUF(128) BYTE AT (80H);
DECLARE (LINES, WORDS, CHARS) ADDRESS, (INWORD, C, K, DONE) BYTE;

PUTS: PROCEDURE (P);
	DECLARE P ADDRESS;
	CALL MON1(9, P);
END PUTS;

PUTNUM: PROCEDURE (N);
	DECLARE N ADDRESS, D(6) BYTE, I BYTE;
	I = 5;
	D(5) = '$';
	DO WHILE I > 0;
		I = I - 1;
		D(I) = '0' + N MOD 10;
		N = N / 10;
		IF N = 0 THEN
		DO;
			CALL PUTS(.D(I));
			RETURN;
		END;
	END;
	CALL PUTS(.D(0));
END PUTNUM;

IF FCB(1) = ' ' THEN
DO;
	CALL PUTS(.('USAGE: WCOUNT FILE.TYP', CR, LF, '$'));
	GO TO FIN;
END;
FCB(32) = 0;
IF MON2(15, .FCB) = 0FFH THEN
DO;
	CALL PUTS(.('NO FILE', CR, LF, '$'));
	GO TO FIN;
END;
LINES = 0;
WORDS = 0;
CHARS = 0;
INWORD = FALSE;
DONE = FALSE;
DO WHILE NOT DONE;
	CALL MON1(26, 80H);
	IF MON2(20, .FCB) <> 0 THEN DONE = TRUE;
	ELSE
	DO K = 0 TO 127;
		C = BUF(K);
		IF C = 1AH THEN DONE = TRUE;
		IF NOT DONE THEN
		DO;
			CHARS = CHARS + 1;
			IF C = LF THEN LINES = LINES + 1;
			IF C = ' ' OR C = CR OR C = LF OR C = 9 THEN INWORD = FALSE;
			ELSE IF NOT INWORD THEN
			DO;
				INWORD = TRUE;
				WORDS = WORDS + 1;
			END;
		END;
	END;
END;
CALL PUTNUM(LINES);
CALL PUTS(.(' LINES  $'));
CALL PUTNUM(WORDS);
CALL PUTS(.(' WORDS  $'));
CALL PUTNUM(CHARS);
CALL PUTS(.(' CHARACTERS', CR, LF, '$'));
FIN: ;
`},
{name:'素数（エラトステネスのふるい）',file:'PRIMES.PLM',src:`/* PRIMES.PLM: PRIME NUMBERS BELOW 1000 */
MON1: PROCEDURE (F, A) EXTERNAL;
	DECLARE F BYTE, A ADDRESS;
END MON1;

DECLARE FLAG(1000) BYTE, (I, K, COUNT) ADDRESS;

PUTNUM: PROCEDURE (N);
	DECLARE N ADDRESS, D(7) BYTE, I BYTE;
	DO I = 0 TO 5;
		D(I) = ' ';
	END;
	D(6) = '$';
	I = 5;
	D(5) = '0' + N MOD 10;
	DO WHILE (N := N / 10) > 0;
		I = I - 1;
		D(I) = '0' + N MOD 10;
	END;
	CALL MON1(9, .D);
END PUTNUM;

DO I = 0 TO 999;
	FLAG(I) = 1;
END;
COUNT = 0;
DO I = 2 TO 999;
	IF FLAG(I) THEN
	DO;
		CALL PUTNUM(I);
		COUNT = COUNT + 1;
		K = I + I;
		DO WHILE K < 1000;
			FLAG(K) = 0;
			K = K + I;
		END;
	END;
END;
CALL MON1(9, .(0DH, 0AH, 'COUNT =$'));
CALL PUTNUM(COUNT);
CALL MON1(9, .(0DH, 0AH, '$'));
`}];
const C_CPM=[
{name:"ハローワールド",file:'HELLO.C',src:`/* HELLO.C : first program in BDS C
   CC HELLO, CLINK HELLO, then HELLO to run */
#include <stdio.h>

main()
{
	int i;

	printf("HELLO, WORLD FROM BDS C ON CP/M!\\n");
	for (i = 1; i <= 5; i++)
		printf("%d x %d = %d\\n", i, i, i * i);
}
`},
{name:"フィボナッチ数列",file:'FIB.C',src:`/* FIB.C : Fibonacci numbers (unsigned, up to 65535) */
#include <stdio.h>

main()
{
	unsigned a, b, c;
	int n;

	a = 0;
	b = 1;
	for (n = 1; n <= 24; n++) {
		printf("F(%d) = %u\\n", n, b);
		c = a + b;
		a = b;
		b = c;
	}
}
`},
{name:"バブルソート",file:'SORT.C',src:`/* SORT.C : bubble sort of 20 pseudo-random numbers */
#include <stdio.h>

#define N 20

int data[N];
unsigned seed;

int rnd()		/* simple linear congruential random number, 0..999 */
{
	seed = seed * 25173 + 13849;
	return (seed >> 4) % 1000;
}

show(title)
char *title;
{
	int i;

	printf("%s:", title);
	for (i = 0; i < N; i++)
		printf(" %d", data[i]);
	printf("\\n");
}

main()
{
	int i, j, t;

	seed = 1979;
	for (i = 0; i < N; i++)
		data[i] = rnd();
	show("BEFORE");
	for (i = 0; i < N - 1; i++)
		for (j = 0; j < N - 1 - i; j++)
			if (data[j] > data[j + 1]) {
				t = data[j];
				data[j] = data[j + 1];
				data[j + 1] = t;
			}
	show("AFTER ");
}
`},
{name:"ハノイの塔・再帰",file:'HANOI.C',src:`/* HANOI.C : towers of Hanoi (recursion example) */
#include <stdio.h>

int moves;

hanoi(n, from, to, via)
int n;
char from, to, via;
{
	if (n == 0)
		return;
	hanoi(n - 1, from, via, to);
	moves++;
	printf("MOVE DISK %d FROM %c TO %c\\n", n, from, to);
	hanoi(n - 1, via, to, from);
}

main()
{
	moves = 0;
	hanoi(4, 'A', 'C', 'B');
	printf("%d MOVES.\\n", moves);
}
`},
{name:"エラトステネスのふるい",file:'SIEVE.C',src:`/*  sieve.c */

/* Eratosthenes Sieve Prime Number Program in C from Byte Jan 1983
   to compare the speed. */

#include <stdio.h>

#define TRUE 1
#define FALSE 0
#define SIZE 8190

char flags[SIZE+1];

int main()
        {
        int i,k;
        int prime,count,iter;

        for (iter = 1; iter <= 10; iter++) {    /* do program 10 times */
                count = 0;                      /* initialize prime counter */
                for (i = 0; i <= SIZE; i++)     /* set all flags true */
                        flags[i] = TRUE;
                for (i = 0; i <= SIZE; i++) {
                        if (flags[i]) {         /* found a prime */
                                prime = i + i + 3;      /* twice index + 3 */
                                for (k = i + prime; k <= SIZE; k += prime)
                                        flags[k] = FALSE;       /* kill all multiples */
                                count++;                /* primes found */
                                }
                        }
                }
        printf("%d primes.\\n",count);           /*primes found in 10th pass */
        return 0;
        }
`}];
