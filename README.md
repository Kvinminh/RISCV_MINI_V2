# RISCV_MINI_V2: CPU RV32I pipeline 5 tầng

CPU RISC-V 32 bit viết bằng SystemVerilog, có forwarding, xử lý hazard và chạy được chương trình C biên dịch bằng GCC. Project tập trung vào kiểm chứng: mỗi khối có testbench riêng, cả CPU chạy qua bộ `riscv-tests`, phần điều khiển được chứng minh bằng formal.

| Hạng mục | Kết quả | Lệnh chạy lại |
|---|---|---|
| Testbench từng khối | 15/15 PASS, functional coverage 100% | `make all` |
| `riscv-tests` rv32ui | 41/41 PASS (bỏ 2 test, xem [Hạn chế](#hạn-chế)) | `make riscv-tests` |
| Code coverage (dòng/nhánh) | 97.9% RTL | `make cov` |
| Formal (SymbiYosys) | 30 property trên 4 khối, đã chứng minh | `make formal` |
| Cài lỗi vào RTL | testbench bắt được 5/5 lỗi | `make mutant` |
| Fmax trên Lattice ECP5-85K (speed 6) | 37.4 MHz, 7449 LUT4, 1519 FF | `make synth PROG=fibonacci` |

Fmax là ước tính của nextpnr sau khi đặt và đi dây (thấp nhất trong 3 seed), chưa chạy trên board thật.

## Kiến trúc

```mermaid
flowchart LR
    IMEM[(IMEM)] --> IF
    IF -->|IF/ID| ID -->|ID/EX| EX -->|EX/MEM| MEM -->|MEM/WB| WB
    MEM <--> SRAM[(SRAM)]
    MEM --> UART
    MEM -. forward .-> EX
    WB -. forward .-> EX
    MEM -. forward .-> ID
    WB -. forward .-> ID
    HZ{{Hazard}} -. stall / flush .-> IF
    HZ -. stall / flush .-> ID
```

- **Tập lệnh:** RV32I, gồm số học/logic, load/store byte, halfword, word, branch, `jal`, `jalr`, `lui`, `auipc`. `fence` chạy như `nop`.
- **Branch và jump quyết định ở ID**, nên mỗi lần nhảy chỉ mất 1 chu kỳ.
- **Forwarding:** MEM và WB về EX; MEM và WB về ID cho branch và `jalr`.
- **Regfile write-through:** đọc trùng thanh ghi đang ghi thì nhận ngay giá trị mới.

| Tình huống | Stall |
|---|---|
| Lệnh dùng ngay kết quả của load | 1 chu kỳ |
| Branch/`jalr` dùng kết quả ALU của lệnh ngay trước | 1 chu kỳ |
| Branch/`jalr` dùng kết quả load của lệnh ngay trước | 2 chu kỳ |

**Bản đồ địa chỉ:** IMEM từ `0x0000_0000` (bus lệnh riêng), RAM dữ liệu từ `0x0001_0000`, UART tại `0x4000_0000`.

## Chạy thử

Cần Verilator 5.x, `make`, Python 3 và `riscv64-unknown-elf-gcc`. Project được chạy với Verilator 5.050 và GCC 14.2.

```bash
make                        # xem mọi lệnh
make core PROG=fibonacci    # chạy 1 chương trình C trên CPU, in ra UART
make all                    # 15 testbench
make riscv-tests            # lần đầu cần mạng để tải bộ test
make formal-tools           # tải công cụ cho make formal và make synth (khoảng 700MB)
```

Muốn chạy chương trình khác, đặt file `.c` hoặc `.S` vào `sw/prog/` rồi gọi `make core PROG=<tên>`.

| Chương trình | Số lệnh | CPI |
|---|---|---|
| `sort` (sắp xếp, đệ quy) | 4 789 | 1.10 |
| `fibonacci` (in F(0) đến F(47)) | 105 820 | 1.18 |

## Pipeline hoạt động thế nào

Ba hình dưới được vẽ từ sóng mô phỏng thật của [`wave_demo.S`](sw/prog/wave_demo.S) (`make wave-demo`). Mỗi màu là một lệnh.

**Load-use:** `addi` cần `a1` khi `lw` chưa đọc xong bộ nhớ. IF và ID đứng yên 1 chu kỳ, một bubble vào EX, sau đó `addi` lấy `a1` từ WB.

![Load-use stall](docs/img/load_use.svg)

**Forwarding:** `add` cần `a3` và `a4` khi cả hai chưa được ghi vào regfile. EX lấy `a3` từ WB và `a4` từ MEM, không phải chờ.

![Forwarding](docs/img/forwarding.svg)

**Branch taken:** khi `beq` ở ID quyết định nhảy, `li a6,99` đã được nạp nhầm. Lệnh này bị xóa thành bubble và PC nhảy tới `target`.

![Branch taken](docs/img/branch_taken.svg)

## Kiểm chứng

- **Testbench từng khối** (`TB/`): class-based, gồm generator, driver, monitor, scoreboard, reference model, coverage và assertion. Mỗi TB có direct test với kết quả viết tay và random test với seed chạy lại được.
- **Cả CPU** (`TB/tb_core`): chạy chương trình thật, báo kết quả qua `tohost`, ghi `commit.log` cho từng lệnh hoàn tất.
- **Formal** (`formal/`):

| Khối | Điều được chứng minh |
|---|---|
| `hazard` | Stall và flush đúng lúc với mọi input |
| `forward_id`, `forward_ex` | Luôn chọn lệnh mới nhất, `x0` không bao giờ forward |
| `regfile` | Luôn đọc ra giá trị ghi gần nhất |
| `riscv_core` | Stall tối đa 2 chu kỳ liên tiếp, nhảy đúng đích, xóa đúng lệnh nạp nhầm, không forward từ load chưa có dữ liệu |

Formal chỉ phủ phần điều khiển, chưa chứng minh kết quả tính toán của từng lệnh. Phần đó được kiểm bằng testbench và `riscv-tests`.

## Một số lỗi đã gặp

| Lỗi | Vì sao trước đó không thấy | Cách xử lý |
|---|---|---|
| ALU chưa có SLT, SLTU, SRA, luôn trả về 0 | Reference model được cấu hình chấp nhận kết quả 0 | Bổ sung 3 phép, bỏ ngoại lệ trong TB |
| Assertion của regfile chưa từng chạy và đã cũ so với RTL | File không có trong filelist nên không ai báo lỗi | Thêm vào filelist, cập nhật theo write-through |
| Reference model của regfile lệch với DUT sau direct test | Random chỉ dùng `x0` đến `x4`, còn dữ liệu sót nằm ở `x20` | Random đủ 32 thanh ghi, reset trước phần random |
| Nếu forward thẳng kết quả ALU của `jal`/`jalr` từ MEM, branch đọc `ra` ngay tại đích nhảy sẽ sai | `riscv-tests` vẫn 41/41; phát hiện khi thử cách nối dây lúc ghép CPU | Forward `pc+4`, thêm test riêng [`link_fwd.S`](sw/prog/link_fwd.S) |

## Hạn chế

- Chưa có CSR, trap, ngắt; `ecall` và `ebreak` bị bỏ qua.
- Không hỗ trợ truy cập lệch địa chỉ (bỏ test `ma_data`) và không ghi được vào IMEM (bỏ test `fence_i`).
- IMEM và SRAM đọc tổ hợp, chưa dùng được block RAM của FPGA.
- UART chỉ là model mô phỏng, in ký tự ra màn hình.

**Hướng phát triển:** so từng lệnh với Spike, `riscv-formal`, CSR và trap, block RAM và UART thật để chạy trên FPGA.

## Cấu trúc thư mục

```
RTL/PKG         kiểu dữ liệu và hằng số dùng chung
RTL/CORE        các khối của từng tầng
RTL/DUT         các stage và module gom khối để test
RTL/TOP         riscv_core (CPU) và riscv_top (CPU + bộ nhớ + UART)
RTL/PERIPHERAL  SRAM, UART
TB              testbench
sw              chương trình C/assembly, linker script, môi trường riscv-tests
formal          property cho SymbiYosys
scripts         công cụ phụ cho Makefile
docs            ảnh sóng và cấu hình GTKWave
```
