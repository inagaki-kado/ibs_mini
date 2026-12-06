# 判定結果と正解（演出の色）を照合する
import sys
gt = [(float(l.split(',')[0]), l.split(',')[1]) for l in open(sys.argv[2]) if l.strip()]
det = []
for l in open(sys.argv[1]):
    l = l.strip()
    if ',' in l and l[0].isdigit() or (l[:1] == ' ' and ',' in l):
        try: tt, k = l.split()[0].split(','); det.append((float(tt), k))
        except: pass
lo = float(sys.argv[3]) if len(sys.argv) > 3 else -1; hi = float(sys.argv[4]) if len(sys.argv) > 4 else 1e9
gt = [g for g in gt if lo <= g[0] <= hi]
used = set(); ok = wrong = miss = 0
conv = {'OVER': 'OUT', 'XTREME': 'OUT', 'SPIN': 'SPIN', 'BURST': 'BURST'}
prev = lo
for T, K in gt:
    c = [(j, d) for j, d in enumerate(det) if j not in used and max(prev, T - 12) < d[0] <= T + 0.5]
    if not c:
        print("%7.1f 正解=%-6s → 検出なし" % (T, K)); miss += 1
    else:
        j, d = c[-1]; used.add(j)
        good = conv[K] == d[1]
        print("%7.1f 正解=%-6s → %7.2f %-5s %s  (演出の%.1f秒前)" % (T, K, d[0], d[1], "○" if good else "×", T - d[0]))
        ok += good; wrong += (not good)
    prev = T + 0.5
fp = [d for j, d in enumerate(det) if j not in used and lo <= d[0] <= hi]
for d in fp: print("%7.2f 余計な検出 %s" % d)
print("正解%d件: 種類も一致 %d / 種類違い %d / 見逃し %d / 余計な検出 %d" % (len(gt), ok, wrong, miss, len(fp)))
