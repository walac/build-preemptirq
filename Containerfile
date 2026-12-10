FROM fedora:45

# Standard Fedora kernel build toolchain (Fedora "Building a custom kernel"
# wiki + Documentation/process/changes.rst minimal requirements), plus git
# and rsync/cpio which build_kernel.sh and kernel install scripts rely on
# but aren't strict compile-time requirements.
#
# Every dnf layer ends with "dnf clean all": files removed in a later layer
# still occupy space in the earlier one.
RUN dnf upgrade -y --refresh && dnf clean all
RUN dnf group install -y development-tools && dnf clean all
RUN dnf group install -y c-development && dnf clean all

# Fedora ships mkimage (uboot-tools) for x86_64, aarch64, and ppc64le.
RUN set -eu; \
    set --; \
    if [ "$(rpm --eval '%{_arch}')" != s390x ]; then set -- uboot-tools; fi; \
    dnf install -y "$@" clang llvm llvm-devel lld bpftool \
        libbpf-devel vim dwarves bash-completion \
        bc openssl openssl-devel elfutils-libelf-devel \
        cpio curl dtc lz4 lzop rsync tar xz zstd \
        bindgen-cli rust rust-src; \
    dnf clean all

# Fedora's cross-GCC packages pull in the matching GNU binutils. For example,
# use make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- or make ARCH=hexagon LLVM=1.
RUN dnf install -y \
        gcc-aarch64-linux-gnu \
        gcc-alpha-linux-gnu \
        gcc-arc-linux-gnu \
        gcc-arm-linux-gnu \
        gcc-bpf-unknown-none \
        gcc-hppa-linux-gnu \
        gcc-hppa64-linux-gnu \
        gcc-loongarch64-linux-gnu \
        gcc-m68k-linux-gnu \
        gcc-microblaze-linux-gnu \
        gcc-mips64-linux-gnu \
        gcc-openrisc-linux-gnu \
        gcc-powerpc64-linux-gnu \
        gcc-powerpc64le-linux-gnu \
        gcc-riscv32-linux-gnu \
        gcc-riscv64-linux-gnu \
        gcc-s390x-linux-gnu \
        gcc-sparc64-linux-gnu \
        gcc-x86_64-linux-gnu \
        gcc-xtensa-linux-gnu \
    && dnf clean all

COPY build_kernel.sh /usr/bin/
COPY build_tracebench.sh /usr/bin/

WORKDIR /src

CMD ["/bin/bash"]
