#!/usr/bin/env bash
set -e
if [ -z "$1" ]; then
  echo "usage: ./sim.sh <module_name> [extra .sv files...]"
  exit 1
fi

M="$1"
rm -rf obj_dir
verilator --binary --trace --assert -j 0 -CFLAGS -fno-declone-ctor-dtor \
  --top-module "tb_${M}" "tb_${M}.sv" "${M}.sv" "${@:2}"