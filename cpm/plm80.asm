; PLM80.COM: このエミュレータに入っている PL/M-80 コンパイラーを呼ぶ
;   PLM80 [D:]FILE[.PLM]  →  FILE.COM
        ORG 0100H
        LD A,1
        OUT (0E4H),A    ;装置がコンパイルして、結果の文を 0400H に置く
        LD DE,0400H
        LD C,9
        CALL 0005H
        JP 0000H
        END
