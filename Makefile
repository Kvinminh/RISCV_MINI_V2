# Gõ "make" để xem hướng dẫn.

TBS  = if_stage alu decode immgen ha_pipe hz_fwd br_jump regfile id_stage ex_stage \
       lsu_store lsu_load mem_stage wb_stage sram_uart
NUM  ?= 1000
TEST ?= all
JOBS ?= 4
RTL_F = list_file/list_rtl/list_rtl.f

# Không truyền SEED thì tự chọn ngẫu nhiên và in ra, để chạy lại được đúng lần bị lỗi.
ifndef SEED
SEED := $(shell echo $$(( $$(od -An -N2 -tu2 /dev/urandom) + 1 )))
endif

.PHONY: help all lint wave clean $(TBS)

help:
	@echo "make <tb>          chạy 1 TB (direct + random)"
	@echo "make all           chạy hết 15 TB, in bảng tổng kết"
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
	  s=$$(cat build/$$t/status); c=-; \
	  [ "$$s" = BUILD_FAIL ] || c=$$(grep -a TOTAL build/$$t/run.log | tail -1 | grep -oE '[0-9.]+%' | head -1); \
	  printf '%-10s %-11s coverage %s\n' $$t "$$s" "$$c"; \
	  [ "$$s" = PASS ] || fail=$$((fail+1)); \
	done; echo "Lỗi: $$fail / $(words $(TBS)) TB"; [ $$fail -eq 0 ]

$(TBS):
	@mkdir -p build/$@ && echo BUILD_FAIL > build/$@/status
	@verilator --binary --timing --assert --trace -Wno-fatal --Mdir build/$@ \
	  --top-module $@_top -f $(RTL_F) -f list_file/list_tb/$@.f > build/$@/build.log 2>&1 \
	  || { echo "$@: LỖI BIÊN DỊCH, xem build/$@/build.log"; grep -A3 '%Error' build/$@/build.log; exit 1; }
	@cd build/$@ && echo FAIL > status && { \
	  ./V$@_top +NUM=$(NUM) +TEST=$(TEST) +verilator+seed+$(SEED) > run.log 2>&1; rc=$$?; \
	  echo "$@: SEED=$(SEED)"; \
	  grep -aE '%Error|\[SB\]|TOTAL|\[FINAL\]' run.log | sed 's/^/$@: /'; \
	  [ $$rc -eq 0 ] && grep -aq 'FUNCTIONAL CHECKING = PASS' run.log && echo PASS > status; }

lint:
	verilator --lint-only -Wall -Wno-fatal -Wno-MULTITOP -Wno-DECLFILENAME -Wno-UNUSED -f $(RTL_F)

wave:
	@[ -n "$(TB)" ] || { echo "Thiếu tên TB, ví dụ: make wave TB=alu"; exit 1; }
	@[ -f build/$(TB)/wave.vcd ] || { echo "Chưa có sóng, hãy chạy: make $(TB)"; exit 1; }
	gtkwave build/$(TB)/wave.vcd

clean:
	rm -rf build
