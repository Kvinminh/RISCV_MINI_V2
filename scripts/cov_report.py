#!/usr/bin/env python3
"""In code coverage theo từng file RTL và các dòng chưa chạy (đọc file lcov .info)."""
import collections
import sys

hits = collections.defaultdict(lambda: collections.defaultdict(int))
cur = None
for line in open(sys.argv[1]):
    line = line.strip()
    if line.startswith("SF:"):
        path = line[3:]
        cur = path[path.index("RTL/"):] if "RTL/" in path else None
    elif cur and line.startswith("DA:"):
        num, cnt = line[3:].split(",")[:2]
        hits[cur][int(num)] += int(cnt)

total = covered = 0
for name in sorted(hits):
    lines = hits[name]
    miss = sorted(n for n, c in lines.items() if c == 0)
    total += len(lines)
    covered += len(lines) - len(miss)
    print(f"{name:42} {100 * (len(lines) - len(miss)) / len(lines):6.1f}%"
          + (f"  chưa chạy: {miss}" if miss else ""))
if not total:
    sys.exit("Không có dữ liệu coverage của RTL")
print(f"===== RTL: {covered}/{total} dòng = {100 * covered / total:.1f}% =====")
