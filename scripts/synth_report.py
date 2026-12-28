#!/usr/bin/env python3
"""In Fmax và tài nguyên từ log của Yosys và nextpnr: synth_report.py <thư mục> <seed>..."""
import re
import sys

out, seeds = sys.argv[1], sys.argv[2:]
stat = open(f"{out}/stat.txt").read()


def cells(name):
    found = re.findall(rf"^\s*(\d+)\s+(?:[\d.e+-]+\s+)?{name}\s*$", stat, re.M)
    return int(found[-1]) if found else 0


fmax = []
for seed in seeds:
    log = open(f"{out}/pnr_{seed}.log").read()
    found = re.findall(r"Max frequency for clock.*?: ([\d.]+) MHz", log)
    if not found:
        sys.exit(f"Không có Fmax, xem {out}/pnr_{seed}.log")
    fmax.append(float(found[-1]))          # dòng cuối là sau khi đi dây
    print(f"  seed {seed}: Fmax = {fmax[-1]:.2f} MHz")

worst = min(fmax)
print(f"  LUT4 = {cells('LUT4')}   FF = {cells('TRELLIS_FF')}   LUTRAM = {cells('TRELLIS_DPR16X4')}")
print(f"===== Fmax = {worst:.2f} MHz (thấp nhất trong {len(fmax)} seed), chu kỳ {1000 / worst:.2f} ns =====")
