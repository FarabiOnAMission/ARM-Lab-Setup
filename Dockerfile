FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends binutils-arm-none-eabi make qemu-system-arm \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /lab
COPY Makefile linker.ld startup.s ./
COPY labs/ ./labs/

CMD ["make", "run"]
