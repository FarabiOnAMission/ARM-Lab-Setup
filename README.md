# ARM Lab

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
   git clone REPOSITORY_URL arm-lab
   cd arm-lab
   ```

3. Save a Keil-style program in `labs/`, for example `labs/lab_02.s`
   (see [Adding a lab](#adding-a-lab)). The repo ships with an empty `labs/`
   folder; your own lab files stay out of git.
4. Run it:

   | System | Command |
   | --- | --- |
   | macOS / Linux / Git Bash | `./lab.sh run lab_02` |
   | Windows (PowerShell or Command Prompt) | `.\lab run lab_02` |

The first run downloads and builds the toolchain image, which takes a few
minutes. Later runs start in a couple of seconds.

When the `(qemu)` prompt appears the program is already running. Type:

```
info registers          show R0-R15
xp /4wx 0x20000000      show 4 words of RAM (READWRITE data starts here)
quit                    leave QEMU
```

## Commands

| Command | What it does |
| --- | --- |
| `run <lab>` | Build `labs/<lab>.s` and start it in QEMU |
| `build <lab>` | Assemble and link only; the ELF goes to `build/<lab>.elf` |
| `all` | Build every lab and report which ones fail |
| `list` | List the labs in `labs/` |
| `clean` | Delete `build/` |
| `shell` | Open a shell inside the toolchain container |
| `rebuild` | Rebuild the Docker image (after the `Dockerfile` changes) |

Use `./lab.sh <command>` on macOS and Linux, `.\lab <command>` on Windows.

## Adding a lab

Save your Keil-style program as `labs/<name>.s` and run `./lab.sh run <name>`.
There is no need to rebuild anything: the repo folder is mounted into the
container, so edits show up immediately.

Follow the handout layout: start code with `AREA name, CODE, READONLY`, mark
the entry point with `ENTRY`, use `AREA name, DATA, READONLY` for constants and
`AREA name, DATA, READWRITE` for variables. Labels go in column 1 and
instructions are indented. Files already written in GNU syntax build as they
are.

## How it works

- `tools/translate_lab.py` converts Keil directives (`AREA`, `ENTRY`, `DCD`,
  `SPACE`, `EQU`, ...) to GNU as. The translated file is kept in
  `build/<lab>.translated.s` so you can see what was assembled.
- `startup.s` copies initial data to RAM, clears zero-initialised data and
  jumps to your `ENTRY` code. `linker.ld` puts code at `0x00000000` and RAM
  data at `0x20000000`.
- `Makefile` drives the translate, assemble, link and run steps.
- `Dockerfile` and `compose.yaml` define the toolchain image (Ubuntu 24.04
  with `binutils-arm-none-eabi`, `qemu-system-arm`, `gdb-multiarch`, Python 3
  and Make).
- `lab.sh` and `lab.cmd` are thin wrappers around
  `docker compose run --rm lab make ...`.

## Without Docker

If `make`, `python3`, `arm-none-eabi-as`, `arm-none-eabi-ld` and
`qemu-system-arm` are all on your PATH, `./lab.sh` uses them directly instead
of Docker (set `ARM_LAB_DOCKER=1` to force Docker). You can also call Make
yourself: `make run LAB=lab_02`.

- macOS: `brew install arm-none-eabi-binutils qemu make python`
- Ubuntu / Debian: `sudo apt install binutils-arm-none-eabi qemu-system-arm make python3`

## Debug in VS Code

Open the folder in VS Code and choose **Reopen in Container** (needs the Dev
Containers extension). The container has the whole toolchain and the
Cortex-Debug extension. Open a lab file and start **Debug Active ARM Lab**:
VS Code builds that lab and stops at its entry point.
