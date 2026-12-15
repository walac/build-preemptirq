# build-preemptirq

Container image and helper scripts for building and benchmarking a Linux
kernel with a "preemptirq" tracing feature, across four config variants:

- `no-preemptirq` — baseline kernel
- `preemptirq` — baseline kernel + preemptirq feature
- `no-preemptirq-rt` — RT kernel
- `preemptirq-rt` — RT kernel + preemptirq feature

The scripts assume they are run **inside a RHEL/CentOS Stream-style kernel
git tree** (one with `os-build` and `preemptirq` branches, and a
`redhat/configs/` directory with `make dist-configs`/`make dist-...`
support), not inside this repo.

## Files

- `Containerfile` — Fedora 45 image with the kernel build toolchain
  (gcc/make, clang/llvm/lld, bpftool, libbpf-devel, dwarves, bc, openssl,
  Rust with `rust-src` and `bindgen`), cross compilers (see
  [Cross compiling](#cross-compiling)), plus
  `build_kernel.sh` and `build_tracebench.sh` installed to `/usr/bin`.
- `kernel_init_build.sh` — generates the four `build/<variant>/.config`
  files from the kernel tree's dist configs (regular config for the two
  non-RT variants, `-rt` config for the two RT variants), tags each with a
  distinct `CONFIG_LOCALVERSION`, and enables the extra options each
  variant needs (`CONFIG_BPF_SYSCALL`, `CONFIG_STATIC_KEYS_SELFTEST`, and
  `CONFIG_TEST_STATIC_KEYS` (as a module) for all four;
  `CONFIG_PREEMPT_TRACEPOINTS` and `CONFIG_IRQFLAGS_TRACEPOINTS`
  additionally for the two variants with the preemptirq feature).
- `build_kernel.sh` — runs `olddefconfig`, builds, and `modules_install`
  for each of the four `build/<variant>` output directories.
- `build_tracebench.sh` — builds and installs the out-of-tree `tracebench`
  module against every installed kernel found under `/lib/modules/7*`
  (i.e. against each of the four variants built above).

## Usage

Build the container image:

```sh
podman build -t build-preemptirq .
```

Run in the host kernel tree:

```sh
./kernel_init_build.sh   # prepare build/<variant>/.config for all 4 variants
```

Run it with the kernel source tree mounted at `/src`:

```sh
podman run --rm -it -v /path/to/kernel:/src/linux -v /path/to/tracer-benchmark:/src/tracer-benchmark --security-opt label=disable build-preemptirq
```

Inside the container, from the kernel tree:

```sh
build_kernel.sh          # build and install all 4 kernel variants
```

Then, from the `tracebench` module's source directory (with all four
kernels installed on the system):

```sh
build_tracebench.sh      # build and install the module against each kernel
```

## Cross compiling

For the supported targets below, pass `ARCH` and the corresponding toolchain
option to `make`, for example
`make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-`.

| `ARCH`       | `CROSS_COMPILE`                                   |
|--------------|---------------------------------------------------|
| `alpha`      | `alpha-linux-gnu-`                                |
| `arc`        | `arc-linux-gnu-`                                  |
| `arm`        | `arm-linux-gnu-`                                  |
| `arm64`      | `aarch64-linux-gnu-`                              |
| `hexagon`    | none, use `LLVM=1`                                |
| `loongarch`  | `loongarch64-linux-gnu-`                          |
| `m68k`       | `m68k-linux-gnu-`                                 |
| `microblaze` | `microblaze-linux-gnu-`                           |
| `mips`       | `mips64-linux-gnu-` (32- and 64-bit)              |
| `openrisc`   | `openrisc-linux-gnu-`                             |
| `parisc`     | `hppa-linux-gnu-`; `hppa64-linux-gnu-` for 64-bit |
| `powerpc`    | `powerpc64-linux-gnu-` or `powerpc64le-linux-gnu-` |
| `riscv`      | `riscv64-linux-gnu-` or `riscv32-linux-gnu-`      |
| `s390`       | `s390x-linux-gnu-`                                |
| `sparc`      | `sparc64-linux-gnu-` (32- and 64-bit)             |
| `x86`        | `x86_64-linux-gnu-` (from a non-x86 host)         |
| `xtensa`     | `xtensa-linux-gnu-`                               |

`ARCH=um` builds only on an x86_64 host, with the native compiler.

The `CROSS_COMPILE` prefixes come from Fedora's `gcc-*-linux-gnu` packages.
