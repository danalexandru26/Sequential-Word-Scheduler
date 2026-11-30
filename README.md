# word_sender

A small, synthesizable Verilog module that streams a 128-bit block out as
four 32-bit words over a **valid/ready** handshake. It was written as a
practice step towards the Ascon AEAD sequencer used in the
CTU CAN FD + Ascon (CANsec) project, and it uses the same building blocks:
a finite state machine, a word counter, and an AXI-Stream-style handshake.

---

## Features

- Sends 4 × 32-bit words from a 128-bit input, word 0 first
- Standard **valid/ready** handshake (AXI-Stream style); handles any amount
  of back-pressure from the receiver
- Registered outputs (`out_valid`, `out_data`, `out_last`): no glitches,
  short paths, timing-friendly
- `out_last` marks the final word of the block
- `busy` level and one-cycle `done` pulse for the controlling logic
- Active-low asynchronous reset

## Interface

| Port        | Dir | Width | Description |
|-------------|-----|-------|-------------|
| `clk`       | in  | 1     | Clock (rising edge) |
| `rst`       | in  | 1     | Reset, **active low** (0 = in reset) |
| `start`     | in  | 1     | One-cycle pulse: start sending `data_in` |
| `data_in`   | in  | 128   | Block to send. Word *i* = `data_in[32*i +: 32]` |
| `out_data`  | out | 32    | Current word |
| `out_valid` | out | 1     | `out_data` is valid |
| `out_ready` | in  | 1     | Receiver can accept a word |
| `out_last`  | out | 1     | High together with the 4th (last) word |
| `busy`      | out | 1     | High from `start` until the block is finished |
| `done`      | out | 1     | One-cycle pulse after the last word was accepted |

### Word order

```
data_in[127:96]  data_in[95:64]  data_in[63:32]  data_in[31:0]
    word 3           word 2          word 1         word 0   <- sent first
```

## How it works

### Handshake rule

A word is transferred on the rising clock edge where **`out_valid` and
`out_ready` are both 1**. Once `out_valid` is raised, `out_data` and
`out_last` stay stable until that transfer happens, however long the
receiver keeps `out_ready` low.

### State machine

```
            start                    word 3 accepted
  ┌──────┐ ───────▶ ┌──────┐ ───────────────────────▶ ┌──────┐
  │ IDLE │          │ SEND │                           │ DONE │
  └──────┘ ◀────────└──────┘                           └──────┘
     ▲      (stays in SEND while index < 3,               │
     │       index++ on every accepted word)              │
     └────────────────────────────────────────────────────┘
                         after one cycle
```

| State | What happens | Next state |
|-------|--------------|------------|
| `IDLE` | Waits for `start`. On `start`: loads word 0, raises `out_valid` and `busy`, `index = 0`. | `SEND` |
| `SEND` | On each accepted word (`out_valid && out_ready`): loads word `index + 1` and increments `index`. Holds everything while `out_ready = 0`. | `DONE` after word 3 is accepted |
| `DONE` | Pulses `done` for one cycle, clears `busy`. | `IDLE` |

Because the outputs are registered, the next word is loaded **on the same
clock edge** where the current word is accepted, so a receiver that keeps
`out_ready` high gets one word per clock cycle with no gaps.

## Example waveform

Receiver ready only every 3rd cycle (as in the testbench):

```
clk        _/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_
start      __/‾‾‾\______________________________________________________
out_valid  ______/‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾\_________
out_ready  ____/‾‾‾\_______/‾‾‾\_______/‾‾‾\_______/‾‾‾\_______/‾‾‾\____
out_data   ------< W0        >< W1        >< W2        >< W3   >-------
out_last   ___________________________________________/‾‾‾‾‾‾‾‾\______
done       _____________________________________________________/‾‾‾\__
```

## Simulation

The testbench `tb_word_sender.sv` acts as a slow receiver (`out_ready` high
only every 3rd cycle) and checks that:

1. all 4 words arrive, in order, with the expected values
2. `out_last` is high only on the 4th word
3. `out_data` never changes while `out_valid = 1` and `out_ready = 0`
4. `done` arrives, and `out_valid` is low afterwards

### Vivado (xsim)

1. **Add Sources → Add or create design sources** → `word_sender.sv`
2. **Add Sources → Add or create simulation sources** → `tb_word_sender.sv`
3. Right-click `tb_word_sender` → **Set as Top**
4. **Run Simulation → Run Behavioral Simulation**
5. Expected output in the Tcl console:

```
PASS: 4 words sent in order, handshake respected
```

### Verilator (optional)

```sh
verilator --binary --timing --top-module tb_word_sender \
    word_sender.sv tb_word_sender.sv -o sim
./obj_dir/sim
```

## Files

| File | Description |
|------|-------------|
| `word_sender.sv` | The module |
| `tb_word_sender.sv` | Self-checking testbench |
| `README.md` | This document |
| `.gitignore` | Keeps generated Vivado folders out of git |

## Moving the project to another PC

The repository keeps only the `.xpr` and the sources; everything Vivado
regenerates is in `.gitignore`.

1. Make sure all sources live **inside** the project folder (in
   `WordSender.srcs/`). Files added from elsewhere without
   *Copy sources into project* are stored as absolute paths and will be
   missing on the other machine.
2. `git clone` the repository on the new PC and open the `.xpr`.
3. Vivado recreates the run, cache and simulation folders on the first
   simulation or synthesis run.

## Next steps

This module is the "send" half of the Ascon sequencer. The full sequencer
chains several of these phases (key → nonce → associated data → message),
adds a mirrored "receive" side for the ciphertext and tag, and supports
variable lengths with byte-valid masks on the last word.

## License

Personal learning project. Add a license of your choice if you publish it.
