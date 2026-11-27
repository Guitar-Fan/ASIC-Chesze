#!/usr/bin/env python3
"""Pack the 16-bit configuration sent MSB-first while ARM is low."""
import argparse

def pack(mode, mask=0, pattern=0, channel=0, falling=False, exponent=0):
    if mode not in range(4) or mask not in range(16) or pattern not in range(16):
        raise ValueError("mode 0..3; mask/pattern 0..15")
    if channel not in range(4) or exponent not in range(8):
        raise ValueError("channel 0..3; exponent 0..7")
    return mask | (pattern << 4) | (mode << 8) | (channel << 10) | (int(falling) << 12) | (exponent << 13)

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode", choices=["pattern", "edge", "timeout", "disabled"])
    p.add_argument("--mask", type=lambda x: int(x, 0), default=0)
    p.add_argument("--pattern", type=lambda x: int(x, 0), default=0)
    p.add_argument("--channel", type=int, default=0)
    p.add_argument("--falling", action="store_true")
    p.add_argument("--exponent", type=int, default=0)
    a = p.parse_args()
    word = pack(["pattern", "edge", "timeout", "disabled"].index(a.mode), a.mask, a.pattern, a.channel, a.falling, a.exponent)
    print(f"0x{word:04X}  MSB-first: {word:016b}")
