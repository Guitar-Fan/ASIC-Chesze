#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
yosys -Q -p 'read_verilog -sv src/tt_um_guitarfan_robot_monitor.sv; synth_ecp5 -top tt_um_guitarfan_robot_monitor -json build/robot_monitor_ecp5.json; check -assert; stat' > build/fpga_ecp5.log
yosys -Q -p 'read_verilog -sv src/tt_um_guitarfan_robot_monitor.sv; synth_ice40 -top tt_um_guitarfan_robot_monitor -json build/robot_monitor_ice40.json; check -assert; stat' > build/fpga_ice40.log
echo 'ECP5 and iCE40 synthesis passed; board-specific place/route and hardware testing are separate.'
