#!/usr/bin/env python3
"""Vẽ ảnh sóng SVG từ VCD của sw/prog/wave_demo.S: wave_svg.py <thư mục build> <thư mục ảnh>"""
import html
import re
import sys

BUILD, OUT = sys.argv[1:3]
CORE = "core_top.dut.u_core."
# tín hiệu cần đọc
SIG = {
    "clk": CORE + "clk",
    "if_pc": CORE + "u_if_stage.pc_cur",
    "id": CORE + "reg_id", "ex": CORE + "reg_ex", "mem": CORE + "reg_mem", "wb": CORE + "reg_wb",
    "stall": CORE + "u_id_stage.u_hazard.need_stall",
    "flush": CORE + "u_if_id_reg.if_id_flush_i",
    "fa": CORE + "u_ex_stage.for_ex_a", "fb": CORE + "u_ex_stage.for_ex_b",
    "A": CORE + "u_ex_stage.A", "B": CORE + "u_ex_stage.B", "alu": CORE + "u_ex_stage.alu_result",
}
# bit cao nhất của pc_4 tính từ đầu struct (xem core_pkg.sv); pc_4 == 0 nghĩa là bubble
PC4_SKIP = {"id": 32, "ex": 36, "mem": 3, "wb": 0}
FWD = {0: "regfile", 1: "MEM", 2: "WB"}

SCENES = [
    ("load_use", "Load-use: stall 1 chu kỳ, chèn bubble vào EX", 6, "stall",
     [("stall", "bit"), ("fa", "fwd"), ("A", "num"), ("alu", "num")]),
    ("forwarding", "Forwarding: EX lấy toán hạng từ MEM và WB", 7, None,
     [("fa", "fwd"), ("fb", "fwd"), ("A", "num"), ("B", "num"), ("alu", "num")]),
    ("branch_taken", "Branch taken: xóa lệnh nạp nhầm, nhảy tới đích", 6, "flush",
     [("flush", "bit")]),
]
LABEL = {"stall": "stall", "flush": "flush IF/ID", "fa": "nguồn rs1 (EX)", "fb": "nguồn rs2 (EX)",
         "A": "ALU A", "B": "ALU B", "alu": "ALU kết quả"}


def read_vcd(path):
    """Trả về danh sách giá trị của mọi tín hiệu ngay trước mỗi cạnh lên của clk."""
    want = {v: k for k, v in SIG.items()}
    ids, width, scope, cycles = {}, {}, [], []
    now, block = {}, {}

    def flush_block():
        if block.get("clk") == "1" and now.get("clk") == "0":
            cycles.append(dict(now))
        now.update(block)
        block.clear()

    for line in open(path):
        tok = line.split()
        if not tok:
            continue
        if tok[0] == "$scope":
            scope.append(tok[2])
        elif tok[0] == "$upscope":
            scope.pop()
        elif tok[0] == "$var":
            key = want.get(".".join(scope + [tok[4]]))
            if key:
                ids.setdefault(tok[3], []).append(key)
                width[key] = int(tok[2])
        elif tok[0][0] == "#":
            flush_block()
        elif tok[0][0] in "01xzbB":
            code, val = (tok[1], tok[0][1:]) if tok[0][0] in "bB" else (tok[0][1:], tok[0][0])
            for key in ids.get(code, ()):
                block[key] = val.zfill(width[key])
    flush_block()
    missing = set(SIG) - set(width)
    if missing:
        sys.exit(f"Không thấy tín hiệu trong VCD: {missing}")
    return cycles


def read_dis(path):
    labels, asm = {}, {}
    for line in open(path):
        if m := re.match(r"([0-9a-f]+) <(\w+)>:", line):
            labels[m[2]] = int(m[1], 16)
        elif m := re.match(r"\s*([0-9a-f]+):\s+[0-9a-f]+\s+(\S+)\s*(.*)", line):
            args = re.sub(r"^([\w,]*,)?[0-9a-f]+ <(\w+)>", r"\1\2", m[3].split('#')[0].strip())
            asm[int(m[1], 16)] = f"{m[2]} {args}".strip()
    return labels, asm


def stage_pc(cyc, stage):
    if stage == "if_pc":
        return int(cyc[stage], 2)
    skip = PC4_SKIP[stage]
    pc4 = int(cyc[stage][skip:skip + 32], 2)
    return pc4 - 4 if pc4 else None


def draw(name, title, count, mark, extra, cycles, labels, asm):
    first = next(i for i, c in enumerate(cycles) if stage_pc(c, "if_pc") == labels[name])
    shown = cycles[first:first + count]
    left, cw, rh, top = 130, 124, 34, 62
    rows = [("IF", "if_pc"), ("ID", "id"), ("EX", "ex"), ("MEM", "mem"), ("WB", "wb")]
    w, h = left + cw * count + 16, top + rh * (len(rows) + len(extra)) + 14
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
         'font-family="DejaVu Sans Mono, Consolas, monospace" font-size="12">',
         f'<rect width="{w}" height="{h}" fill="#ffffff"/>',
         f'<text x="12" y="22" font-size="15" font-weight="bold" fill="#1f2328">{html.escape(title)}</text>']

    def text(x, y, t, color="#1f2328", anchor="middle"):
        s.append(f'<text x="{x}" y="{y}" text-anchor="{anchor}" fill="{color}">{html.escape(t)}</text>')

    for i, cyc in enumerate(shown):
        x = left + i * cw
        if mark and cyc[mark] == "1":
            s.append(f'<rect x="{x}" y="{top - 22}" width="{cw}" height="{h - top + 14}" fill="#fff1c2"/>')
        text(x + cw / 2, top - 7, f"chu kỳ {i + 1}", "#59636e")
        s.append(f'<line x1="{x}" y1="{top}" x2="{x}" y2="{h - 10}" stroke="#d1d9e0"/>')

    # Mỗi lệnh một màu để theo dõi nó đi qua các tầng
    palette = ["#cfe3ff", "#d3f2d6", "#ffd9c7", "#e7d9ff", "#ffe08a", "#c9eff2", "#f7cfe3"]
    color = {}
    for r, (label, key) in enumerate(rows):
        y = top + r * rh
        text(12, y + 21, label, anchor="start")
        for i, cyc in enumerate(shown):
            pc, x = stage_pc(cyc, key), left + i * cw
            if pc is None:
                s.append(f'<rect x="{x + 2}" y="{y + 4}" width="{cw - 4}" height="{rh - 8}" rx="4" '
                         'fill="none" stroke="#8c959f" stroke-dasharray="4 3"/>')
                text(x + cw / 2, y + 21, "bubble", "#59636e")
                continue
            before = pc < labels[name]
            fill = "#eef1f4" if before else color.setdefault(pc, palette[len(color) % len(palette)])
            s.append(f'<rect x="{x + 2}" y="{y + 4}" width="{cw - 4}" height="{rh - 8}" rx="4" fill="{fill}"/>')
            text(x + cw / 2, y + 21, asm.get(pc, f"{pc:x}"), "#59636e" if before else "#1f2328")
    for r, (key, kind) in enumerate(extra, len(rows)):
        y, prev = top + r * rh, None
        text(12, y + 21, LABEL[key], anchor="start")
        for i, cyc in enumerate(shown):
            x, val = left + i * cw, int(cyc[key], 2)
            if kind == "bit":
                level = y + (6 if val else rh - 8)
                if prev is not None and prev != level:
                    s.append(f'<line x1="{x}" y1="{prev}" x2="{x}" y2="{level}" stroke="#0969da" stroke-width="2"/>')
                s.append(f'<line x1="{x}" y1="{level}" x2="{x + cw}" y2="{level}" stroke="#0969da" stroke-width="2"/>')
                prev = level
            elif stage_pc(cyc, "ex") is None or stage_pc(cyc, "ex") < labels[name]:
                text(x + cw / 2, y + 21, "-", "#8c959f")
            elif kind == "fwd":
                text(x + cw / 2, y + 21, FWD[val], "#59636e" if val == 0 else "#bc4c00")
            else:
                text(x + cw / 2, y + 21, str(val) if val < 1000 else f"0x{val:x}")
    s.append("</svg>")
    path = f"{OUT}/{name}.svg"
    open(path, "w").write("\n".join(s) + "\n")
    print("Đã vẽ", path)


cycles = read_vcd(f"{BUILD}/wave.vcd")
labels, asm = read_dis(f"{BUILD}/prog.dis")
for scene in SCENES:
    draw(*scene, cycles, labels, asm)
