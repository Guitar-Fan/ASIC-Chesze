ifeq ($(GATES),yes)
include Makefile.cocotb
else
RTL = ../src/tt_um_guitarfan_robot_monitor.sv
BUILD = ../build
.PHONY: all sim lint synth
all: lint sim
lint:
	verilator --lint-only --Wall --top-module tt_um_guitarfan_robot_monitor $(RTL)
sim:
	mkdir -p $(BUILD)
	iverilog -g2012 -Wall -s robot_monitor_tb -o $(BUILD)/robot_monitor.vvp $(RTL) robot_monitor_tb.sv
	vvp $(BUILD)/robot_monitor.vvp
synth:
	mkdir -p $(BUILD)
	yosys -p 'read_verilog -sv $(RTL); synth -top tt_um_guitarfan_robot_monitor; check -assert; stat' > $(BUILD)/synthesis.log

endif
