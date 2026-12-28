# Gõ "make" để xem hướng dẫn.

TBS  = if_stage alu decode immgen ha_pipe hz_fwd br_jump regfile id_stage ex_stage \
       lsu_store lsu_load mem_stage wb_stage sram_uart
NUM  ?= 1000
TEST ?= all
JOBS ?= 4
RTL_F = list_file/list_rtl/list_rtl.f
B      ?= build
VFLAGS ?=
# make all coi TB dưới ngưỡng này là lỗi (chỉ khi TEST=all)
COV_MIN ?= 95

# Không truyền SEED thì tự chọn ngẫu nhiên và in ra, để chạy lại được đúng lần bị lỗi.
ifndef SEED
SEED := $(shell echo $$(( $$(od -An -N2 -tu2 /dev/urandom) + 1 )))
endif

.PHONY: help all lint wave clean $(TBS) core progs riscv-tests cov formal formal-tools synth mutant wave-demo

help:
	@echo "make <tb>          chạy 1 TB (direct + random)"
	@echo "make all           chạy hết 15 TB, in bảng tổng kết"
	@echo "make core PROG=<tên>  chạy 1 chương trình trên cả SoC (sw/prog: $(PROGS))"
	@echo "make progs         chạy hết chương trình trong sw/prog"
	@echo "make riscv-tests   chạy bộ riscv-tests rv32ui (lần đầu cần mạng)"
	@echo "make mutant        cài lỗi vào bản copy của RTL, kiểm tra TB có bắt được không"
	@echo "make wave-demo     vẽ lại 3 ảnh sóng trong docs/img từ mô phỏng thật"
	@echo "make cov           đo code coverage của RTL (15 TB + phần mềm)"
	@echo "make formal        chứng minh hình thức bằng SymbiYosys (thư mục formal/)"
	@echo "make synth         đo Fmax, LUT, FF trên FPGA ECP5 (PROG=<tên> nạp vào IMEM)"
	@echo "make formal-tools  tải Yosys, SymbiYosys, nextpnr, sv2v (khoảng 700MB)"
	@echo "make wave TB=<tb>  mở sóng bằng gtkwave (phải chạy TB trước)"
	@echo "make lint          kiểm tra RTL"
	@echo "make clean         xóa build/"
	@echo ""
	@echo "Tùy chọn: NUM=<số txn random>, mặc định 1000"
	@echo "          TEST=all|direct|random (tb regfile không dùng)"
	@echo "          SEED=<số>, mặc định ngẫu nhiên"
	@echo "          JOBS=<số TB chạy song song của make all>, mặc định 4"
	@echo "TB: $(TBS)"
	@echo "Log: build/<tb>/build.log và build/<tb>/run.log"

all:
	@$(MAKE) --no-print-directory -k $(if $(findstring jobserver,$(MAKEFLAGS)),,-j$(JOBS)) SEED=$(SEED) $(TBS) || true
	@echo ""; echo "===== TỔNG KẾT: NUM=$(NUM) TEST=$(TEST) SEED=$(SEED) ====="; \
	fail=0; for t in $(TBS); do \
	  s=$$(cat $(B)/$$t/status); c=-; \
	  [ "$$s" = BUILD_FAIL ] || c=$$(grep -a TOTAL $(B)/$$t/run.log | tail -1 | grep -oE '[0-9.]+%' | head -1); \
	  printf '%-10s %-11s coverage %s\n' $$t "$$s" "$$c"; \
	  if [ "$$s" = PASS ] && [ "$(TEST)" = all ] && ! echo "$$c" | awk '{exit !($$1+0 >= $(COV_MIN))}'; then \
	    echo "           ^ coverage dưới $(COV_MIN)%"; s=COV_LOW; fi; \
	  [ "$$s" = PASS ] || fail=$$((fail+1)); \
	done; echo "Lỗi: $$fail / $(words $(TBS)) TB"; [ $$fail -eq 0 ]

$(TBS):
	@mkdir -p $(B)/$@ && echo BUILD_FAIL > $(B)/$@/status
	@verilator --binary --timing --assert --trace $(VFLAGS) -Wno-fatal --Mdir $(B)/$@ \
	  --top-module $@_top -f $(RTL_F) -f list_file/list_tb/$@.f > $(B)/$@/build.log 2>&1 \
	  || { echo "$@: LỖI BIÊN DỊCH, xem $(B)/$@/build.log"; grep -A3 '%Error' $(B)/$@/build.log; exit 1; }
	@cd $(B)/$@ && echo FAIL > status && { \
	  ./V$@_top +NUM=$(NUM) +TEST=$(TEST) +verilator+seed+$(SEED) > run.log 2>&1; rc=$$?; \
	  echo "$@: SEED=$(SEED)"; \
	  grep -aE '%Error|\[SB\]|TOTAL|\[FINAL\]' run.log | sed 's/^/$@: /'; \
	  [ $$rc -eq 0 ] && grep -aq 'FUNCTIONAL CHECKING = PASS' run.log && echo PASS > status; }

lint:
	verilator --lint-only -Wall -Wno-fatal -Wno-MULTITOP -Wno-DECLFILENAME -Wno-UNUSED -f $(RTL_F)

wave:
	@[ -n "$(TB)" ] || { echo "Thiếu tên TB, ví dụ: make wave TB=alu"; exit 1; }
	@[ -f $(B)/$(TB)/wave.vcd ] || { echo "Chưa có sóng, hãy chạy: make $(TB)"; exit 1; }
	gtkwave $(B)/$(TB)/wave.vcd $(wildcard docs/$(notdir $(TB)).gtkw)

clean:
	rm -rf build

# ================= Chạy phần mềm trên cả SoC =================
CROSS   ?= riscv64-unknown-elf-
RVFLAGS  = -march=rv32i -mabi=ilp32 -static -nostdlib -ffreestanding -Wl,--no-warn-rwx-segments -T sw/common/link.ld
PROGS    = $(sort $(basename $(notdir $(wildcard sw/prog/*.c sw/prog/*.S))))
PROG    ?= hello
SIM      = $(B)/core/Vcore_top

RVT_DIR  = third_party/riscv-tests
RVT_REV  = d11abcf43810c3f3abcb3e033d4b7de165cd07e7
# Bỏ 2 test: ma_data cần truy cập lệch địa chỉ, fence_i cần ghi được vào IMEM
RV32UI   = simple add addi and andi auipc beq bge bgeu blt bltu bne fence jal jalr \
           lb lbu lh lhu lw ld_st lui or ori sb sh sw st_ld sll slli slt slti sltiu sltu \
           sra srai srl srli sub xor xori

$(SIM): $(shell find RTL TB/tb_core -name '*.sv') $(RTL_F) list_file/list_tb/core.f
	@mkdir -p $(B)/core
	@verilator --binary --timing --assert --trace $(VFLAGS) -Wno-fatal --Mdir $(B)/core --top-module core_top \
	  -f $(RTL_F) -f list_file/list_tb/core.f > $(B)/core/build.log 2>&1 \
	  || { echo "core: LỖI BIÊN DỊCH, xem $(B)/core/build.log"; grep -A3 '%Error' $(B)/core/build.log; exit 1; }

# $(1) = thư mục build, $(2) = file nguồn và cờ riêng: biên dịch, chạy, so UART nếu có $(3)
define run_sw
	@mkdir -p $(1) && rm -f $(1)/run.log $(1)/uart.log && echo BUILD_FAIL > $(1)/status
	@$(CROSS)gcc $(RVFLAGS) $(2) -lgcc -o $(1)/prog.elf
	@$(CROSS)objdump -d $(1)/prog.elf > $(1)/prog.dis
	@$(CROSS)objcopy -O binary -j .text $(1)/prog.elf $(1)/text.bin
	@$(CROSS)objcopy -O binary -j .data $(1)/prog.elf $(1)/data.bin
	@python3 scripts/bin2mem.py $(1)/text.bin $(1)/program.mem
	@python3 scripts/bin2mem.py $(1)/data.bin $(1)/data.mem
	@cd $(1) && echo FAIL > status && { $(abspath $(SIM)) $(SIMARGS) > run.log 2>&1; \
	  grep -aq 'CORE = PASS' run.log && { [ -z "$(3)" ] || cmp uart.log $(CURDIR)/$(3); } && echo PASS > status; }; \
	  echo "$(notdir $(1)): $$(cat status) $$(grep -aoE 'cycles=.*|ma loi.*|TIMEOUT.*' run.log | tr '\n' ' ')"; \
	  grep -q PASS status
endef

prog-%: $(SIM)
	$(call run_sw,$(B)/sw/$*,-O2 -Wall -Isw/common sw/common/crt0.S $(firstword $(wildcard sw/prog/$*.c sw/prog/$*.S)),$(wildcard sw/prog/$*.expect))

rvt-%: $(SIM) $(RVT_DIR)/isa
	$(call run_sw,$(B)/rv32ui/$*,-Isw/riscv_tests_env -I$(RVT_DIR)/isa/macros/scalar $(RVT_DIR)/isa/rv32ui/$*.S,)

core:
	@$(MAKE) --no-print-directory prog-$(PROG) SIMARGS=+TRACE; rc=$$?; cat $(B)/sw/$(PROG)/uart.log 2>/dev/null; exit $$rc

progs:
	@$(MAKE) --no-print-directory -k -j$(JOBS) $(addprefix prog-,$(PROGS))

$(RVT_DIR)/isa:
	@mkdir -p $(RVT_DIR) && cd $(RVT_DIR) && git init -q . \
	  && git fetch -q --depth 1 https://github.com/riscv-software-src/riscv-tests.git $(RVT_REV) && git checkout -q FETCH_HEAD

riscv-tests: $(SIM) $(RVT_DIR)/isa
	@$(MAKE) --no-print-directory -k -j$(JOBS) $(addprefix rvt-,$(RV32UI)) || true
	@p=$$(cat $(B)/rv32ui/*/status | grep -c '^PASS$$'); echo "===== rv32ui: $$p / $(words $(RV32UI)) PASS ====="; [ $$p -eq $(words $(RV32UI)) ]

# ================= Code coverage (dòng và nhánh) =================
cov:
	@mkdir -p build
	@$(MAKE) --no-print-directory all B=build/cov VFLAGS=--coverage-line SEED=$(SEED) > build/cov.log 2>&1 || { tail -20 build/cov.log; exit 1; }
	@$(MAKE) --no-print-directory progs riscv-tests B=build/cov VFLAGS=--coverage-line >> build/cov.log 2>&1 || { tail -20 build/cov.log; exit 1; }
	@verilator_coverage --write-info build/cov/rtl.info $$(find build/cov -name coverage.dat)
	@python3 scripts/cov_report.py build/cov/rtl.info

# ================= Formal (SymbiYosys) =================
# Công cụ: make formal-tools (tải khoảng 500MB), hoặc trỏ OSS / SV2V tới bản có sẵn
OSS     ?= third_party/oss_dl/oss-cad-suite
SV2V    ?= third_party/sv2v/sv2v-Linux/sv2v
FV      ?= hazard forward regfile core
FV_RTL   = RTL/PKG/isa_pkg.sv RTL/PKG/ctrl_pkg.sv RTL/PKG/core_pkg.sv
FV_hazard  = RTL/CORE/ID_STAGE/hazard.sv formal/hazard_fv.sv
FV_forward = RTL/CORE/ID_STAGE/forward_id.sv RTL/CORE/EX_STAGE/forward_ex.sv formal/forward_fv.sv
FV_regfile = RTL/CORE/ID_STAGE/regfile.sv formal/regfile_fv.sv
FV_core    = $(filter-out RTL/PKG/% RTL/CORE/IF_STAGE/imem.sv,$(shell grep -oE '^RTL/(CORE|DUT)/.*' $(RTL_F))) RTL/TOP/riscv_core.sv

formal:
	@[ -x $(OSS)/bin/sby ] && [ -x $(SV2V) ] || { echo "Thiếu công cụ, chạy: make formal-tools"; exit 1; }
	@$(MAKE) --no-print-directory -k -j$(JOBS) $(addprefix fv-,$(FV))
	@echo "===== $$(cat $(patsubst %,build/formal/%.v,$(FV)) | grep -cw assert) property trên $(words $(FV)) khối: PASS ====="

fv-%:
	@mkdir -p build/formal
	@$(SV2V) -DFORMAL --exclude=assert $(FV_RTL) $(FV_$*) > build/formal/$*.v
	@PATH="$(abspath $(OSS))/bin:$$PATH" sby -f -d build/formal/$* formal/rv.sby $* > build/formal/$*.log 2>&1; rc=$$?; \
	  echo "formal $*: $$(grep -oE 'DONE \([A-Z]+' build/formal/$*.log | cut -c7-)"; \
	  [ $$rc -eq 0 ] || { grep -E 'ERROR|Assert failed|counterexample|failed assertion' build/formal/$*.log; exit 1; }

formal-tools:
	@mkdir -p third_party/oss_dl third_party/sv2v
	curl -sSfL https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-28/oss-cad-suite-linux-x64-20261228.tgz | tar xz -C third_party/oss_dl
	curl -sSfL -o third_party/sv2v/sv2v.zip https://github.com/zachjs/sv2v/releases/download/v0.0.13/sv2v-Linux.zip
	cd third_party/sv2v && python3 -I -m zipfile -e sv2v.zip . && chmod +x sv2v-Linux/sv2v

# ================= Tổng hợp và đo Fmax (Yosys + nextpnr, Lattice ECP5-85K) =================
SYN      = build/synth
SYN_FREQ ?= 50
SEEDS    ?= 1 2 3

synth: prog-$(PROG)
	@[ -x $(OSS)/bin/nextpnr-ecp5 ] && [ -x $(SV2V) ] || { echo "Thiếu công cụ, chạy: make formal-tools"; exit 1; }
	@mkdir -p $(SYN)
	@$(SV2V) -DSYNTHESIS $(shell grep -oE '^RTL/.*' $(RTL_F)) > $(SYN)/top.v
	@head -n 1024 build/sw/$(PROG)/program.mem > $(SYN)/program.mem
	@echo "synth: riscv_top, ECP5-85K speed 6, IMEM = $(PROG)"
	@cd $(SYN) && PATH="$(abspath $(OSS))/bin:$$PATH" yosys -q -l yosys.log \
	  -p "read_verilog -sv top.v; synth_ecp5 -top riscv_top -json top.json; tee -o stat.txt stat" > /dev/null \
	  || { echo "LỖI TỔNG HỢP, xem $(SYN)/yosys.log"; exit 1; }
	@$(MAKE) --no-print-directory -j$(JOBS) $(addprefix pnr-,$(SEEDS))
	@python3 scripts/synth_report.py $(SYN) $(SEEDS)

pnr-%:
	@cd $(SYN) && PATH="$(abspath $(OSS))/bin:$$PATH" nextpnr-ecp5 --85k --package CABGA756 --speed 6 --json top.json \
	  --freq $(SYN_FREQ) --seed $* --lpf-allow-unconstrained --timing-allow-fail > pnr_$*.log 2>&1 \
	  || { echo "LỖI ĐẶT VÀ ĐI DÂY, xem $(SYN)/pnr_$*.log"; exit 1; }

# ================= Cài lỗi và ảnh sóng =================
mutant:
	@python3 scripts/mutant.py $(JOBS)

wave-demo:
	@$(MAKE) --no-print-directory core PROG=wave_demo
	@python3 scripts/wave_svg.py build/sw/wave_demo docs/img
