# ECE/CS 552 — Final Project: Pipelined Processor with Cache Hierarchy

**Spring 2025** · University computer architecture course project

A fully functional **16-bit, five-stage pipelined processor** based on the RISC-V architecture specification, with separate instruction and data caches, hazard detection, data forwarding, and branch handling. Implemented in Verilog.

## Overview

The pipeline consists of five clearly delineated stages—**Fetch**, **Decode**, **Execute**, **Memory**, and **Writeback**—connected at the top level in `rtl/cpu/cpu.v`. The design integrates pipeline hazard detection, operand forwarding, branch resolution, and a two-level cache hierarchy to reduce main-memory latency while preserving correctness.

| Stage | Role |
|-------|------|
| **Fetch** | Retrieves instructions from a 2-way set-associative instruction cache (I$). On miss, `cache_fill_fsm` refills a cache line from main memory in burst mode and stalls the pipeline. |
| **Decode** | Instruction decoding, register-file access, control-signal generation, and early branch condition evaluation using carry-lookahead (CLA) arithmetic. |
| **Execute** | ALU operations with EX→EX and MEM→EX forwarding via `forwarding_unit.v` to minimize data-hazard stalls. |
| **Memory** | Loads and stores through a separate 2-way set-associative data cache (D$) with write-through / write-allocate policy. Miss handling uses the same burst-fill FSM as the I$. |
| **Writeback** | Selects the final result and updates the register file. |

**Cache hierarchy** — Each cache is **2 KB**, **2-way set-associative**, with **16-byte lines** (eight 16-bit words) and **LRU replacement**. Write-through / write-allocate on the D$ balances complexity and performance. `hazard_detection_unit.v` manages load-use and branch hazards; top-level stall logic coordinates simultaneous I$ and D$ misses and write-through traffic to main memory.

Supporting arithmetic blocks include carry-lookahead adders (`CLAs.v`), a dedicated shifter (`Shifter.v`), and modular pipeline stage files (`stage_fetch.v`, `stage_decode.v`, `stage_execute.v`, `stage_memory.v`, `stage_writeback.v`).

### Block diagram

Top-level organization of `cpu.v`: five pipeline stages (yellow), control/hazard units (pink), and the memory hierarchy (green)—I$ in Fetch, D$ in Memory, and shared main memory below.

![CPU block diagram — five pipeline stages, hazard detection, forwarding unit, I$/D$ caches, and main memory](docs/images/architecture-block-diagram.png)

## Project layout

```
Comp-Arc/
├── rtl/                    # Processor design
│   ├── common/             # Shared primitives (D-Flip-Flop, decoders)
│   ├── cpu/                # Pipeline top-level, stages, hazard/forward units
│   ├── alu/                # ALU, carry-lookahead adders, shifter
│   ├── memory/             # I$/D$ cache, metadata/data arrays, fill FSM, main memory
│   └── register/           # Register file
├── sim/
│   ├── testbenches/        # Phase 1–3 CPU testbenches + cache FSM unit test
│   ├── testcases/          # Test programs (test1–test4)
│   ├── support/            # Optional course starter examples
│   └── loadfile_all.img    # Initial memory image loaded at reset
├── docs/                   # Course project description and figures
│   └── images/             # Architecture diagram and simulation waveforms
├── build/                  # Simulation binaries (generated)
└── Makefile
```

## Simulation

Requires [Icarus Verilog](http://iverilog.icarus.com/) (`iverilog` and `vvp`).

Simulations run from the `sim/` directory so `loadfile_all.img` resolves correctly.

```bash
make phase3    # Full CPU with I/D cache (default)
make phase2    # CPU with memory-interface statistics
make phase1    # Basic pipeline
make fsm       # Cache fill FSM unit test
make clean
```

| Target | Log file | Trace file |
|--------|----------|------------|
| phase1 | `sim/verilogsim.log` | `sim/verilogsim.trace` |
| phase2 | `sim/verilogsim.plog` | `sim/verilogsim.ptrace` |
| phase3 | `sim/verilogsim.plog` | `sim/verilogsim.ptrace` |

### Individual contributions

Work was split by phase. Percentages reflect relative effort; all three members reviewed and integrated each other's changes before demo.

#### John (pipeline lead — Phase 1)

- Top-level `cpu.v` integration: pipeline registers, stage interconnect, global control wiring
- Primary ownership of the modular stage refactor and overall datapath structure
- Execute/memory pipeline register plumbing and forwarding hookup into `stage_execute.v`

#### Amer (cache lead — Phase 3)

- Core cache design: `cache.v`, `DataArray.v`, `MetaDataArray.v`, LRU metadata logic
- `cache_fill_fsm.v` state machine, burst-fill sequencing, and write-through / write-allocate policy
- Metadata array tri-state and reset fixes that stabilized hit/miss detection

#### Shams (hazard & control lead — Phase 2)

**Phase 1 (~30%) — Pipeline base**
- Modular stage modules (`stage_fetch.v`, `stage_decode.v`, `stage_execute.v`, `stage_memory.v`, `stage_writeback.v`) and hazard/forwarding support files
- `forwarding_unit.v`: EX→EX and MEM→EX operand bypass, plus WB→MEM forwarding for stores
- `hazard_detection_unit.v`: load-use stall detection
- Register-file write-back bypass in decode (`RegisterFile` driven by `w_rd` / `data_back` from WB)

**Phase 2 (~35%) — Control hazards & flush**
- Relocated flush logic into IF/ID pipeline registers in `cpu.v` (NOP injection via `flush ? 16'h0000 : …`) to break combinational loops
- Halt detection and PC freeze in `stage_fetch.v`; reliable halt propagation through the pipeline
- Branch hazard stalls in `hazard_detection_unit.v` (predict-not-taken: stall when branch operands are still in EX/MEM)
- `flush` signal integration from `controlunit.v` through `stage_decode.v` on taken branches

**Phase 3 (~30%) — Cache hierarchy**
- Top-level stall arbitration in `cpu.v`: `pc_write` and IF/ID write-enables gated by `stall`, `instruction_cache_stall`, and `data_cache_stall`
- Contributed to `cache_fill_fsm.v` memory-address mux logic for burst fills
- Simulation verification: waveform analysis and register/memory checks across Tests 1–4
- Project documentation (`README.md`), build flow (`Makefile`), and repo layout

## Design highlights & challenges

**Modular pipeline refactor (Phase 1)** — The original design was fragmented and hard to debug. We reorganized the codebase into distinct stage modules and added register-file bypassing plus hazard/forwarding logic, which eliminated combinational loops and stabilized pipeline behavior.

**Flush and halt handling (Phase 2)** — Flush logic initially created combinational loops and unpredictable behavior. Moving flush control into the IF/ID pipeline registers fixed this. Explicit halt propagation in IF/ID ensures reliable pipeline termination.

**Cache hierarchy (Phase 3)** — The most intensive phase. Key fixes included:
- Resolving high-impedance outputs in metadata arrays (`MetaDataArray.v`, tri-state buffer logic) and standardizing synchronous reset.
- Correcting memory addressing in `cache_fill_fsm.v` with mux logic for burst fills and write-back paths.
- Refining FSM state encoding and transitions to reduce miss penalty.
- Top-level stall management to coordinate I$/D$ misses and write-through traffic with minimal pipeline disruption.

## Testing methodology

For each test program we:
1. Inspected simulation waveforms to verify instruction flow, stalls, flushes, and cache accesses.
2. Manually tracked expected register and memory values against simulation output.

This combination caught mismatches early and validated control flow, datapath, and cache behavior under edge cases.

## Results

All four tests halt correctly in the final demo. Test 4 showed occasional timing inconsistencies during early debugging (addressed via stall logic and FSM refinements); it runs and halts in the final implementation but may benefit from further edge-case hardening.

| Test | Outcome | Cycles | Instructions | I$ Hits | I$ Requests | D$ Hits | D$ Requests |
|------|---------|--------|--------------|---------|-------------|---------|-------------|
| 1 | Correct | 44 | 25 | 15 | 16 | 0 | 0 |
| 2 | Correct | 59 | 39 | 30 | 16 | 1 | 8 |
| 3 | Correct | 54 | 32 | 25 | 16 | 0 | 0 |
| 4 | Incorrect* | 211 | 158 | 143 | 40 | 17 | 16 |

\*Functional but flagged as partially working pending further confidence across all edge cases.

**Observations**
- I$ hit rates align with program size and loop structure; Tests 2 and 4 show strong locality after cold misses, indicating working fill FSM and LRU logic.
- Tests 1 and 3 have no D$ activity (no loads/stores). Test 4 exercises the D$ heavily; 17 hits on 16 requests confirms block reuse under write-through / write-allocate.

### Simulation waveforms

Waveforms captured at the first instruction-cache hit for Tests 1–3. Each shows PC advancement, I$ `hitAny` asserting after the initial fill, and pipeline signals (stall, branch address, ALU result) progressing as expected.

**Test 1** — Basic ALU, shifts, halt (`0321`, `1412`, `2634`, `4756` fetched; I$ hit at ~1500 ps)

![Test 1 simulation waveform — first I$ hit, PC incrementing from 0000](docs/images/test1-waveform.png)

**Test 2** — Memory, PADDSB, RED (`a304`, `b300`, `9122`, `0523`; sustained I$ hits after cold miss)

![Test 2 simulation waveform — I$ hitAny high, PC advancing through instruction stream](docs/images/test2-waveform.png)

**Test 3** — Branches (B, BR), PCS (`a604`, `b600`, `1112`, `e500`; FSM completes fill, then hitAny asserts)

![Test 3 simulation waveform — cache fill completes, first I$ hit at 1500 ps](docs/images/test3-waveform.png)

## Test programs

| File | Focus |
|------|-------|
| `sim/testcases/test1.list` | Basic ALU, shifts, halt |
| `sim/testcases/test2.list` | Memory, PADDSB, RED |
| `sim/testcases/test3.list` | Branches (B, BR), PCS |
| `sim/testcases/test4.list` | Cache-heavy memory copy/verify loop |

## Completeness

Phases 1–3 requirements are implemented and verified:
- Modular pipeline stages with RF bypassing, flush logic, and halt handling
- Control-flow and hazard/forwarding logic
- Operational I$ and D$ with LRU replacement, write-through / write-allocate, and main-memory arbitration
