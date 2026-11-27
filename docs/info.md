## How it works

Four synchronized logic inputs feed a masked pattern comparator, a selected-channel edge detector and a 16-bit consecutive-high counter. A programmable mode selects which event latches TRIGGER. This is diagnostic hardware, not a safety interlock.

## How to test

Run the SystemVerilog regression with make -C test all synth and the Cocotb smoke test using test/Makefile.cocotb. On FPGA, provide 10 MHz and reset, shift configuration with ARM low, commit, arm, then generate the selected pattern/edge/pulse. Observe latched and pulse outputs with a logic analyzer. Detailed pin mapping and configuration are in the repository README. Actual FPGA hardware testing has not yet been performed.

## External hardware

Logic-level test source and logic analyzer; optional MCU for configuration. Match voltage levels and share ground. Do not connect motor voltages directly.
