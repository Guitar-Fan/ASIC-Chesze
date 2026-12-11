# Robotics Glitch Detector ASIC

![Routed GF180MCU chip layout](asic-assets/chip-layout.png)

A small chip design that watches robot control signals and remembers when something goes wrong. If a fault disappears before I notice it, the chip keeps the warning active until I clear it.

It's a diagnostic tool, not a motor controller or safety device.

## What it does

The design watches four digital inputs. I can configure it to detect a combination of signals, a rising or falling edge, or a signal staying high for too long.

For example, I can tell it to flag a fault only when a motor is enabled. Once that happens, the warning stays on even after the fault signal disappears.

## Does it work?

The simulation passed **85,829 checks**, and I also ran the design on a real FPGA at **10 MHz**. All five hardware checks passed:

- No fault, no trigger.
- Fault with the motor disabled, no trigger.
- Fault with the motor enabled, trigger on.
- Fault disappears, trigger stays on.
- Clear the warning, trigger resets.

![Remote FPGA board during testing](asic-assets/fpga-camera.png)

The FPGA test used electrical signals standing in for a motor and fault, not an actual robot. The ASIC layout is also generated, but I haven't tested the actual manufactured chip yet.

## Files

- `src/` — the chip's SystemVerilog design
- `test/` — simulation tests
- `artifacts/` — layout, netlists, and results
- `docs/` — technical documentation

To run the main tests with Make, Icarus Verilog, Verilator, and Yosys installed:

```sh
make -C test all synth
```

The write-up goes into the design, testing, and problems I ran into in more detail.

## Why I made this

I'm interested in robotics, and I mostly work with microcontrollers. This YSWS gave me the chance to design my own ASIC, so I wanted to make something related to robotics that wasn't just another thing I could easily do with a cheap microcontroller.

I settled on watching for faults. A microcontroller can do that too, but a software loop can be busy doing other things. With dedicated hardware, my monitoring logic checks the signals every clock cycle without waiting for that loop. That was the advantage I wanted to explore: a small circuit doing one useful job alongside the robot's main controller.
