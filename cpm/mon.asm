; MON.COM: CP/M からモニターへ。B にはいまのプログラムが残る
MONPC   EQU 0F800H
        ORG 0100H
        LD A,3          ;「モニターで起動」と伝えて ROM へ
        OUT (0FBH),A
        JP MONPC
        END
