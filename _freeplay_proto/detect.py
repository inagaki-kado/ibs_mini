# フリープレイ台の自動フィニッシュ判定（試作4：「ある物」と「回っているか」で見る）
# usage: python detect4.py <video> [start] [dur] [--debug]
#  1. 空の台（背景）との差で、台の上にある物（ベイ・破片・手）を拾う
#  2. 物ごとに、0.2秒前との差の割合＝回転の指標（回っていれば 0.4〜0.9、止まると 0 近く）
#  3. 手が引いて、回っている物が現れたら対戦開始
#  4. 決着:
#     - その場で止まった物が出た → 1個なら SPIN、2個以上なら BURST
#     - 回っている物が 2→1 に減って、止まった物も無い → OUT（場外）
#     - その前に手が入ったら判定しない（演出を出さない）
import subprocess, sys, numpy as np, cv2

args = [a for a in sys.argv[1:] if not a.startswith("--")]
DEBUG = "--debug" in sys.argv
src = args[0]; ss = float(args[1]) if len(args) > 1 else 0.0; dur = args[2] if len(args) > 2 else None
FPS = 30; W = 440
vf = f"fps={FPS},crop=iw*0.5:ih:iw*0.25:0,scale={W}:-2"
probe = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(ss), "-i", src, "-frames:v", "1", "-vf", vf,
                        "-f", "rawvideo", "-pix_fmt", "bgr24", "-"], capture_output=True).stdout
H = len(probe) // (W * 3)
p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", str(ss)] + (["-t", dur] if dur else []) +
                     ["-i", src, "-vf", vf, "-f", "rawvideo", "-pix_fmt", "bgr24", "-"], stdout=subprocess.PIPE)

# ---- 台の位置（録画の画角に合わせた値。アプリでは設置時に一度合わせる）----
cx, cy, rx, ry = 0.47 * W, 0.57 * H, 0.45 * W, 0.44 * H
yy, xx = np.mgrid[0:H, 0:W]
field = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) < 1.0
# 録画に焼き込まれた HUD を除外（アプリのカメラ映像には HUD が無いので不要）
hud = np.zeros((H, W), bool)
hud[:int(0.16 * H), int(0.25 * W):int(0.75 * W)] = True
hud[int(0.05 * H):int(0.60 * H), :int(0.16 * W)] = True
hud[int(0.05 * H):int(0.60 * H), int(0.84 * W):] = True
hud[int(0.84 * H):, :] = True
field &= ~hud
FIELD_N = int(field.sum())

KS = cv2.getStructuringElement(cv2.MORPH_RECT, (7, 7))
K5 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
K15 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))
def shift_of(ref, cur):
    (dx, dy), _ = cv2.phaseCorrelate(ref.mean(axis=2).astype(np.float32), cur.mean(axis=2).astype(np.float32))
    return (dx, dy) if abs(dx) < 15 and abs(dy) < 15 else (0.0, 0.0)
def warp(img, s):
    M = np.float32([[1, 0, s[0]], [0, 1, s[1]]])
    return cv2.warpAffine(img.astype(np.float32), M, (W, H), borderMode=cv2.BORDER_REPLICATE).astype(np.int16)
def tolerant_diff(cur, ref, thr):
    out = np.zeros((H, W), bool)
    for c in range(3):
        r = np.clip(ref[:, :, c], 0, 255).astype(np.uint8)
        lo = cv2.erode(r, KS).astype(np.int16); hi = cv2.dilate(r, KS).astype(np.int16)
        v = cur[:, :, c]
        out |= (v < lo - thr) | (v > hi + thr)
    return out

OBJ_MIN, HAND_AREA, HAND_SIZE = 400, 11000, 170
SPIN_ON, SPIN_OFF = 0.20, 0.06

bg = None; hist = []; i = 0; hand_hist = []
state = "IDLE"; t0 = 0.0; hand_t = -9.0; quiet_since = None
stopped = {}       # 位置(格子) -> 止まり始めた時刻
pre_static = []    # 対戦開始時点で既に止まっていた物（無視する）
spin_hist = []; peak = 0; events = []
while True:
    b = p.stdout.read(W * H * 3)
    if len(b) < W * H * 3: break
    f = cv2.GaussianBlur(np.frombuffer(b, np.uint8).reshape(H, W, 3), (5, 5), 0).astype(np.int16)
    t = ss + i / FPS; i += 1
    hist.append(f); hist = hist[-7:]
    if bg is None: bg = f.copy()
    if len(hist) < 7: continue
    sb = shift_of(bg, f)
    fg = tolerant_diff(f, warp(bg, sb), 35) & field
    fg = cv2.morphologyEx(fg.astype(np.uint8), cv2.MORPH_OPEN, K5)
    n, lab, st, cen = cv2.connectedComponentsWithStats(cv2.dilate(fg, K15), 8)
    sp = shift_of(hist[0], f)
    pd = np.abs(f - warp(hist[0], sp)).max(axis=2) > 18
    objs = []; big = 0
    for k in range(1, n):
        a = int(st[k, cv2.CC_STAT_AREA]); size = max(st[k, cv2.CC_STAT_WIDTH], st[k, cv2.CC_STAT_HEIGHT])
        if a >= HAND_AREA or (size > HAND_SIZE and a > 5000): big += a; continue
        if a < OBJ_MIN: continue
        m = lab == k
        objs.append((cen[k][0], cen[k][1], a, (pd & m).sum() / a))
    hand_hist.append(big > 0); hand_hist[:] = hand_hist[-6:]
    hand = sum(hand_hist) >= 4          # 手は 6コマ中 4コマ以上（ぶつかった瞬間の誤認を除く）
    if hand: hand_t = t
    handy = t - hand_t < 0.5
    spinning = [o for o in objs if o[3] > SPIN_ON]
    still = [o for o in objs if o[3] < SPIN_OFF]
    # 止まった物を位置で数える（同じ場所に 0.3 秒止まり続けたら「止まった」）
    now_keys = set()
    for x, y, a, s in still:
        if np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2) > 0.85: continue   # 外周の映り込みは除く
        key = (int(x // 12), int(y // 12)); now_keys.add(key)
        if not any(abs(key[0] - k[0]) <= 1 and abs(key[1] - k[1]) <= 1 for k in stopped):
            stopped[key] = t
    stopped = {k: v for k, v in stopped.items() if any(abs(k[0] - q[0]) <= 1 and abs(k[1] - q[1]) <= 1 for q in now_keys)}
    def is_pre(k): return any(abs(k[0] - q[0]) <= 2 and abs(k[1] - q[1]) <= 2 for q in pre_static)
    confirmed = [k for k, v in stopped.items() if t - v >= 0.3 and not is_pre(k) and v > t0 + 0.4]

    # 背景の更新：手も回っている物も無い状態が 1.5 秒続いたら今の台を背景にする
    # （画面がまったく動いていなければ、背景が古くても今の台で置き換える）
    if (int((pd & field).sum()) < 60 and state != "BATTLE") or (not handy and not spinning and state in ("IDLE", "AFTER")):
        quiet_since = quiet_since or t
        if t - quiet_since > 1.5: bg = f.copy(); stopped = {}
    else:
        quiet_since = None

    if state == "IDLE":
        if handy: state = "ARMING"
    elif state == "ARMING":
        if not handy and spinning:
            state, t0 = "BATTLE", t; spin_hist = []; peak = 0; single_areas = []
            pre_static = list(stopped.keys())
        elif not handy and t - hand_t > 3: state = "IDLE"
    elif state == "BATTLE":
        if len(spinning) == 2: single_areas.append(np.mean([o[2] for o in spinning])); single_areas[:] = single_areas[-60:]
        one = np.median(single_areas) if single_areas else 2500
        merged = len(spinning) == 1 and spinning[0][2] > 1.6 * one
        spin_hist.append((t, 2 if merged else len(spinning)))
        rec = [c for tt, c in spin_hist if tt > t - 0.7]
        cur = int(np.median(rec))
        if t - t0 > 0.5: peak = max(peak, cur)
        kind = None
        if handy:
            late = [k for k, v in stopped.items() if t - v >= 0.1 and not is_pre(k) and v > t0 + 0.4]
            if late:
                kind = "BURST" if len(late) >= 2 else "SPIN"
            else:
                if DEBUG: print("%7.2f 手で終了（判定なし） 開始=%.2f" % (t, t0))
                state = "AFTER"
        elif t - t0 > 0.6 and confirmed:
            kind = "BURST" if len(confirmed) >= 2 else "SPIN"
        elif t - t0 > 1.0 and peak >= 2 and cur <= 1 and min(rec) <= 1 and len(rec) >= 18 and max(rec) <= 1:
            kind = "OUT"
        elif t - t0 > 1.0 and peak >= 1 and max(rec) == 0 and len(rec) >= 18:
            kind = "OUT"
        if kind:
            events.append((t, kind))
            print("%7.2f,%s  開始=%.2f 回転=%d 止=%d 止位置=%s" % (t, kind, t0, len(spinning), len(confirmed), [(k[0]*12, k[1]*12, round(t-v,1)) for k, v in stopped.items()]), flush=True)
            state = "AFTER"
    elif state == "AFTER":
        if handy: state = "CLEAR"
    elif state == "CLEAR":
        if not handy: state = "ARMING" if spinning else "IDLE"
    if DEBUG and i % 3 == 0:
        print("  %.2f %-6s 物=%d 回転=%d 止=%d hand=%d" % (t, state, len(objs), len(spinning), len(confirmed), int(hand)))
print("events", len(events))
