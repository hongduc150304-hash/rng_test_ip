#!/usr/bin/env bash
# Tong hop bang cong cu ma nguon mo khi khong co Vivado.
# Can: yosys, nextpnr-xilinx va prjxray (https://github.com/openXC7)
# Dung: NEXTPNR=.../nextpnr-xilinx PRJXRAY=.../prjxray PRJXRAY_DB=.../prjxray-db CHIPDB=.../xc7a35t.bin scripts/build_open.sh
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd); out=$root/build_open; part=xc7a35tcsg324-1
mkdir -p "$out" "$root/bitstream"
yosys -q -p "read_verilog $root/rtl/*.v; synth_xilinx -flatten -abc9 -arch xc7 -top rng_test_top; tee -o $out/stat.txt stat; write_json $out/top.json"
"$NEXTPNR" --chipdb "$CHIPDB" --xdc "$root/constraints/arty.xdc" --json "$out/top.json" --fasm "$out/top.fasm" --freq 100 --seed 1 2>&1 | tee "$out/pnr.log"
PYTHONPATH=$PRJXRAY python3 "$PRJXRAY/utils/fasm2frames.py" --part $part --db-root "$PRJXRAY_DB/artix7" "$out/top.fasm" > "$out/top.frames"
"$PRJXRAY/build/tools/xc7frames2bit" --part_file "$PRJXRAY_DB/artix7/$part/part.yaml" --part_name $part --frm_file "$out/top.frames" --output_file "$root/bitstream/rng_test_top.bit"
