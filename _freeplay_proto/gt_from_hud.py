# 録画から決まり手演出（色）を拾って正解リストを作る
import subprocess, sys, numpy as np, cv2
src = sys.argv[1]
W, H = 320, 147
p = subprocess.Popen(["ffmpeg","-v","error","-i",src,"-vf",f"fps=10,scale={W}:{H}","-f","rawvideo","-pix_fmt","bgr24","-"], stdout=subprocess.PIPE)
keys = ['XTREME','OVER','BURST','SPIN']
i = 0; prev_on = False; last = -99
while True:
    b = p.stdout.read(W*H*3)
    if len(b) < W*H*3: break
    t = i / 10; i += 1
    f = np.frombuffer(b, np.uint8).reshape(H, W, 3)
    hsv = cv2.cvtColor(f[40:120, 90:230], cv2.COLOR_BGR2HSV)
    s = (hsv[...,1] > 150) & (hsv[...,2] > 150); h = hsv[...,0][s]
    c = np.array([((h < 8) | (h > 160)).sum(), ((h >= 8) & (h < 20)).sum(), ((h >= 20) & (h < 35)).sum(), ((h >= 85) & (h < 110)).sum()])
    on = c.max() > 1200 and c.max() > 0.85 * c.sum()
    if on and not prev_on and t - last > 3:
        print("%.1f,%s,%d" % (t, keys[int(c.argmax())], c.max()), flush=True); last = t
    prev_on = on
