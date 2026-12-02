
ENTRY(Boot_Handler)

MEMORY
{
    CODE (rx)  : ORIGIN = 0x00000000, LENGTH = 4M
    RAM  (rwx) : ORIGIN = 0x20000000, LENGTH = 4M
}

SECTIONS
{
    .isr_vector :
    {
        KEEP(*(.isr_vector))
    } > CODE

    .text :
    {
        *(.text*)
        *(.rodata*)
    } > CODE

    .data :
    {
        __data_start = .;
        *(.data*)
        __data_end = .;
    } > RAM AT > CODE

    __data_load = LOADADDR(.data);

    .bss (NOLOAD) :
    {
        __bss_start = .;
        *(.bss*)
        *(COMMON)
        __bss_end = .;
    } > RAM
}
