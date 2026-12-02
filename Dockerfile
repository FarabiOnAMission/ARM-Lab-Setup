# Toolchain image for ARM Lab. It holds only the tools; the repo folder is
# mounted at /lab at run time, so edits to labs/ show up without a rebuild.
FROM ubuntu:24.04

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        binutils-arm-none-eabi \
        gdb-multiarch \
        make \
        python3 \
        qemu-system-arm \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONDONTWRITEBYTECODE=1
WORKDIR /lab
CMD ["make", "run"]
