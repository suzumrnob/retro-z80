; C: のトラック 0 レコード 0。ROM が 0080H に読み込んで飛ぶ
; レコード 1～NREC (CCP+BDOS+BIOS) を D800H から読み込んで BIOS を始める
NREC    EQU 0           ;ディスクに書くときに決まる
        ORG 0080H
        LD SP,0080H
        LD A,2
        OUT (0E0H),A
        XOR A
        OUT (0E1H),A
        OUT (0E2H),A
        LD HL,0D800H
        LD BC,NREC*256+1
LD1:    LD A,C
        OUT (0E3H),A
        LD A,L
        OUT (0E5H),A
        LD A,H
        OUT (0E6H),A
        LD A,1
        OUT (0E7H),A
        IN A,(0E7H)
        OR A
        JP NZ,0F800H
        LD DE,128
        ADD HL,DE
        INC C
        DJNZ LD1
        JP 0EE00H
        END
