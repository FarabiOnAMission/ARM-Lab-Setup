CROSS_COMPILE ?= arm-none-eabi-
PYTHON ?= python3
QEMU ?= qemu-system-arm
LAB ?= lab_02

LABS := $(sort $(basename $(notdir $(wildcard labs/*.s))))

.PHONY: build run list all clean check-lab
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
