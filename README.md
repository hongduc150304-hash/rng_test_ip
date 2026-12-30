# Bộ kiểm tra ngẫu nhiên online: monobit, runs, chuỗi lặp dài nhất

IP Verilog `rng_test_ip` cho Artix-7, theo NIST SP 800-22 (n = 1024 bit mỗi khối, α = 0,01 hoặc 0,001), kèm báo động tức thì khi nguồn bị kẹt.

Sinh viên: Đỗ Duy Hồng Đức - DT060108. Môn: Thiết kế hệ thống nhúng, L02. Board: Arty A7-35T.

## Cấu trúc
| Thư mục | Nội dung |
|---|---|
| `rtl/` | Mã nguồn lõi IP `rng_test_ip.v`, nguồn bit thử và wrapper cho board |
| `tb/` | Bốn testbench và bộ vector chuẩn |
| `constraints/` | `arty.xdc` |
| `scripts/` | Sinh ngưỡng, mô hình chuẩn, script Vivado và script công cụ mở |
| `bitstream/` | `rng_test_top.bit` tạo bằng Yosys + nextpnr-xilinx + Project X-Ray, chưa thử trên board |
| `docs/` | Báo cáo PDF, video mô phỏng, log đặt và đi dây |
| `report/` | Mã LaTeX của báo cáo |

## Kết quả
Mô phỏng: 17/17 phép kiểm tra đạt, 4000/4000 khối khớp mô hình P-value. Sau đi dây (nextpnr-xilinx, ước tính): 495 LUT, 402 FF, 1 DSP, 121,85 MHz.

## Video mô phỏng
[`docs/demo_mo_phong.mp4`](docs/demo_mo_phong.mp4) (76 giây): thao tác công tắc, LED và báo động với 5 nguồn bit. Đây là kết quả mô phỏng RTL (`tb/tb_demo.v`), **không phải quay trên board**. Bitstream chưa được nạp thử.

## Chạy với Vivado (mở terminal tại thư mục này)
```
vivado -mode batch -source scripts/build.tcl        # tổng hợp, implement, bitstream, báo cáo trong build/
vivado -mode batch -source scripts/package_ip.tcl   # đóng gói IP vào ip_repo/rng_test_ip
```
Mô phỏng: mở `build/rng_test.xpr`, chọn Run Behavioral Simulation. Tcl Console phải in `TONG KET: 17 dat, 0 loi -> PASS`.

Hai script Vivado chưa được chạy thử. Không có Vivado thì dùng `scripts/build_open.sh` (yêu cầu ghi ở đầu tệp).

## Chạy với Icarus Verilog
```
cd tb
iverilog -g2005 -o t1 tb_rng_test_ip.v ../rtl/*.v && vvp t1
iverilog -g2005 -o t2 tb_golden.v ../rtl/*.v && vvp t2     # so với mô hình P-value, khoảng 30 giây
iverilog -g2005 -o t3 tb_top.v ../rtl/*.v && vvp t3
```

## Trên board Arty A7-35T
| Điều khiển | Chức năng |
|---|---|
| SW[2:0] | 000 tốt, 001 lệch, 010 tương quan, 011 tuần hoàn 0011, 1xx kẹt mức 0 |
| SW3 | 0: α = 0,01; 1: α = 0,001 (nên dùng khi demo) |
| BTN0 / BTN1 | Reset / xóa báo động |
| LD4, LD5, LD6 | Đạt monobit, runs, longest run |
| LD7 | Đổi trạng thái mỗi 256 khối |
| LD0 | Xanh: bình thường; đỏ: báo động |

## Báo cáo
Nén thư mục `report/` rồi tải lên Overleaf, chọn Menu > Compiler > **XeLaTeX**. Họ tên, MSSV, tên môn nằm ở đầu `main.tex`. Các chỗ cần bổ sung in màu đỏ trong PDF.
Khi đổi `LOG2N`, chạy `python scripts/gen_thresholds.py <LOG2N>` để lấy bộ ngưỡng mới.
