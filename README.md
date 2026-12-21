# EECS 151 ASIC Project (Spring 2026)
## RV32I 3-Stage Pipelined CPU — RTL-to-GDSII ASIC Design

A 32-bit RISC-V (RV32I) 3-stage pipelined CPU design using **SystemVerilog**.

This project is based on UC Berkeley's [**EECS 151/251A ASIC Design Project (Spring 2026)**](https://inst.eecs.berkeley.edu/~eecs151/sp26/static/asic/project/). As part of my self-study, I am implementing a **3-stage pipelined RISC-V processor** and developing a local **RTL-to-GDSII design flow** with open-source EDA tools, covering RV32I microarchitecture design, SystemVerilog RTL , functional verification, cache design, logic synthesis, and physical design targeting the **SkyWater 130 nm (SKY130) PDK**.

The CPU core has passed 38/38 RISC-V assembly tests in RTL simulation, covering all 39 instructions.

**Friendly Reminder:** For UCB EECS-registered student, please don't copy my work or use this repo as reference. Since not officially enrolled in UC Berkeley EECS 151, I'm not able to connect to EECS server and use commercial tools. Instead, I use open-source tools to meet original project requirements.

## CPU Pipeline Diagram

![3-Stage CPU Pipeline](pipeline_diagram.png)

## CPU Configuration

| Specification | Configuration |
|---|---|
| HDL | SystemVerilog |
| ISA | RV32I |
| Microarchitecture | 3-stage in-order pipeline |
| Stage 0 | Instruction Fetch (IF) |
| Stage 1 | Instruction Decode & Execution (ID/EX) |
| Stage 2 | Memory Access & Write-Back (MEM/WB) |
| Data Width | 32 bits |
| Address Width | 32 bits |
| Instruction Width | 32 bits |
| Register File | 32 × 32-bit, 2R1W |
| Reset Address | `0x00002000` |
| Supported Instructions | 39 instructions (37 RV32I + 2 CSR write instructions) |
| Instruction Formats | R, I, S, B, U, J, CSR |
| Memory Architecture | Separate instruction and data memory interfaces |
| Memory Access | Synchronous read and write |
| Memory Access Width | Byte (8-bit), Halfword (16-bit), Word (32-bit) |
| Data Hazard Handling | Data forwarding |
| Control Hazard Handling | Pipeline flushing |
| Branch Prediction | Static predict-not-taken |
| CSR Address | `0x51E` (tohost) |

## RTL Components and Testbenches

### Top-Level Design

| Component | RTL | Testbench |
|---|---|---|
| System Top | [riscv_top.sv](src/riscv_top.sv) | [riscv_test_harness.sv](src/riscv_test_harness.sv) |
| CPU Core | [Riscv151.sv](src/Riscv151.sv) | [Assembly Tests](tests/asm/) |

### Stage 0 — IF

| Component | RTL | Testbench |
|---|---|---|
| Program Counter | [PC.sv](src/PC.sv) | — |
| PC Adder | [PCAdder.sv](src/PCAdder.sv) | — |
| IMEM Interface | [Memory151.sv](src/Memory151.sv) | — |

### Stage 1 — ID & EX

| Component | RTL | Testbench |
|---|---|---|
| Register File | [RegFile.sv](src/RegFile.sv) | [RegFile_tb.sv](src/RegFile_tb.sv) |
| Immediate Generator | [ImmGen.sv](src/ImmGen.sv) | [ImmGen_tb.sv](src/ImmGen_tb.sv) |
| Control Logic | [ControlLogic.sv](src/ControlLogic.sv) | [ControlLogic_tb.sv](src/ControlLogic_tb.sv) |
| ALU Decoder | [ALUdec.sv](src/ALUdec.sv) | [ALUTestVectorTestbench.sv](src/ALUTestVectorTestbench.sv) |
| Arithmetic Logic Unit | [ALU.sv](src/ALU.sv) | [ALUTestbench.sv](src/ALUTestbench.sv), [ALUTestVectorTestbench.sv](src/ALUTestVectorTestbench.sv) |
| Branch Comparator | [BranchComp.sv](src/BranchComp.sv) | [BranchComp_tb.sv](src/BranchComp_tb.sv) |
| Data Forwarding Logic | [ControlLogic.sv](src/ControlLogic.sv) | [ControlLogic_tb.sv](src/ControlLogic_tb.sv) |
| Data Memory Interface | [Memory151.sv](src/Memory151.sv) | — |
| DMEM Interface & Write Mask | [Riscv151.sv](src/Riscv151.sv) | — |

### Stage 2 — MEM & WB

| Component | RTL | Testbench |
|---|---|---|
| Load Data Converter | [LoadConverter.sv](src/LoadConverter.sv) | — |
| Write-Back Multiplexer | [mux4.sv](src/mux4.sv) | — |
| Control and Status Register | [CSR.sv](src/CSR.sv) | — |

### Shared Components

| Component | RTL | Testbench |
|---|---|---|
| Pipeline Register | [Register.sv](src/Register.sv) | — |
| 4-to-1 Multiplexer | [mux4.sv](src/mux4.sv) | — |
| Uncached Memory Model | [no_cache_mem.sv](src/no_cache_mem.sv) | — |
| External Memory Model | [ExtMemModel.sv](src/ExtMemModel.sv) | — |

### SystemVerilog Packages

| Package | Source |
|---|---|
| Global Design Constants | [const_pkg.sv](src/const_pkg.sv) |
| Instruction Opcodes & Function Codes | [Opcode_pkg.sv](src/Opcode_pkg.sv) |
| ALU Operations | [ALUop_pkg.sv](src/ALUop_pkg.sv) |
| Control Logic Signals | [control_pkg.sv](src/control_pkg.sv) |
