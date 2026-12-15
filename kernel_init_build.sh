#!/bin/bash -e

case "${1:-}" in
    "")
        use_vng=false
        ;;
    --vng)
        use_vng=true
        ;;
    *)
        echo "Usage: $0 [--vng]" >&2
        exit 2
        ;;
esac

if ! "$use_vng"; then
    git checkout origin/os-build
    make dist-configs
    make mrproper
    git checkout preemptirq
    kernel_version=$(find redhat/configs/ -name 'kernel-*-x86_64.config' | head -1 | xargs basename | sed -e 's/kernel-\([^-]\+\)-x86_64.config/\1/')

    declare -A config_files=(
        [no-preemptirq]="redhat/configs/kernel-$kernel_version-x86_64.config"
        [preemptirq]="redhat/configs/kernel-$kernel_version-x86_64.config"
        [tracer]="redhat/configs/kernel-$kernel_version-x86_64.config"
        [dbg-preempt]="redhat/configs/kernel-$kernel_version-x86_64.config"
        [no-preemptirq-rt]="redhat/configs/kernel-$kernel_version-x86_64-rt.config"
        [preemptirq-rt]="redhat/configs/kernel-$kernel_version-x86_64-rt.config"
        [tracer-rt]="redhat/configs/kernel-$kernel_version-x86_64-rt.config"
        [dbg-preempt-rt]="redhat/configs/kernel-$kernel_version-x86_64-rt.config"
    )

fi

# Enabled in every variant, before the per-variant configs below
common_extra_configs=(EXPERT BPF_SYSCALL DEBUG_INFO_BTF DEBUG_INFO_BTF_MODULES STATIC_KEYS_SELFTEST)
# Built as modules (=m) in every variant, after the per-variant configs
common_extra_modules=(TEST_STATIC_KEYS)

declare -A extra_configs=(
    [no-preemptirq]="!DEBUG_PREEMPT"
    [preemptirq]="PREEMPT_TRACEPOINTS IRQFLAGS_TRACEPOINTS !DEBUG_PREEMPT"
    [tracer]="PREEMPT_TRACER IRQSOFF_TRACER !DEBUG_PREEMPT"
    [dbg-preempt]="DEBUG_PREEMPT PREEMPT_TRACEPOINTS"
    [no-preemptirq-rt]="!DEBUG_PREEMPT PREEMPT_RT"
    [preemptirq-rt]="PREEMPT_TRACEPOINTS IRQFLAGS_TRACEPOINTS !DEBUG_PREEMPT PREEMPT_RT"
    [tracer-rt]="PREEMPT_TRACER IRQSOFF_TRACER !DEBUG_PREEMPT PREEMPT_RT"
    [dbg-preempt-rt]="DEBUG_PREEMPT PREEMPT_RT PREEMPT_TRACEPOINTS"
)

for k in "${!extra_configs[@]}"; do
    mkdir -p build/"$k"
    if "$use_vng"; then
        KBUILD_OUTPUT=build/"$k" vng -k
    else
        cp "${config_files[$k]}" build/"$k"/.config
    fi
    ./scripts/config --file "build/$k/.config" --set-str LOCALVERSION "-$k"
    # Configs prefixed with ! are disabled; others are enabled
    for c in ${common_extra_configs[@]} ${extra_configs[$k]}; do
        if [[ "$c" == !* ]]; then
            ./scripts/config --file "build/$k/.config" --disable "${c#!}"
        else
            ./scripts/config --file "build/$k/.config" --enable "$c"
        fi
    done

    for m in ${common_extra_modules[@]}; do
        ./scripts/config --file "build/$k/.config" --module "$m"
    done

    make O=build/"$k" olddefconfig
done
