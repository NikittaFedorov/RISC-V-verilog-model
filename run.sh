#!/bin/sh

set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BUILD_DIR="$ROOT_DIR/build"
LOG_FILE="$BUILD_DIR/log.txt"
WAVE=0
LINT=0

usage()
{
    printf "Usage: %s [-l|--lint] [-w|--wave]\n" "$0"
}

while [ "$#" -gt 0 ]
do
    case "$1" in
        -l|--lint)
            LINT=1
            ;;
        -w|--wave)
            WAVE=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf "ERROR: unknown option: %s\n" "$1"
            usage
            exit 1
            ;;
    esac
    shift
done

if ! command -v iverilog > /dev/null 2>&1
then
    printf "ERROR: Icarus Verilog (iverilog) is not in PATH.\n"
    exit 1
fi

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
: > "$LOG_FILE"

run_test()
{
    tb_name=$1
    out_file="$BUILD_DIR/$tb_name.out"

    printf "Running %s\n" "$tb_name" >> "$LOG_FILE"

    if ! iverilog -g2012 -Wall -Wno-timescale \
        -I "$ROOT_DIR/rtl" \
        -I "$ROOT_DIR/tests" \
        -s "$tb_name" \
        -o "$out_file" \
        "$ROOT_DIR/rtl"/*.sv \
        "$ROOT_DIR/tests/$tb_name.sv" >> "$LOG_FILE" 2>&1
    then
        printf "FAIL %s compile\n" "$tb_name" >> "$LOG_FILE"
        return 1
    fi

    if ! (cd "$BUILD_DIR" && vvp "$out_file") >> "$LOG_FILE" 2>&1
    then
        printf "FAIL %s simulate\n" "$tb_name" >> "$LOG_FILE"
        return 1
    fi
}

status=0

for tb in tb_alu tb_imm_control tb_forwarding_hazard \
          tb_pipeline_smoke tb_pipeline_forwarding \
          tb_pipeline_memory tb_pipeline_branch
do
    if ! run_test "$tb"
    then
        status=1
    fi
done

if [ "$LINT" -eq 1 ]
then
    if command -v verilator > /dev/null 2>&1
    then
        verilator --lint-only -Wall -Wno-UNUSED \
            -I"$ROOT_DIR/rtl" \
            "$ROOT_DIR/rtl"/*.sv \
            --top-module riscv_pipeline_cpu >> "$LOG_FILE" 2>&1 || status=1
    else
        printf "WARN: verilator is not installed; lint skipped.\n" >> "$LOG_FILE"
    fi
fi

grep -E "PASS|FAIL|ERROR|WARN" "$LOG_FILE" \
    | sed -e 's/PASS/\x1b[0;32m&\x1b[0m/g' \
          -e 's/FAIL/\x1b[0;31m&\x1b[0m/g' \
          -e 's/ERROR/\x1b[0;31m&\x1b[0m/g'

if [ "$WAVE" -eq 1 ]
then
    if [ -f "$BUILD_DIR/dump.vcd" ]
    then
        if command -v gtkwave > /dev/null 2>&1
        then
            gtkwave "$BUILD_DIR/dump.vcd" &
        else
            printf "WARN: gtkwave is not installed; waveform is at %s\n" "$BUILD_DIR/dump.vcd"
        fi
    else
        printf "WARN: no dump.vcd generated.\n"
    fi
fi

exit "$status"
