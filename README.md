# Sequential Word Scheduler

SystemVerilog controller that feeds an Ascon-AEAD128 hardware core
([rprimas/ascon-verilog](https://github.com/rprimas/ascon-verilog)) one 32-bit
word at a time. It takes a key, nonce and message as wide inputs, sends them
to the core in the order the core expects, and collects the ciphertext and
tag. It is part of a CANsec-over-CAN-FD project, where it sits between the
processor and the Ascon core.

## Operation

On `start`, the scheduler runs through these states:

| State   | Action |
|---------|--------|
| `IDLE`  | Waits for `start`. Pulses `mode = 1` (encrypt) and loads key word 0. |
| `KEY`   | Sends the 128-bit key over `key_out` / `key_valid` / `key_ready`. |
| `NONCE` | Sends the 128-bit nonce on `bdi` with `bdi_type = 1`. Raises `bdi_eot` on the last word. |
| `MSG`   | Sends the 128-bit message with `bdi_type = 3` and stores each returned `bdo` word in `ct_out`. Raises `bdi_eot` and `bdi_eoi` on the last word. |
| `TAG`   | Accepts the four tag words (`bdo_type = 4`) and keeps the first two as a 64-bit `tag_out`. |
| `DONE`  | Pulses `done` for one cycle and clears `busy`. |

Every transfer uses a valid/ready handshake, and all outputs are registered.
Word `i` of a 128-bit input is `in[32*i +: 32]`, so byte 0 of the data is in
bits `[7:0]`. The tag is truncated to 64 bits to fit the CAN FD frame
budget.

## Interface

| Port | Dir | Width | Description |
|------|-----|-------|-------------|
| `clk`, `rst` | in | 1 | Clock, asynchronous active-high reset (shared with the core) |
| `start` | in | 1 | Starts one encryption |
| `key_in`, `nonce_in`, `msg_in` | in | 128 | Key, nonce and plaintext |
| `ct_out` | out | 128 | Ciphertext |
| `tag_out` | out | 64 | Truncated tag |
| `busy`, `done` | out | 1 | Status; `done` is a one-cycle pulse |
| `key_out`, `key_valid`, `key_ready` | | 32/1/1 | Key bus to the core |
| `bdi`, `bdi_valid`, `bdi_ready`, `bdi_type`, `bdi_eot`, `bdi_eoi` | | | Data input bus to the core |
| `bdo`, `bdo_valid`, `bdo_ready`, `bdo_type` | | | Data output bus from the core |
| `mode` | out | 4 | Operation select for the core |

## Verification

The design is checked against the official Ascon known-answer tests
(`LWC_AEAD_KAT_128_128.txt`). KAT Count 529 (16-byte message, no associated
data) matches for both ciphertext and tag, including three encryptions run
back to back. The testbench connects the scheduler to the Ascon core and runs
KAT 529 in Vivado xsim.

## Ascon core and the xsim workaround

The core is included as a single flattened file,
`ascon_core_flat_xim.sv`: the five upstream source files (`config.sv`,
`functions.sv`, `register.sv`, `asconp.sv`, `ascon_core.sv`) joined in that
order, configured for one round per cycle and a 32-bit bus.

Vivado 2025.2.1 xsim does not simulate the unmodified core correctly. In the
core's flag-update `always_comb` block, xsim never re-evaluates `msg_pad_d`
and `ad_pad_d` after time zero, so both stay `X`. `msg_pad_q` then stays `X`,
the core never leaves `PRO_MSG`, and the tag is never produced. The same
unmodified core passes in Verilator and Icarus Verilog, so this is a simulator
issue and not a design error.

Two changes were made to the flattened core:

1. `msg_pad_d` and `ad_pad_d` were taken out of the large flag-update
   `always_comb` and each given its own small `always_comb` block with the
   same logic (hold the old value, clear on `idle_done`, set on
   `add_msg_pad` / `add_ad_pad`). This is the change that fixes the
   simulation.
2. The `reg_flags_i` instance of the `register` module, which used
   concatenated ports, was replaced by an equivalent `always_ff` with the
   same asynchronous active-high reset. This was tried first and did not fix
   the problem on its own, but it is functionally identical and was kept.

Neither change alters the core's behaviour; both describe the same
flip-flops and logic as upstream. The original upstream file should still be
used for other simulators and as the reference.

## Project layout

- `WordSender.srcs/sources_1/new/wordSender.sv`: scheduler
- `WordSender.srcs/sources_1/new/ascon_core_flat_xim.sv`: flattened Ascon
  core with the xsim workaround
- `WordSender.srcs/sim_1/new/tb_wordSender.sv`: testbench (scheduler + core,
  KAT 529)
- `WordSender.xpr`: Vivado project

Only the project file and sources are tracked. Vivado regenerates its
cache, simulation and run folders on first use.

## Limitations and planned work

- Encryption only, with a fixed 16-byte message and no associated data.
- The message input will move to a FIFO (37-bit entries: last flag, byte
  mask, data word) to support CAN FD payloads up to 64 bytes.
- Associated data and decryption with tag verification are next, so the same
  module can serve both the TX and RX side of a node.
