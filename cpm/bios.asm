; ============================================================
; CP/M 2.2 の BIOS（オリジナル、Z80）。61K システム
; CCP D800H  BDOS E006H  BIOS EE00H  モニターの ROM F800H
; A: B: は 1MB、C: D: E: は 20MB のハードディスクを 8+8+4MB に分けたもの
; ============================================================
CCP     EQU 0D800H
BDOS    EQU 0E006H
NSYS    EQU 44          ;CCP+BDOS のレコード数 (5.5KB)
CONS    EQU 00H         ;打たれていれば FFH
COND    EQU 01H         ;文字 (読み: なければ 0)
LSTP    EQU 02H         ;プリンタ
PUNP    EQU 03H         ;紙テープ
DSKDRV  EQU 0E0H        ;ディスク装置
DSKTRL  EQU 0E1H
DSKTRH  EQU 0E2H
DSKSEC  EQU 0E3H
DMAL    EQU 0E5H
DMAH    EQU 0E6H
DSKCMD  EQU 0E7H        ;書: 1 読む 2 書く   読: 0 なら成功
CDISK   EQU 0004H
        ORG 0EE00H
        JP BOOT
WBOOTE: JP WBOOT
        JP CONST
        JP CONIN
        JP CONOUT
        JP LIST
        JP PUNCH
        JP READER
        JP HOME
        JP SELDSK
        JP SETTRK
        JP SETSEC
        JP SETDMA
        JP READ
        JP WRITE
        JP LISTST
        JP SECTRN
; ドライブごとの表
DPBASE: DW 0,0,0,0,DIRBUF,DPB1M,CSV,ALVA
        DW 0,0,0,0,DIRBUF,DPB1M,CSV,ALVB
        DW 0,0,0,0,DIRBUF,DPBC,CSV,ALVC
        DW 0,0,0,0,DIRBUF,DPBD,CSV,ALVD
        DW 0,0,0,0,DIRBUF,DPBE,CSV,ALVE
; 1 トラック 128 レコード (16KB)
DPB1M:  DW 128
        DB 4,15,0       ;2KB ブロック
        DW 511,255
        DB 0F0H,0
        DW 0,0
DPBC:   DW 128          ;C: は最初の 2 トラックがシステム
        DB 5,31,1       ;4KB ブロック
        DW 2039,1023
        DB 0FFH,0
        DW 0,2
DPBD:   DW 128
        DB 5,31,1
        DW 2047,1023
        DB 0FFH,0
        DW 0,0
DPBE:   DW 128
        DB 5,31,1
        DW 1023,1023
        DB 0FFH,0
        DW 0,0
SIGNON: DB 13,10,"61K CP/M 2.2  (RETRO-Z80)",13,10
        DB "A: B: 1MB   C: D: E: 8+8+4MB",13,10,0
;
BOOT:   LD SP,0080H
        LD HL,SIGNON
BOOT1:  LD A,(HL)
        OR A
        JR Z,BOOT2
        LD C,A
        CALL CONOUT
        INC HL
        JR BOOT1
BOOT2:  XOR A
        LD (0003H),A
        LD A,2          ;C: から始める
        LD (CDISK),A
        JR GOCPM
;
WBOOT:  LD SP,0080H     ;CCP と BDOS を C: のトラック 0 から読み直す
        LD A,2
        OUT (DSKDRV),A
        XOR A
        OUT (DSKTRL),A
        OUT (DSKTRH),A
        LD HL,CCP
        LD BC,NSYS*256+1 ;B=数 C=レコード番号 (0 は起動用)
WB1:    LD A,C
        OUT (DSKSEC),A
        LD A,L
        OUT (DMAL),A
        LD A,H
        OUT (DMAH),A
        LD A,1
        OUT (DSKCMD),A
        IN A,(DSKCMD)
        OR A
        JR NZ,WBOOT
        LD DE,128
        ADD HL,DE
        INC C
        DJNZ WB1
GOCPM:  LD A,0C3H       ;0000H: JP WBOOT  0005H: JP BDOS
        LD (0000H),A
        LD HL,WBOOTE
        LD (0001H),HL
        LD (0005H),A
        LD HL,BDOS
        LD (0006H),HL
        LD (0030H),A    ;モニターのブレークポイント (RST 30H)
        LD HL,(0F804H)
        LD (0031H),HL
        LD BC,0080H
        CALL SETDMA
        LD A,(CDISK)
        LD C,A
        JP CCP
;
CONST:  IN A,(CONS)
        RET
CONIN:  IN A,(COND)
        OR A
        JR Z,CONIN
        AND 7FH
        RET
CONOUT: LD A,C
        OUT (COND),A
        RET
LIST:   LD A,C
        OUT (LSTP),A
        RET
PUNCH:  LD A,C
        OUT (PUNP),A
        RET
READER: LD A,1AH        ;紙テープはいつも終わり
        RET
LISTST: LD A,0FFH
        RET
;
HOME:   LD BC,0
SETTRK: LD (TRACK),BC
        RET
SETSEC: LD A,C
        LD (SECTOR),A
        RET
SETDMA: LD (DMAAD),BC
        RET
SECTRN: LD H,B
        LD L,C
        RET
SELDSK: LD HL,0
        LD A,C
        CP 5
        RET NC
        LD (DISKNO),A
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD DE,DPBASE
        ADD HL,DE
        RET
READ:   LD A,1
        JR DISKIO
WRITE:  LD A,2
DISKIO: PUSH AF
        LD A,(DISKNO)
        OUT (DSKDRV),A
        LD HL,(TRACK)
        LD A,L
        OUT (DSKTRL),A
        LD A,H
        OUT (DSKTRH),A
        LD A,(SECTOR)
        OUT (DSKSEC),A
        LD HL,(DMAAD)
        LD A,L
        OUT (DMAL),A
        LD A,H
        OUT (DMAH),A
        POP AF
        OUT (DSKCMD),A
        IN A,(DSKCMD)
        RET
;
DISKNO: DB 0
SECTOR: DB 0
TRACK:  DW 0
DMAAD:  DW 0080H
BIOSEND:
; 作業領域 (ディスクからは読まない)
DIRBUF: DS 128
CSV:    DS 1
ALVA:   DS 64
ALVB:   DS 64
ALVC:   DS 255
ALVD:   DS 256
ALVE:   DS 128
BIOSTOP:
        END
