
# ASIC Project Local Command 

## 1. Project Directory

```bash
cd ~/Documents/eecs151-asic-project-sp26
```

## 2. RTL Simulation

### 2.1 ALU Simulation

Generate test vectors:

```bash
cd tests
python3 ALUTestGen.py
cd ..
```

Compile and run:

```bash
make -f Makefile.local sim-rtl
```

View waveform:

```bash
surfer build/alu/alu.vcd
```

### 2.2 Register File Simulation

Compile:

```bash
verilator --binary --timing --trace-vcd \
  -Wno-fatal \
  -Wno-TIMESCALEMOD \
  --top-module tb_RegFile \
  --Mdir build/regfile \
  src/Opcode_pkg.sv \
  src/const_pkg.sv \
  src/RegFile.sv \
  src/tb_RegFile.sv
```

Run simulation and view the tb result:

```bash
cd build/regfile
./Vtb_RegFile
```

View waveform:

```bash
surfer RegFile.vcd
```

Return to project root:

```bash
cd ../..
```

### 2.3 CSR Simulation


### 2.4 Immediate Generator Simulation


### 2.5 Branch Comparator Simulation


### 2.6 Full CPU Simulation


## 3. Cache Simulation


## 4. Logic Synthesis — Yosys


## 5. Static Timing Analysis — OpenSTA


## 6. Physical Design — OpenROAD


## 7. Gate-Level Simulation


## 8. Git Commands

Check repository status:

```bash
git status
```

Stage files:

```bash
git add src/RegFile.sv src/tb_RegFile.sv
```

Commit changes:

```bash
git commit -m 'Implement and verify register file'
```

Push to GitHub:

```bash
git push origin main
```

## 9. Tool Version Checks

```bash
verilator --version
yosys -V
openroad -version
surfer --version
```
