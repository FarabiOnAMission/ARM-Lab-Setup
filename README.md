# ARM Lab

Bare-metal Thumb assembly exercises for the ARM Cortex-M3. The labs run in QEMU on the emulated MPS2 AN385 board.

## Run after cloning

With Docker running and Docker Compose installed, open a terminal in the cloned folder and run:

```sh
docker compose run --build --rm lab
```

This installs the ARM assembler, linker and QEMU inside a container, builds the default lab and starts the emulator. The first run downloads the dependencies.

At the `(qemu)` prompt, enter `info registers`. Lab 01 adds 10 and 20, subtracts 10 from the sum and then loops. Expect `R02=0000001e` (30) and `R03=00000014` (20). Enter `quit` to exit.

## Run with local tools

With Make, GNU Arm Embedded binutils and `qemu-system-arm` on your PATH, run `make run`. Run `make build` to assemble and link without opening QEMU. The ELF lands in `build/`.

Each exercise is a `.s` file in `labs/` with a `Reset_Handler`. Select one by passing its filename without the extension, for example `make run LAB=lab_01`. With Docker, use `docker compose run --build --rm lab make run LAB=lab_01`.

## Debug in VS Code

Install the Cortex-Debug extension and put `arm-none-eabi-gdb` and the local build tools on VS Code's PATH. Open a lab source file and choose **Debug Active ARM Lab**. VS Code builds that lab and starts a debug session at `Reset_Handler`.
