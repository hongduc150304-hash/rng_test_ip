#!/usr/bin/env python3
"""Dung video demo MO PHONG tu vet cua tb/tb_demo.v (demo_trace.txt) va log testbench.
 Dung: python make_demo_video.py demo_trace.txt log_tb.txt out.mp4 [giay_anh_thu ...]"""
import sys, subprocess, bisect
from PIL import Image, ImageDraw, ImageFont
W, H, FPS = 1920, 1080, 30
FD = "/usr/share/fonts/opentype/inter/Inter-%s.otf"
_f = {}
def F(s, w="Regular"):
    return _f.setdefault((s, w), ImageFont.truetype(FD % w, s))
MONO = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf", 27)
BG, INK, SUB, LINE, PANEL = "#f6f7f9", "#17202b", "#5b6775", "#d5dae1", "#ffffff"
OK, BAD, ACC, OFF = "#0b8a4b", "#cf2f2f", "#1f5fae", "#c3cad3"
B, A, SW, C, R = [], [], [], [], []
for l in open(sys.argv[1]):
    p = l.split(); n = int(p[1])
    if p[0] == "B": B.append([n]+list(map(int, p[2:])))
    if p[0] == "A": A.append((n, int(p[2])))
    if p[0] == "W": SW.append((n, p[2]))
    if p[0] == "C": C.append(n)
    if p[0] == "R": R.append((n, int(p[2]), int(p[3])))
LOG = [l.rstrip("\n") for l in open(sys.argv[2])]
BT = [b[0] for b in B]; SPB = 0.6; STUCK = SW[-1][0]
NAME = {"000": "Nguồn tốt (xorshift32)", "001": "Nguồn lệch, P(1) = 5/8", "010": "Nguồn tương quan, P(lặp) = 5/8",
        "011": "Nguồn tuần hoàn 0011", "100": "Nguồn kẹt ở mức 0"}
CAP = {"000": "Cả ba bài đều đạt, LD0 xanh.",
       "001": "Quá nhiều bit 1: S vượt xa 512. Ba khối trượt liên tiếp thì báo động.",
       "010": "S vẫn quanh 512 nên monobit đạt. V chỉ còn quanh 385, bài runs phát hiện lỗi.",
       "011": "S và V đều đạt kỳ vọng. Chỉ bài chuỗi lặp dài nhất phát hiện lỗi.",
       "100": "Nguồn kẹt: nhấn BTN1 xóa báo động nhưng LD0 đỏ lại ngay vì lỗi vẫn còn."}
def tx(d, xy, s, f, c=INK, a="la"): d.text(xy, s, font=f, fill=c, anchor=a)
def badge(d):
    d.rounded_rectangle((1390, 28, 1870, 86), 12, fill="#fff3d6", outline="#c98a00", width=2)
    tx(d, (1630, 57), "MÔ PHỎNG RTL, KHÔNG PHẢI BOARD", F(24, "Bold"), "#7a5300", "mm")
def base():
    im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im); badge(d); return im, d
def mark(d, x, y, good, r=17):
    d.ellipse((x-r, y-r, x+r, y+r), fill=OK if good else BAD)
    if good: d.line((x-8, y, x-2, y+7, x+9, y-7), fill="white", width=4, joint="curve")
    else: d.line((x-7, y-7, x+7, y+7), fill="white", width=4); d.line((x-7, y+7, x+7, y-7), fill="white", width=4)
def at(lst, n):
    i = bisect.bisect_right([q[0] for q in lst], n)-1
    return lst[i][1] if i >= 0 else 0
def main(n):
    im, d = base(); s = at(SW, n); sel = s[1:]; k = bisect.bisect_right(BT, n); b = B[k-1] if k else None; al = at(A, n)
    clr = any(0 <= n-c < 700 for c in C)
    tx(d, (60, 36), f"SW[2:0] = {sel}", F(30, "SemiBold"), ACC); tx(d, (330, 32), NAME[sel], F(36, "Bold"))
    # ---- bang dieu khien
    d.rounded_rectangle((60, 120, 760, 850), 18, fill=PANEL, outline=LINE, width=2)
    tx(d, (90, 142), "LED và công tắc của rng_test_top", F(26, "SemiBold"), SUB)
    d.ellipse((110, 215, 270, 375), fill=BAD if al else OK)
    tx(d, (310, 238), "LD0", F(28, "SemiBold"), SUB); tx(d, (310, 278), "BÁO ĐỘNG" if al else "Bình thường", F(50, "Bold"), BAD if al else OK)
    for i, (nm, ld) in enumerate((("Monobit", "LD4"), ("Runs", "LD5"), ("Longest run", "LD6"))):
        x = 175+i*205; on = bool(b and b[8+i])
        d.ellipse((x-38, 440, x+38, 516), fill=OK if on else "#e6e9ed", outline=OK if on else OFF, width=4)
        tx(d, (x, 536), ld, F(26, "SemiBold"), SUB, "ma"); tx(d, (x, 570), nm, F(28, "SemiBold"), INK, "ma")
        tx(d, (x, 608), "sáng: đạt" if on else ("tắt: trượt" if b else "chưa có"), F(26), SUB, "ma")
    for i in range(4):
        x = 125+i*90; v = s[i] == "1"
        d.rounded_rectangle((x, 690, x+46, 780), 8, fill="#e6e9ed", outline=OFF, width=2)
        yy = 694 if v else 738; d.rounded_rectangle((x+5, yy, x+41, yy+38), 6, fill=ACC if v else "#7d8895")
        tx(d, (x+23, 792), f"SW{3-i}", F(25), SUB, "ma")
    d.ellipse((560, 695, 640, 775), fill="#c98a00" if clr else "#e6e9ed", outline=OFF, width=3)
    tx(d, (600, 792), "BTN1", F(25), SUB, "ma")
    if clr: tx(d, (600, 655), "nhấn xóa báo động", F(26, "SemiBold"), "#7a5300", "ma")
    # ---- so lieu
    d.rounded_rectangle((800, 120, 1860, 480), 18, fill=PANEL, outline=LINE, width=2)
    tx(d, (830, 142), f"Khối vừa xét: {k}" if b else "Đang nhận khối đầu tiên", F(28, "SemiBold"), SUB)
    fr = (n-(b[0] if b else 8))/1024; d.rectangle((1330, 152, 1830, 168), fill="#e6e9ed"); d.rectangle((1330, 152, 1330+int(500*min(max(fr, 0), 1)), 168), fill=ACC)
    v = b or [0]*11
    for i, (lb, val, ex) in enumerate((("S (số bit 1)", v[1], "kỳ vọng 512"), ("V (số chuỗi)", v[2], "kỳ vọng 512"), ("Chuỗi lặp dài nhất", v[7], "bit giống nhau"))):
        x = 830+i*340; tx(d, (x, 205), lb, F(27), SUB); tx(d, (x, 238), str(val) if b else "...", F(68, "Bold")); tx(d, (x, 322), ex, F(25), SUB)
    tx(d, (830, 385), "Phân lớp chuỗi 1 dài nhất (kỳ vọng 27 / 47 / 30 / 24):", F(26), SUB)
    tx(d, (830, 422), "   ".join(f"v{i} = {v[3+i]}" for i in range(4)) if b else "...", F(32, "SemiBold"))
    # ---- lich su
    d.rounded_rectangle((800, 510, 1860, 850), 18, fill=PANEL, outline=LINE, width=2)
    tx(d, (830, 530), "Lịch sử từng khối (mới nhất ở bên phải)", F(26, "SemiBold"), SUB)
    his = B[max(0, k-19):k]
    for j, nm in enumerate(("Monobit", "Runs", "Longest run")):
        y = 605+j*60; tx(d, (830, y), nm, F(27, "SemiBold"), INK, "lm")
        for i, h in enumerate(his): mark(d, 1030+i*43, y, h[8+j])
    tx(d, (830, 790), "Báo động", F(27, "SemiBold"), INK, "lm")
    for i, h in enumerate(his):
        on = at(A, h[0]+4); d.rectangle((1012+i*43, 772, 1050+i*43, 808), fill=BAD if on else "#e6e9ed")
    d.rounded_rectangle((60, 885, 1860, 985), 14, fill="#e8eef7"); tx(d, (960, 935), "Nguồn đã tốt lại nhưng báo động được giữ, phải nhấn BTN1 để xóa." if al and sel == "000" else CAP[sel], F(35, "SemiBold"), INK, "mm")
    tx(d, (60, 1015), "Dữ liệu từ tb/tb_demo.v, α = 0,001. Một khối 1024 bit ứng với 1,024 ms trên board ở 1 Mbit/s, ở đây phát chậm khoảng 590 lần.", F(25), SUB)
    return im
def slow(q):
    im, d = base(); i = min(int(q*len(R)), len(R)-1); n, bit, rep = R[i]; al = rep >= 41
    tx(d, (60, 32), "Nguồn kẹt: phát hiện trong 41 bit, không chờ hết khối", F(38, "Bold"))
    tx(d, (60, 150), "Dòng bit vào (mới nhất ở bên phải)", F(28, "SemiBold"), SUB)
    for j in range(max(0, i-29), i+1):
        x = 60+(j-max(0, i-29))*60; last = n and j > i-R[i][2]
        d.rounded_rectangle((x, 200, x+52, 270), 8, fill="#fbe3e3" if last else PANEL, outline=BAD if last else LINE, width=2)
        tx(d, (x+26, 235), str(R[j][1]), F(36, "Bold"), INK, "mm")
    tx(d, (60, 350), "Số bit giống nhau liên tiếp", F(30, "SemiBold"), SUB); tx(d, (60, 390), str(rep), F(190, "Bold"), BAD if al else INK)
    x0, x1 = 560, 1500; d.rounded_rectangle((x0, 470, x1, 530), 12, fill="#e6e9ed")
    if rep > 0: d.rounded_rectangle((x0, 470, x0+max(26, int((x1-x0)*rep/41)), 530), 12, fill=BAD if al else ACC)
    tx(d, (x1, 545), "ngưỡng 41", F(28, "SemiBold"), SUB, "ra")
    d.ellipse((1630, 420, 1790, 580), fill=BAD if al else OK); tx(d, (1710, 600), "BÁO ĐỘNG" if al else "Bình thường", F(34, "Bold"), BAD if al else OK, "ma")
    d.rounded_rectangle((60, 760, 1860, 940), 14, fill="#e8eef7")
    tx(d, (960, 815), "Trên board ở 1 Mbit/s, 41 bit tương ứng khoảng 41 µs.", F(38, "SemiBold"), INK, "mm")
    tx(d, (960, 880), "Ba bài kiểm tra theo khối cần đủ 1024 bit, tức khoảng 1 ms.", F(32), SUB, "mm")
    tx(d, (60, 1015), "Dữ liệu từ tb/tb_demo.v, bộ đếm rep trong longest_run_test.v.", F(25), SUB); return im
def title():
    im, d = base(); tx(d, (140, 250), "Bộ kiểm tra ngẫu nhiên online", F(88, "Bold")); tx(d, (140, 365), "Monobit, runs, chuỗi lặp dài nhất", F(54), ACC)
    tx(d, (140, 520), "Đỗ Duy Hồng Đức – DT060108", F(42, "SemiBold")); tx(d, (140, 580), "Thiết kế hệ thống nhúng, L02. GVHD: ThS. Nguyễn Thanh Ngọc", F(34), SUB)
    d.rounded_rectangle((140, 720, 1780, 880), 16, fill="#fff3d6", outline="#c98a00", width=2)
    tx(d, (180, 765), "Đây là video kết quả mô phỏng mã Verilog bằng Icarus Verilog.", F(36, "SemiBold"), "#7a5300", "lm")
    tx(d, (180, 825), "Hình LED và công tắc được vẽ lại từ tín hiệu mô phỏng, chưa phải thử nghiệm trên board thật.", F(32), "#7a5300", "lm"); return im
def log(q):
    im, d = base(); tx(d, (60, 32), "Testbench tự kiểm tra: tb_rng_test_ip.v", F(38, "Bold"))
    d.rounded_rectangle((60, 120, 1860, 1040), 16, fill="#17202b"); m = max(1, min(len(LOG), int(q*1.25*len(LOG))+1)); show = LOG[:m][-26:]
    for i, l in enumerate(show):
        c = "#ffd479" if l.startswith("KB") else "#7ee2a8" if "OK" in l or "PASS" in l else "#d5dae1"; d.text((90, 142+i*34), l, font=MONO, fill=c)
    return im
def end():
    im, d = base(); tx(d, (140, 170), "Tóm tắt", F(72, "Bold"))
    for i, (a, b) in enumerate((("17/17", "phép kiểm tra của testbench đạt"), ("4000/4000", "khối khớp mô hình P-value của NIST SP 800-22"), ("4/4", "nguồn lỗi được phát hiện"), ("121,85 MHz", "tần số ước tính sau đi dây bằng nextpnr-xilinx"))):
        tx(d, (610, 340+i*95), a, F(58, "Bold"), ACC, "rm"); tx(d, (660, 340+i*95), b, F(38), INK, "lm")
    tx(d, (140, 780), "Chưa thực hiện: nạp thử trên board Arty A7-35T và đóng gói IP bằng Vivado.", F(36, "SemiBold"), "#7a5300")
    tx(d, (140, 860), "github.com/hongduc150304-hash/rng_test_ip", F(38, "SemiBold"), ACC); return im
E1 = STUCK/1024*SPB; E3 = (B[-1][0]-STUCK)/1024*SPB
SC = [(5.5, lambda t: title()), (E1, lambda t: main(t/SPB*1024)), (10.0, lambda t: slow(min(t/7.5, 1))),
      (E3+0.6, lambda t: main(min(STUCK+t/SPB*1024, B[-1][0]))), (9.0, lambda t: log(t/9)), (7.0, lambda t: end())]
TOT = sum(s[0] for s in SC)
def frame(t):
    for L, fn in SC:
        if t < L: return fn(t)
        t -= L
    return end()
if len(sys.argv) > 4:
    print("tong", round(TOT, 1), [round(s[0], 1) for s in SC])
    for t in sys.argv[4:]: frame(float(t)).save(f"f_{t}.png")
    sys.exit()
out = sys.argv[3]; p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
     "-c:v", "libx264", "-crf", "20", "-preset", "veryfast", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out+".tmp.mp4"], stdin=subprocess.PIPE)
cache = None
for i in range(int(TOT*FPS)):
    t = i/FPS
    if t < 5.5 or t >= TOT-7:
        key = t < 5.5
        if cache is None or cache[0] != key: cache = (key, frame(t).tobytes())
        p.stdin.write(cache[1])
    else: p.stdin.write(frame(t).tobytes())
p.stdin.close(); assert p.wait() == 0
import os; os.replace(out+".tmp.mp4", out)
