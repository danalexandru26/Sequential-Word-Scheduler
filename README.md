# Sequential Word Scheduler

A small SystemVerilog module (`word_sender`) that takes a 128-bit block and
sends it out as four 32-bit words over a valid/ready handshake. I wrote it as
practice before building the data sequencer for an Ascon core, which needs
the same pieces: a state machine, a word counter and a handshake.

## Quick start

1. Clone the repo and open `WordSender.xpr` in Vivado.
2. Click Run Simulation, then Run Behavioral Simulation (`tb_wordSender` is
   the simulation top).

Only the `.xpr` and the sources are in git. Vivado rebuilds the cache, sim
and run folders the first time you simulate or synthesize.

## Using the module

```systemverilog
word_sender u_sender (
    .clk       (clk),
    .rst       (rst_n),       // active low
    .start     (start),       // one-cycle pulse
    .data_in   (block),       // 128-bit block
    .out_ready (rx_ready),
    .out_valid (tx_valid),
    .data_out  (tx_word),     // 32-bit word
    .out_last  (tx_last),
    .busy      (busy),
    .done      (done)
);
```

Pulse `start` with the block on `data_in`. Word 0 (`data_in[31:0]`) goes out
first and word 3 (`data_in[127:96]`) goes out last. `done` pulses for one
cycle once the last word has been accepted.

## Ports

| Port        | Dir | Width | Description |
|-------------|-----|-------|-------------|
| `clk`       | in  | 1     | Clock |
| `rst`       | in  | 1     | Asynchronous reset, active low |
| `start`     | in  | 1     | Pulse to start sending `data_in` |
| `data_in`   | in  | 128   | Block to send |
| `out_ready` | in  | 1     | Receiver can take a word |
| `out_valid` | out | 1     | `data_out` holds a valid word |
| `data_out`  | out | 32    | Current word |
| `out_last`  | out | 1     | Marks the last word |
| `busy`      | out | 1     | Block is being sent |
| `done`      | out | 1     | One-cycle pulse when the block is finished |

## How it works

A word is transferred on a clock edge where both `out_valid` and `out_ready`
are high. While the receiver holds `out_ready` low, the module keeps the same
word on `data_out`.

The state machine has three states:

- `IDLE` waits for `start`, then loads word 0 and raises `out_valid`.
- `SEND` loads the next word each time one is accepted. After word 3 is
  accepted it drops `out_valid`.
- `DONE` pulses `done` for one cycle and goes back to `IDLE`.

All outputs are registered. The next word is loaded on the same edge where
the current one is accepted, so if `out_ready` stays high the module sends
one word per clock.

## Files

- `WordSender.srcs/sources_1/new/wordSender.sv`: the module
- `WordSender.srcs/sim_1/new/tb_wordSender.sv`: the testbench
- `WordSender.xpr`: the Vivado project

## Next steps

- Finish the testbench with a slow receiver and checks on word order.
- Drive `out_last` and `busy`.
- Reuse the same structure for the Ascon sequencer (key, nonce, associated
  data, message) and add a receive side for the ciphertext and tag.
