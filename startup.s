
.syntax unified
.cpu cortex-m3
.thumb

.section .isr_vector, "a", %progbits
.word 0x20010000
.word Boot_Handler

.section .text.boot, "ax", %progbits
.global Boot_Handler
.thumb_func
Boot_Handler:
    ldr r0, =__data_load
    ldr r1, =__data_start
    ldr r2, =__data_end
1:
    cmp r1, r2
    bhs 2f
    ldrb r3, [r0], #1
    strb r3, [r1], #1
    b 1b

2:
    ldr r1, =__bss_start
    ldr r2, =__bss_end
    movs r3, #0
3:
    cmp r1, r2
    bhs 4f
    strb r3, [r1], #1
    b 3b
4:
    b Reset_Handler
