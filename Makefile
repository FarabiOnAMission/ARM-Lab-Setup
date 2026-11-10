CROSS_COMPILE ?= arm-none-eabi-
QEMU ?= qemu-system-arm
LAB ?= lab_01

.PHONY: build run
.DELETE_ON_ERROR:

build: build/$(LAB).elf

run: build/$(LAB).elf
	$(QEMU) -M mps2-an385 -cpu cortex-m3 -display none -serial null -monitor stdio -kernel "$<"

build/%.o: labs/%.s
	mkdir -p build
	$(CROSS_COMPILE)as -mcpu=cortex-m3 -mthumb -g "$<" -o "$@"

build/startup.o: startup.s
	mkdir -p build
	$(CROSS_COMPILE)as -mcpu=cortex-m3 -mthumb -g "$<" -o "$@"

build/%.elf: build/%.o build/startup.o linker.ld
	$(CROSS_COMPILE)ld --build-id=none -T linker.ld build/startup.o "$<" -o "$@"
