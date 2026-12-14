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
| `clk`, `rst` | in | 1 | Clock, asynchronous active-low reset |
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
back to back.

## Project layout

- `WordSender.srcs/sources_1/new/wordSender.sv`: scheduler
- `WordSender.srcs/sim_1/new/tb_wordSender.sv`: testbench
- `WordSender.xpr`: Vivado project

Only the project file and sources are tracked. Vivado regenerates its
cache, simulation and run folders on first use.

## Limitations and planned work

- Encryption only, with a fixed 16-byte message and no associated data.
- The message input will move to a FIFO (37-bit entries: last flag, byte
  mask, data word) to support CAN FD payloads up to 64 bytes.
- Associated data and decryption with tag verification are next, so the same
  module can serve both the TX and RX side of a node.
