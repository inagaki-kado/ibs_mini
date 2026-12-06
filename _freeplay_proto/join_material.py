# BeyHUD の素材保存モードで残したフォルダ（Documents/material/<日時>/）を、1本の動画と正解リストにする。
# usage: python3 join_material.py <materialフォルダ> [出力先フォルダ]
#   出力: material.mp4（区切りをつないだもの・再エンコードなし）
#         gt_material.csv（t,KIND,p … 動画の先頭からの秒。evaluate.py の正解と同じ形）
#   UNDO で取り消された決まり手は正解から外す。
import csv, os, subprocess, sys

src = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else src
segs = list(csv.DictReader(open(os.path.join(src, "segments.csv"))))
events = list(csv.DictReader(open(os.path.join(src, "events.csv"))))
if not segs:
    sys.exit("区切りがありません")

# 区切りをつないだ動画上の位置: 各区切りの開始を、それまでの区切りの長さの合計に置く
offsets = []
acc = 0.0
for s in segs:
    st, en = float(s["start"]), float(s["end"])
    offsets.append((st, en, acc))
    acc += en - st

def to_video_time(host):
    for st, en, base in offsets:
        if st <= host <= en + 0.1:
            return base + min(host - st, en - st)
    return None  # 保存していない時間（fps 切替の継ぎ目など）

finishes = []
for e in events:
    if e["ev"] == "finish":
        finishes.append(e)
    elif e["ev"] == "undo" and finishes:
        finishes.pop()

with open(os.path.join(out, "gt_material.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["t", "kind", "p"])
    for e in finishes:
        t = to_video_time(float(e["host"]))
        if t is not None:
            w.writerow(["%.2f" % t, e["t"], e["p"]])

lst = os.path.join(out, "concat.txt")
with open(lst, "w") as f:
    for s in segs:
        f.write("file '%s'\n" % os.path.abspath(os.path.join(src, s["file"])))
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst,
                "-c", "copy", os.path.join(out, "material.mp4")], check=True)
print("区切り %d 本・%.0f 秒、決まり手 %d 件" % (len(segs), acc, len(finishes)))
