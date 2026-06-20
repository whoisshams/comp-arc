IVERILOG ?= iverilog
VVP      ?= vvp

RTL_SRCS := \
	rtl/common/D-Flip-Flop.v \
	rtl/common/decoders.v \
	rtl/cpu/cpu.v \
	rtl/cpu/controlunit.v \
	rtl/cpu/forwarding_unit.v \
	rtl/cpu/hazard_detection_unit.v \
	rtl/cpu/stage_decode.v \
	rtl/cpu/stage_execute.v \
	rtl/cpu/stage_fetch.v \
	rtl/cpu/stage_memory.v \
	rtl/cpu/stage_writeback.v \
	rtl/alu/ALU.v \
	rtl/alu/CLAs.v \
	rtl/alu/Shifter.v \
	rtl/memory/cache.v \
	rtl/memory/cache_fill_fsm.v \
	rtl/memory/DataArray.v \
	rtl/memory/MetaDataArray.v \
	rtl/memory/multicycle_memory.v \
	rtl/register/registerfile.v

.PHONY: all phase1 phase2 phase3 fsm clean

all: phase3

phase1:
	@mkdir -p build
	$(IVERILOG) -g2012 -o build/phase1.vvp $(RTL_SRCS) sim/testbenches/phase1_testbench.v
	cd sim && $(VVP) ../build/phase1.vvp

phase2:
	@mkdir -p build
	$(IVERILOG) -g2012 -o build/phase2.vvp $(RTL_SRCS) sim/testbenches/phase2_testbench.v
	cd sim && $(VVP) ../build/phase2.vvp

phase3:
	@mkdir -p build
	$(IVERILOG) -g2012 -o build/phase3.vvp $(RTL_SRCS) sim/testbenches/phase3_testbench.v
	cd sim && $(VVP) ../build/phase3.vvp

fsm:
	@mkdir -p build
	$(IVERILOG) -g2012 -o build/fsm.vvp \
		rtl/common/D-Flip-Flop.v \
		rtl/alu/CLAs.v \
		rtl/memory/cache_fill_fsm.v \
		sim/testbenches/cache_fill_fsm_tb.v
	cd sim && $(VVP) ../build/fsm.vvp

clean:
	rm -rf build
	rm -f sim/verilogsim.log sim/verilogsim.trace sim/verilogsim.plog sim/verilogsim.ptrace
