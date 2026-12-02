; Setup check: adds two constants and stores the sum in RAM.
; Run it with ./lab.sh run hello, then type  xp /1wx 0x20000000
; Expected: 0x0000001e (10 + 20 = 30). ./lab.sh test checks this for you.

        AREA myConst, DATA, READONLY
X       DCD 10
Y       DCD 20

        AREA myVar, DATA, READWRITE
SUM     SPACE 4

        AREA hello, CODE, READONLY
        ENTRY
main
        LDR r0, =X
        LDR r1, [r0]
        LDR r0, =Y
        LDR r2, [r0]
        ADD r3, r1, r2
        LDR r0, =SUM
        STR r3, [r0]
stop    B stop
        END
