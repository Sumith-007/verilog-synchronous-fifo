# Synchronous FIFO Design in Verilog

## Project Overview

This project implements an 8-bit wide, 8-entry synchronous FIFO (First-In First-Out) using Verilog HDL.

A FIFO is a storage structure in which data is read in the same order in which it was written. It is commonly used in digital systems to buffer data between modules operating at different rates.

## Design Specifications

| Parameter | Specification |
|---|---|
| Architecture | Synchronous FIFO |
| Data Width | 8 bits |
| FIFO Depth | 8 entries |
| Total Capacity | 64 bits |
| Clock | Single rising-edge clock |
| Reset | Active-high synchronous reset |
| Pointer Type | Binary |
| Pointer Width | 4 bits |
| Read Operation | Registered output |
| Full Detection | Extra-bit pointer technique |
| Empty Detection | Pointer equality |

## Architecture

The FIFO consists of:

- **Memory:** An 8 × 8 register array that stores data.
- **Write Pointer:** Identifies the next memory location for writing.
- **Read Pointer:** Identifies the next memory location for reading.
- **Full Flag:** Indicates that all eight entries are occupied.
- **Empty Flag:** Indicates that no valid entries are available.
- **Control Logic:** Accepts or rejects read and write requests based on FIFO status.

The memory locations are reused in a circular manner. The data itself is not shifted when an entry is read.

## Pointer and Status Logic

Both pointers are 4 bits wide.

- The lower 3 bits select one of the eight memory locations.
- The additional most significant bit tracks pointer wraparound.

**Empty condition:**

`wr_ptr == rd_ptr`

**Full condition:**

`wr_ptr[3] != rd_ptr[3]` and `wr_ptr[2:0] == rd_ptr[2:0]`

This extra-bit technique distinguishes a completely full FIFO from an empty FIFO, even when both pointers have the same memory address.

## Read and Write Operations

- A write is accepted when `wr_en = 1` and `full = 0`.
- A read is accepted when `rd_en = 1` and `empty = 0`.
- Both operations occur on the rising edge of the clock.
- The read output is registered and holds its previous value when no valid read occurs.
- Simultaneous read and write operations are supported.

At the full boundary, a simultaneous read/write request accepts the read but rejects the write.

At the empty boundary, a simultaneous read/write request accepts the write but rejects the read. The newly written data can be read in a subsequent cycle.

## Reset Behavior

The design uses an active-high synchronous reset.

When reset is asserted at a rising clock edge:

- Read pointer is cleared.
- Write pointer is cleared.
- Output register is cleared.
- FIFO status becomes empty.

The memory array is not reset. Its contents are invalid while the FIFO is empty and are overwritten as new data is written.

## Verification

The design was simulated using Icarus Verilog.

The testbench verifies the following scenarios:

1. Initial empty condition
2. Basic write and read operations
3. Full detection and overflow protection
4. Empty detection and underflow protection
5. Pointer wraparound and circular buffer reuse
6. Simultaneous read and write
7. Full FIFO boundary behavior
8. Empty FIFO boundary behavior
9. Output hold behavior
10. Reset during operation

**Simulation Result:** All 10 test scenarios passed.

## Tools Used

- Verilog HDL
- Icarus Verilog
- GTKWave
- Visual Studio Code

## Project Files

```text
FIFO/
├── synchronous_fifo.v
├── synchronous_fifo_tb.v
├── README.md
└── fifo_waveform.png
```

## Running the Simulation

Compile the design and testbench:

```bash
iverilog -g2012 -o fifo.out synchronous_fifo.v synchronous_fifo_tb.v
```

Run the simulation:

```bash
vvp fifo.out
```

View the waveform:

```bash
gtkwave fifo.vcd
```

## Learning Outcomes

Through this project, I explored:

- FIFO architecture and data buffering
- Memory arrays and pointer-based control
- Circular buffer implementation
- Full and empty flag generation
- Pointer wraparound
- Simultaneous read/write behavior
- Synchronous reset design
- RTL simulation and waveform verification

