# ARM Lab

[![CI](https://github.com/FarabiOnAMission/ARM-Lab-Setup/actions/workflows/ci.yml/badge.svg)](https://github.com/FarabiOnAMission/ARM-Lab-Setup/actions/workflows/ci.yml)

Bare-metal ARM assembly exercises for CSE-2106, written in the Keil syntax
used in the lab handouts. Each lab is translated to GNU assembler syntax,
assembled for a Cortex-M3 and run in QEMU on the emulated MPS2 AN385 board.

Everything runs inside Docker, so the same command works on macOS (Intel or
Apple Silicon), Windows and Linux, and you never install the ARM toolchain
yourself.

## Quick start

1. Install [Git](https://git-scm.com/downloads) and
   [Docker Desktop](https://www.docker.com/products/docker-desktop/), then
   start Docker Desktop and wait until it says it is running.
   On Linux you can use Docker Engine instead (`sudo apt install docker.io docker-compose-v2`
   on Ubuntu, then add yourself to the `docker` group).
2. Clone the repository and open a terminal in it:

   ```sh
   git clone https://github.com/FarabiOnAMission/ARM-Lab-Setup.git arm-lab
   cd arm-lab
   ```

3. Check that the setup works. This builds and runs the sample program
   `labs/hello.s` (10 + 20) and checks the result in RAM:

   | System | Command |
   | --- | --- |
   | macOS / Linux / Git Bash | `./lab.sh test` |
   | Windows (PowerShell or Command Prompt) | `.\lab test` |

   You should see `PASS  hello: 0x20000000 = 0x0000001e`. The first run
   downloads and builds the toolchain image, which takes a few minutes. Later
   runs start in a couple of seconds.

4. Run the sample yourself: `./lab.sh run hello` (`.\lab run hello` on
   Windows). When the `(qemu)` prompt appears the program is already running.
   Type:

   ```
   xp /1wx 0x20000000      shows 0x0000001e, the sum stored by hello.s
   info registers          show R0-R15 (R3 holds the sum too)
   quit                    leave QEMU
   ```

Then add your own programs to `labs/` (see [Adding a lab](#adding-a-lab)).

## Commands

| Command | What it does |
| --- | --- |
| `test` | Build and run `labs/hello.s` and check its result |
| `run <lab>` | Build `labs/<lab>.s` and start it in QEMU |
| `build <lab>` | Assemble and link only; the ELF goes to `build/<lab>.elf` |
| `all` | Build every lab and report which ones fail |
| `list` | List the labs in `labs/` |
| `clean` | Delete `build/` |
| `shell` | Open a shell inside the toolchain container |
| `rebuild` | Rebuild the Docker image (after the `Dockerfile` changes) |

Use `./lab.sh <command>` on macOS and Linux, `.\lab <command>` on Windows.

To check any lab's result without opening QEMU, run
`make check LAB=<lab> EXPECT=<value> ADDR=<address>` inside `./lab.sh shell`
(`ADDR` defaults to `0x20000000`).

## Adding a lab

Save your program as `labs/<name>.s` and run `./lab.sh run <name>`. There is
no need to rebuild anything: the repo folder is mounted into the container,
so edits show up immediately. Only `labs/hello.s` is tracked by git; your own
lab files stay on your machine.

### Keil syntax (as in the handouts)

Follow the handout layout: start code with `AREA name, CODE, READONLY`, mark
the entry point with `ENTRY`, use `AREA name, DATA, READONLY` for constants and
`AREA name, DATA, READWRITE` for variables. Labels go in column 1 and
instructions are indented. `labs/hello.s` is a complete example.

### GNU syntax

A file with no `AREA` line is assembled as it is, with no translation. It must
be Thumb code and must define a global `Reset_Handler`, because `startup.s`
jumps there after setting up RAM. A file that only exports `main` assembles
but fails to link with `undefined reference to Reset_Handler`. Minimal example:

```asm
    .syntax unified
    .cpu cortex-m3
    .thumb

    .section .data
sum:    .space 4

    .text
    .global Reset_Handler
    .thumb_func
Reset_Handler:
    movs r1, #10
    movs r2, #20
    adds r3, r1, r2
    ldr  r0, =sum
    str  r3, [r0]
stop:
    b    stop
```

## How it works

- `tools/translate_lab.py` converts Keil directives (`AREA`, `ENTRY`, `DCD`,
  `SPACE`, `EQU`, ...) to GNU as and puts the `Reset_Handler` label on your
  `ENTRY` instruction. The translated file is kept in
  `build/<lab>.translated.s` so you can see what was assembled.
- `startup.s` copies initial data to RAM, clears zero-initialised data and
  jumps to `Reset_Handler`. `linker.ld` puts code at `0x00000000` and RAM
  data at `0x20000000`.
- `Makefile` drives the translate, assemble, link, run and check steps.
- `Dockerfile` and `compose.yaml` define the toolchain image (Ubuntu 24.04
  with `binutils-arm-none-eabi`, `qemu-system-arm`, `gdb-multiarch`, Python 3
  and Make).
- `lab.sh` and `lab.cmd` are thin wrappers around
  `docker compose run --rm lab make ...`.
- GitHub Actions (`.github/workflows/ci.yml`) builds the Docker image and
  runs `./lab.sh test` on Linux x86-64 and ARM64 for every push.

## Without Docker

If `make`, `python3`, `arm-none-eabi-as`, `arm-none-eabi-ld` and
`qemu-system-arm` are all on your PATH, `./lab.sh` uses them directly instead
of Docker (set `ARM_LAB_DOCKER=1` to force Docker). You can also call Make
yourself: `make test` or `make run LAB=hello`.

- macOS: `brew install arm-none-eabi-binutils qemu make python`
- Ubuntu / Debian: `sudo apt install binutils-arm-none-eabi qemu-system-arm make python3`

## Debug in VS Code

Open the folder in VS Code and choose **Reopen in Container** (needs the Dev
Containers extension). The container has the whole toolchain and the
Cortex-Debug extension. Open a lab file and start **Debug Active ARM Lab**:
VS Code builds that lab and stops on its first `ENTRY` instruction.
