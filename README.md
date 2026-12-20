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
- `tb_sec.sv`: testbench for `sec`. Loads the key and nonce from the official
  Ascon test vector (count 9), writes an 8-byte message and dumps `sec.vcd`.
  It does not compare results yet; check ciphertext and tag in the waveform.
- `sec.vcd`: waveform from the last `tb_sec` run.

Older testbenches (`WordSender.srcs/sim_1/new/`):

- `tb_wordSender.sv`: from the earlier version of the scheduler with fixed
  128-bit `msg_in`/`ct_out` ports. It no longer matches `wordSender.sv`.
- `tb_Sync_FIFO.sv`: writes one word into the FIFO, no checks.

Scripts (`Scripts/`):

- `run.sh`: builds a testbench with Verilator.
- `gen_frames.py`: writes random Ascon-AEAD128 test frames (key, nonce, message,
  ciphertext, tag) to a text file. Needs `ascon.py` next to it.
- `ascon.py`: reference Ascon implementation in Python (pyascon).

Other: `WordSender.xpr` is the Vivado project, and the `*.wcfg` files are saved
xsim waveform layouts.

## Running the simulation

`run.sh` takes a module name and expects `tb_<name>.sv` and `<name>.sv` in the
current folder, plus any extra source files. For `sec`, from
`WordSender.srcs/sources_1/new/`:

```
bash ../../../Scripts/run.sh sec wordSender.sv Sync_FIFO.sv ascon_core_flat_xim.sv
./obj_dir/Vtb_sec
```

This writes `sec.vcd`, which can be opened in GTKWave.

To generate test vectors:

```
python Scripts/gen_frames.py 100 frames.txt
```

The first frame is the official count 9 vector; the rest are random. `tb_sec`
does not read this file yet.
