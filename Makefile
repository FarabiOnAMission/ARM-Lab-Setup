CROSS_COMPILE ?= arm-none-eabi-
PYTHON ?= python3
QEMU ?= qemu-system-arm
LAB ?= hello
ADDR ?= 0x20000000

LABS := $(sort $(basename $(notdir $(wildcard labs/*.s))))

.PHONY: build run list all clean check-lab check test
.DELETE_ON_ERROR:
.PRECIOUS: build/%.o build/%.translated.s

build: check-lab build/$(LAB).elf

run: check-lab build/$(LAB).elf
	$(QEMU) -M mps2-an385 -cpu cortex-m3 -display none -serial null -monitor stdio -kernel "build/$(LAB).elf"

check-lab:
	@test -f "labs/$(LAB).s" || { echo "No labs/$(LAB).s. Available labs:"; printf '  %s\n' $(LABS); exit 1; }

list:
	@printf '%s\n' $(LABS)

# Build every lab and report which ones fail, without stopping at the first.
all:
	@mkdir -p build; failed=""; \
	for lab in $(LABS); do \
		if $(MAKE) --no-print-directory build LAB=$$lab >build/$$lab.log 2>&1; then \
			echo "ok    $$lab"; \
		else \
			echo "FAIL  $$lab (see build/$$lab.log)"; failed="$$failed $$lab"; \
		fi; \
	done; \
	test -z "$$failed"

clean:
	rm -rf build

# Run LAB in QEMU without a terminal and compare one RAM word with EXPECT.
# Example: make check LAB=hello EXPECT=0x0000001e (ADDR defaults to 0x20000000)
check: check-lab build/$(LAB).elf
	@test -n "$(EXPECT)" || { echo "Set EXPECT, e.g. make check LAB=$(LAB) EXPECT=0x0000001e"; exit 1; }
	@got=$$( (sleep 2; echo "xp /1wx $(ADDR)"; echo quit) \
		| $(QEMU) -M mps2-an385 -cpu cortex-m3 -display none -serial null -monitor stdio -kernel "build/$(LAB).elf" 2>&1 \
		| tr -d '\r' | sed -n 's/^[0-9a-f]*: \(0x[0-9a-f]*\).*/\1/p' | head -n 1); \
	if [ "$$got" = "$(EXPECT)" ]; then echo "PASS  $(LAB): $(ADDR) = $$got"; \
	else echo "FAIL  $(LAB): $(ADDR) = $${got:-nothing}, expected $(EXPECT)"; exit 1; fi

# Smoke test for the whole toolchain: translate, assemble, link and run hello.
test:
	@$(MAKE) --no-print-directory check LAB=hello ADDR=0x20000000 EXPECT=0x0000001e

build/%.o: labs/%.s tools/translate_lab.py
	mkdir -p build
	$(PYTHON) tools/translate_lab.py "$<" "build/$*.translated.s"
	if cmp -s "$<" "build/$*.translated.s"; then input="$<"; else input="build/$*.translated.s"; fi; \
	$(CROSS_COMPILE)as -mcpu=cortex-m3 -mthumb -mimplicit-it=thumb -g "$$input" -o "$@"

build/startup.o: startup.s
	mkdir -p build
	$(CROSS_COMPILE)as -mcpu=cortex-m3 -mthumb -g "$<" -o "$@"

build/%.elf: build/%.o build/startup.o linker.ld
	$(CROSS_COMPILE)ld --build-id=none -T linker.ld build/startup.o "$<" -o "$@"
