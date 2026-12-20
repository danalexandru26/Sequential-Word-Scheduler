#!/usr/bin/env python3
"""Generate random Ascon-AEAD128 test frames (no AD) for tb_sec.

Usage: python gen_frames.py N [out_file] [seed]

One line per frame:
  len key nonce msg ct tag
len is decimal (1..64). The rest is hex, little-endian
(byte 0 in bits 7:0), zero-padded to the full width:
  key 128b, nonce 128b, msg 512b, ct 512b, tag 64b (first 8 tag bytes).
"""
import random
import sys

import ascon  # pyascon: put ascon.py from github.com/meichlseder/pyascon next to this script


def h(b, bits):
    return f"{int.from_bytes(b, 'little'):0{bits // 4}x}"


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 100
    out = sys.argv[2] if len(sys.argv) > 2 else "frames.txt"
    rng = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else None)

    with open(out, "w") as f:
        for i in range(n):
            # first frame = official vector (count 9), as a sanity check
            if i == 0:
                k = bytes(range(16))
                no = bytes(range(16, 32))
                p = bytes(range(0x20, 0x28))
            else:
                k = rng.randbytes(16)
                no = rng.randbytes(16)
                p = rng.randbytes(rng.randint(1, 64))
            e = ascon.ascon_encrypt(k, no, b"", p, variant="Ascon-AEAD128")
            ct, tag = e[:-16], e[-16:-8]
            f.write(f"{len(p)} {h(k,128)} {h(no,128)} {h(p,512)} {h(ct,512)} {h(tag,64)}\n")
    print(f"wrote {n} frames to {out}")


if __name__ == "__main__":
    main()
