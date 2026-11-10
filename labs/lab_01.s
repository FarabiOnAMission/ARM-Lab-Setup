
.syntax unified
.cpu cortex-m3
.thumb

.section .text
.global Reset_Handler
.thumb_func

Reset_Handler:
    MOVS R0, #10
    MOVS R1, #20

    ADDS R2, R0, R1
    SUBS R3, R2, R0

stop:
    B stop
