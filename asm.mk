# EECS 151 checkpoint 2, local Verilator flow. Save as asm.mk in the project root.
# make -f asm.mk asm-hex test_asm=simple    # assembly only, no RTL build
# make -f asm.mk runtest test_asm=addi      # one test
# make -f asm.mk runtest test_asm=all       # course assembly suite
# Optional: add "include asm.mk" at the bottom of Makefile.local.

test_asm ?= simple
MAX_CYCLES ?= 50000
VERILATOR ?= verilator
PYTHON ?= python3
ASM_PREFIX ?= $(shell for p in riscv64-elf riscv64-unknown-elf riscv32-unknown-elf riscv64-linux-gnu; do command -v $$p-gcc >/dev/null 2>&1 && { echo $$p; break; }; done)
ASM_DIR := tests/asm
ASM_ISA := $(ASM_DIR)/riscv-tests/isa
ASM_BUILD := build/asm
ASM_HARNESS := $(ASM_BUILD)/riscv_test_harness.sv
ASM_EXE := $(ASM_BUILD)/obj/VrocketTestHarness
ASM_MK := $(lastword $(MAKEFILE_LIST))
ASM_SUITE := simple addi add andi and auipc beq bge bgeu blt bltu bne jal jalr \
             lb lbu lh lhu lui lw ori or sb sh slli sll slti sltiu slt sltu \
             srai sra srli srl sub sw xori xor
ASM_NAMES := $(patsubst %.out,%,$(test_asm))
ifeq ($(ASM_NAMES),all)
ASM_NAMES := $(ASM_SUITE)
endif
ASM_HEX := $(addprefix $(ASM_BUILD)/,$(addsuffix .hex,$(ASM_NAMES)))
ASM_SRCS := src/Opcode_pkg.sv src/ALUop_pkg.sv src/const_pkg.sv src/control_pkg.sv \
            src/PC.sv src/PCAdder.sv src/Register.sv src/mux4.sv src/RegFile.sv \
            src/ImmGen.sv src/BranchComp.sv src/ALUdec.sv src/ALU.sv src/CSR.sv \
            src/ControlLogic.sv src/LoadConverter.sv \
            src/Riscv151.sv src/no_cache_mem.sv src/Memory151.sv \
            src/ExtMemModel.sv src/riscv_top.sv
.PHONY: runtest asm-hex asm-build asm-force
asm-hex: $(ASM_HEX)
asm-build: $(ASM_EXE)

# Reassemble selected programs so changes in shared headers are always picked up.
# CPU reset byte address 0x2000 corresponds to 512 rows of 16 bytes each.
$(ASM_BUILD)/%.hex: $(ASM_ISA)/rv32ui/%.S asm-force
	@test -n "$(ASM_PREFIX)" || { echo "Install the cross compiler with brew install riscv64-elf-gcc"; exit 1; }
	@mkdir -p "$(ASM_BUILD)"
	$(ASM_PREFIX)-gcc -march=rv32i_zicsr -mabi=ilp32 -mcmodel=medany \
		-static -nostdlib -nostartfiles -fno-pic -fno-pie -Wl,--build-id=none \
		-T $(ASM_DIR)/env_151/link.ld -I$(ASM_DIR)/env_151 \
		-I$(ASM_DIR)/riscv-tests/env -I$(ASM_ISA)/macros/scalar "$<" -o "$(@:.hex=.elf)"
	$(ASM_PREFIX)-objdump -D -M numeric "$(@:.hex=.elf)" > "$(@:.hex=.dump)"
	$(ASM_PREFIX)-objcopy -O binary "$(@:.hex=.elf)" "$(@:.hex=.bin)"
	@$(PYTHON) -c 'from pathlib import Path; import sys; b=Path(sys.argv[1]).read_bytes(); assert b, "Empty binary"; b=bytes(0x2000)+b+bytes(-len(b)%16); Path(sys.argv[2]).write_text("".join(b[i:i+16][::-1].hex()+"\n" for i in range(0,len(b),16)))' "$(@:.hex=.bin)" "$@"
	@echo "Ready: $@"

# Drop the unused VCS random seed in a generated copy. Leave DEBUG off to
# avoid VCS-specific VPD tasks. The original course harness stays untouched.
$(ASM_HARNESS): src/riscv_test_harness.sv $(ASM_MK)
	@mkdir -p "$(ASM_BUILD)"
	sed '/get_initial_random_seed/d' "$<" > "$@"

$(ASM_EXE): $(ASM_SRCS) $(ASM_HARNESS) $(ASM_MK)
	@mkdir -p "$(ASM_BUILD)/obj"
	$(VERILATOR) --binary --timing --assert --timescale 1ns/1ps \
		-Wno-fatal -Wno-TIMESCALEMOD -Dno_cache_mem -DCLOCK_PERIOD=20 \
		--top-module rocketTestHarness --Mdir $(ASM_BUILD)/obj \
		$(ASM_SRCS) $(ASM_HARNESS)

# The supplied harness uses $$finish even on failure. Check its printed verdict.
runtest: asm-hex asm-build
	@set -e; failed=0; total=0; \
	for name in $(ASM_NAMES); do \
		log="$(ASM_BUILD)/$$name.log"; total=$$((total+1)); \
		if "$(ASM_EXE)" "+loadmem=$(ASM_BUILD)/$$name.hex" "+max-cycles=$(MAX_CYCLES)" >"$$log" 2>&1 \
		   && grep -Fq '*** PASSED ***' "$$log" && ! grep -Fq '*** FAILED ***' "$$log"; then \
			echo "PASS $$name"; \
		else \
			echo "FAIL $$name (see $$log)"; tail -n 6 "$$log"; failed=$$((failed+1)); \
		fi; \
	done; echo "$$((total-failed))/$$total passed"; test "$$total" -gt 0 && test "$$failed" -eq 0
