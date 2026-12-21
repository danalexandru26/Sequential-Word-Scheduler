# WordSender

Ascon-AEAD128 encryption path for CAN FD frames, built around the
[rprimas/ascon-verilog](https://github.com/rprimas/ascon-verilog) core. The
top module `sec` takes a 128-bit key and nonce, reads the message from an input
FIFO in 32-bit words, and writes the ciphertext to an output FIFO and a 64-bit
truncated tag to `tag_out`. Encryption only, no associated data for now.

FIFO entries are 37 bits: `{last, keep[3:0], data[31:0]}`, with byte 0 in
bits `[7:0]`. A frame can be 1 to 64 bytes, bounded by the FIFO depth (16).

## Files

Sources (`WordSender.srcs/sources_1/new/`):

- `sec.sv`: top level. Connects the input FIFO, `wordSender`, the Ascon core and
  the output FIFO.
- `wordSender.sv`: state machine that sends key, nonce and message words to the
  core over its valid/ready buses and collects ciphertext and tag.
- `Sync_FIFO.sv`: synchronous first-word-fall-through FIFO, parameterised width
  and depth.
- `ascon_core_flat_xim.sv`: the five upstream core files joined into one, since
  Vivado compiles each file separately. Defaults to 1 round per cycle and a
  32-bit bus. `msg_pad_d` and `ad_pad_d` are moved into their own `always_comb`
  blocks, because Vivado xsim otherwise leaves them at X and the core never
  finishes; the logic is the same as upstream.
- `tb_sec.sv`: self-checking testbench for `sec`. Reads frames from
  `frames.txt` (one per line: length, key, nonce, message, ciphertext, tag),
  pushes each message into the input FIFO, reads the ciphertext back and
  compares ciphertext and tag with the expected values. Prints the pass and
  fail counts at the end. The waveform dump is commented out by default.

Older testbenches (`WordSender.srcs/sim_1/new/`):

- `tb_wordSender.sv`: from the earlier version of the scheduler with fixed
  128-bit `msg_in`/`ct_out` ports. It no longer matches `wordSender.sv`.
- `tb_Sync_FIFO.sv`: writes one word into the FIFO, no checks.

Scripts (`Scripts/`):

- `run.sh`: builds a testbench with Verilator.
- `gen_frames.py`: writes random Ascon-AEAD128 test frames for `tb_sec`.
  Needs `ascon.py` next to it.
- `ascon.py`: reference Ascon implementation in Python (pyascon).

Other: `WordSender.xpr` is the Vivado project, and the `*.wcfg` files are saved
xsim waveform layouts.

## Running the simulation

From `WordSender.srcs/sources_1/new/`, generate frames and run the testbench:

```
python ../../../Scripts/gen_frames.py 10000 frames.txt
bash ../../../Scripts/run.sh sec wordSender.sv Sync_FIFO.sv ascon_core_flat_xim.sv
./obj_dir/Vtb_sec
```

The first frame is the official count 9 vector; the rest are random, with
message lengths from 1 to 64 bytes. An optional third argument to
`gen_frames.py` sets the random seed. In Vivado, put `frames.txt` in the xsim
run folder (`WordSender.sim/sim_1/behav/xsim/`).

`frames.txt` and `*.vcd` files are not tracked by git, since they get large.

## Results

All results are for encryption without associated data, with message lengths
from 1 to 64 bytes, compared against pyascon.

Functional checks:

| Test | Simulator | Frames | Result |
|---|---|---|---|
| `tb_sec`, random frames | Vivado xsim | 100,000 | 0 errors |
| `tb_sec`, back-to-back frames, slow reader | Vivado xsim | 10,000 | 0 errors |
| `tb_sec`, reset in the middle of a frame | Vivado xsim | 1,000 | 0 errors |
| `tb_sec`, random frames | Vivado xsim | 1,000,000 | 0 errors |
| `tb_sec`, random frames | Verilator 5.020 | 100,000 | 0 errors |
| separate C++ testbench with random FIFO stalls, 2 seeds | Verilator 5.020 | 1,000,000 each | 0 errors |

Clocks per frame and goodput of `sec` alone, at a 100 MHz clock, measured
in Verilator over 100,000 random frames. The cycles are counted from `start`
to `done`, with the input FIFO filled at full speed. Goodput is plaintext bits
divided by that time. The count depends only on the message length, never on
the data, so every frame of the same length takes exactly the same time.

| Message bytes | Cycles, start to done | Time | Goodput of sec |
|---|---|---|---|
| 1-3 | 44 | 440 ns | 18-55 Mbit/s |
| 4-7 | 45 | 450 ns | 71-124 Mbit/s |
| 8-11 | 46 | 460 ns | 139-191 Mbit/s |
| 12-15 | 47 | 470 ns | 204-255 Mbit/s |
| 16-19 | 56 | 560 ns | 229-271 Mbit/s |
| 20-23 | 57 | 570 ns | 281-323 Mbit/s |
| 24-27 | 58 | 580 ns | 331-372 Mbit/s |
| 28-31 | 59 | 590 ns | 380-420 Mbit/s |
| 32-35 | 68 | 680 ns | 376-412 Mbit/s |
| 36-39 | 69 | 690 ns | 417-452 Mbit/s |
| 40-43 | 70 | 700 ns | 457-491 Mbit/s |
| 44-47 | 71 | 710 ns | 496-530 Mbit/s |
| 48-51 | 80 | 800 ns | 480-510 Mbit/s |
| 52-55 | 81 | 810 ns | 514-543 Mbit/s |
| 56-59 | 82 | 820 ns | 546-576 Mbit/s |
| 60-63 | 83 | 830 ns | 578-607 Mbit/s |
| 64 | 92 | 920 ns | 557 Mbit/s |

Over the 100,000 random frames (lengths 1-64 spread evenly) the average is
64.2 cycles per frame and the goodput is about 404 Mbit/s. Every extra 4 bytes
cost one cycle, and every extra 16 bytes cost one more Ascon permutation
(8 rounds, about 9 cycles).

Implementation on the Zynq-7020 (`sec` alone, placed and routed):

- 1822 LUT, 632 FF, no BRAM or DSP. The FIFOs map to LUTRAM.
- Maximum clock about 154 MHz (WNS +0.62 ns at 100 MHz).

Two CAN FD nodes in simulation (store and forward): `sec` encrypts, the
ciphertext and an 8-byte tag go from one CTU CAN FD node to another at
1 Mbit/s arbitration and 5 Mbit/s data rate, and the receiver checks the tag.
300,000 frames with random bus faults, bit flips and wrong keys:

- Every frame without a payload fault arrived bit-exact and passed the tag
  check (263,956 of 263,956, including the ones resent after bus errors).
- Every frame with a flipped bit or a wrong key failed the tag check
  (36,044 of 36,044).

Timing per CAN FD frame size in that simulation (clean frames, 100 MHz,
1 Mbit/s / 5 Mbit/s). The frame carries ciphertext plus the 8-byte tag,
padded to the next CAN FD size. `sec` cycles here include the testbench
feeding the FIFO with random gaps, so they are a bit higher than above.

| CAN FD data bytes | Plaintext bytes | `sec` cycles (mean / max) | Bus time | End to end | Plaintext goodput | Payload efficiency |
|---|---|---|---|---|---|---|
| 12 | 1-4 | 45 / 46 | 54.1 us | 62.8 us | 0.32 Mbit/s | 21% |
| 16 | 5-8 | 46 / 47 | 60.7 us | 69.4 us | 0.75 Mbit/s | 41% |
| 20 | 9-12 | 47 / 48 | 68.3 us | 77.0 us | 1.09 Mbit/s | 52% |
| 24 | 13-16 | 50 / 57 | 74.9 us | 83.6 us | 1.39 Mbit/s | 60% |
| 32 | 17-24 | 58 / 59 | 88.6 us | 97.3 us | 1.69 Mbit/s | 64% |
| 48 | 25-40 | 65 / 71 | 116.4 us | 125.1 us | 2.08 Mbit/s | 68% |
| 64 | 41-56 | 77 / 83 | 142.8 us | 151.5 us | 2.56 Mbit/s | 76% |

`sec` takes 0.5-0.7% of the end-to-end time; the CAN bus dominates. Sending
all clean frames one after another gives about 2.0 Mbit/s of plaintext.

Not done yet: decryption, associated data, and 0-byte messages (these
currently hang in the MSG state).
