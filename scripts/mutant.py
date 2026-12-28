#!/usr/bin/env python3
"""Cài từng lỗi vào bản copy của RTL rồi chạy test, để kiểm tra testbench có bắt được không.

RTL gốc không bị sửa, mọi thứ nằm trong build/mutant/<tên>/.
"""
import os
import pathlib
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "mutant"

# tên, mô tả, file, đoạn gốc, đoạn lỗi, lệnh make, file trạng thái
MUTANTS = [
    ("sra_thanh_srl", "SRA dịch như SRL", "RTL/CORE/EX_STAGE/alu.sv",
     "$signed(A) >>> B[4:0]", "A >> B[4:0]", "alu", "alu/status"),
    ("bo_load_use_stall", "Bỏ stall khi load-use", "RTL/CORE/ID_STAGE/hazard.sv",
     "br2load_mem || alu2load;", "br2load_mem;", "hz_fwd", "hz_fwd/status"),
    ("dao_uu_tien_forward", "Forward WB được ưu tiên hơn MEM", "RTL/CORE/EX_STAGE/forward_ex.sv",
     "                for_ex_a_o = RD_MEM;",
     "                for_ex_a_o = (for_info_wb_i.reg_en && for_info_wb_i.rd_addr == rs1_addr_i) ? RD_WB : RD_MEM;",
     "hz_fwd", "hz_fwd/status"),
    ("bo_write_through", "Regfile bỏ write-through ở cổng rs1", "RTL/CORE/ID_STAGE/regfile.sv",
     "wb_valid && (wb_i.rd_addr == rs1_addr_i)", "1'b0", "regfile", "regfile/status"),
    ("jal_forward_sai", "JAL/JALR forward địa chỉ đích thay vì pc+4", "RTL/TOP/riscv_core.sv",
     "(reg_mem.wb_ctrl.sel_wb == PC4_MEM) ? reg_mem.pc_4 : reg_mem.alu", "reg_mem.alu",
     "prog-link_fwd", "sw/link_fwd/status"),
]


def run(mutant):
    name, desc, path, old, new, target, status = mutant
    work = OUT / name
    for item in ("RTL", "TB", "sw", "scripts", "list_file"):
        shutil.copytree(ROOT / item, work / item, dirs_exist_ok=True)
    shutil.copy2(ROOT / "Makefile", work)
    source = (work / path).read_text()
    if source.count(old) != 1:
        return name, desc, target, "KHÔNG CÀI ĐƯỢC LỖI (RTL đã đổi, sửa scripts/mutant.py)"
    (work / path).write_text(source.replace(old, new))

    env = {k: v for k, v in os.environ.items() if k not in ("MAKEFLAGS", "MFLAGS", "MAKEOVERRIDES", "B")}
    with open(work / "mutant.log", "w") as log:
        subprocess.run(["make", target, "SEED=1"], cwd=work, env=env, stdout=log, stderr=subprocess.STDOUT)
    result = (work / "build" / status).read_text().strip()
    return name, desc, target, {"FAIL": "BẮT ĐƯỢC", "PASS": "BỎ SÓT"}.get(result, result)


with ThreadPoolExecutor(int(sys.argv[1]) if len(sys.argv) > 1 else 4) as pool:
    results = list(pool.map(run, MUTANTS))

caught = 0
for name, desc, target, result in results:
    caught += result == "BẮT ĐƯỢC"
    print(f"{result:10} {name:22} make {target:14} {desc}")
print(f"===== Bắt được {caught}/{len(results)} lỗi =====")
sys.exit(caught != len(results))
