# Robot Signal Monitor

Four-channel robotics **diagnostic trigger**, written in SystemVerilog for a single GF180 tile. Not a motor controller or safety interlock.

- Masked pattern match, qualified rising/falling edge, or qualified high-duration timeout.
- Latched trigger plus one-system-clock pulse; synchronized input readback.
- 10 MHz target clock, synchronous active-low reset, two-stage input synchronizers.
- Original chess-clock work is preserved under [legacy/chess-clock](legacy/chess-clock/).

![Routed GF180 layout](artifacts/layout.png)

## Verify

Run from the repository root:

```sh
make -C test all synth
bash scripts/check_fpga.sh
python3 -m pip install -r test/requirements.txt
make -C test -f Makefile.cocotb
python3 scripts/config_word.py edge --channel 0 --mask 8 --pattern 8
```

The SystemVerilog regression covers all 4,096 mask/pattern/input combinations, all timeout exponents, both edge polarities on each input, serial framing and control behavior. Cocotb provides a separate top-level smoke test and the Tiny Tapeout gate-level test interface. Use Python 3.10–3.13 for the pinned Cocotb version.

## Connections and configuration

| Pins | Function |
|---|---|
| ui[3:0] | Four monitored logic inputs |
| ui[4], ui[5] | ARM, CLEAR (active high levels) |
| ui[6], ui[7], uio[0] | CONFIG_DATA, CONFIG_CLOCK, CONFIG_COMMIT |
| uo[0], uo[1], uo[2], uo[3] | Latched event, one-clock event pulse, armed status, live pattern match |
| uo[7:4] | Synchronized monitored inputs |

All bidirectional pins are inputs; unused outputs are zero. All external controls are sampled. Hold each serial level for **at least four system clocks**, set data before the rising configuration clock, and keep configuration clock low during commit. With ARM low, shift exactly 16 bits MSB first, then pulse COMMIT high and low. Partial/oversized frames are rejected. Keep configuration quiet during monitoring.

| Configuration bits | Meaning |
|---|---|
| 3:0 | Compare mask: 1 means compare |
| 7:4 | Required pattern |
| 9:8 | 0 pattern; 1 edge; 2 high-duration; 3 disabled |
| 11:10 | Selected channel |
| 12 | 1 falling / 0 rising edge (edge mode only) |
| 15:13 | Timeout exponent: 256 << exponent clocks |

Timeout counts **consecutive synchronized cycles** with selected input high AND pattern matching; loss of qualification resets the counter. At 10 MHz the limits are 25.6 us through 3.2768 ms. Mask zero matches every pattern. Reset/ENA low restores disabled configuration 0x0300. ARM low or CLEAR high clears the event; CLEAR is a level and suppresses triggering while held high. A matching condition may trigger again after CLEAR is released. ENA is assumed synchronous to the system clock. Armed status means ARM asserted and no event latched, including disabled trigger mode.

Inputs are independently synchronized: short pulses may be missed and multi-bit transitions are not captured atomically. This design is for logic-level debugging, not direct motor/encoder voltage connections or safety functions. Use appropriate buffering/translation and a common ground. Do not directly drive a 50-ohm scope load.

## Physical and FPGA builds

```sh
# Requires Nix, the checked-out LibreLane source, and its GF180 PDK cache:
bash scripts/run_flow.sh
# PDK_ROOT can override the Ciel cache root, not the gf180mcuD directory.
```

Actual routed GDS, PNG, metrics and timing constraints are in [artifacts](artifacts/). See [artifacts/summary.json](artifacts/summary.json) for measured checks and limitations. The local 340 x 160 um floorplan is a prototype, not a substitute for the official shuttle's generated floorplan and precheck. The installed flow skips KLayout DRC because the GF180 runset is unavailable; Magic DRC and LVS run separately.

GitHub workflows follow the current GF180 template (ttgf26c). Confirm that revision against the organizer's shuttle before submission. The manual template FPGA workflow targets **ICE40UP5K TT ASIC Sim**, not the **ECP5 IcePi Zero**. An ECP5 hardware build still needs the actual board's pin constraints and clock/reset wiring. Hardware demonstration, logic-analyzer capture and organizer acceptance remain outstanding. No external project write-up is included.
