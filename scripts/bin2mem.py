#!/usr/bin/env python3
"""Đổi file nhị phân little-endian sang file hex 32 bit cho $readmemh."""
import sys

WORDS = 4096  # 16KB, khớp TB/tb_core/core_top.sv

src, dst = sys.argv[1:3]
data = open(src, "rb").read()
data += b"\0" * (-len(data) % 4)
words = [int.from_bytes(data[i:i + 4], "little") for i in range(0, len(data), 4)]
if len(words) > WORDS:
    sys.exit(f"{src}: {len(words)} word, vượt quá {WORDS}")
words += [0] * (WORDS - len(words))
with open(dst, "w") as f:
    f.writelines(f"{w:08x}\n" for w in words)
