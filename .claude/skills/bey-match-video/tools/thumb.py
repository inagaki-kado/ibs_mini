#!/usr/bin/env python3
"""YouTube サムネイル（1280x720 PNG）を作る。SITリーグ第1〜4戦・板橋会1周年大会と同じデザイン。

usage: python3 -I thumb.py <spec.json> <out.png> [--render <thumb_render のパス>]

spec.json の例（examples/thumb_sit4.json, examples/thumb_1205.json）:
  bg        背景にする静止画（frames --full --exact で抜いた1コマ）
  bgfit     "edited"（bey_edit 済みの 1920x1080 から抜いたコマ。既定）
            "raw"   （縦持ち収録の元動画 2622x1206 から抜いたコマ。高さ合わせで左右を切る）
  round     左上の赤帯（例 "ROUND 04" / "1ST ANNIVERSARY"）
  title     赤帯の右（既定 "S.I.T BATTLE LEAGUE"）
  date, venue  2行目（例 "2026.12.05", "板橋 HOME"）
  big       大見出し（4〜5文字が収まる。長いときは bigsize を 128 などに下げる）
  bigsize   大見出しの文字サイズ（既定 168）
  sub       見出しの下の一行（事実だけ書く。映像で確かめた決まり手・スコアのみ）
  left, right  下の帯 {"name","color","label"}。color は var(--shinjuku) / var(--itabashi) /
               var(--torabo) / #ffc83d（金・優勝）/ var(--steel)（銀・準優勝）
  score     例 "2 - 1"
  avatars   ベイ会アプリ/avatars のファイル名（拡張子なし）か、画像の URL のリスト。1人なら大、3人なら小
  ring      アイコンの枠の色
"""
import json, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
AV_DIR = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..', 'avatars'))

def main():
    a = sys.argv[1:]
    spec = json.load(open(a[0], encoding='utf-8'))
    out = os.path.abspath(a[1])
    render = a[a.index('--render') + 1] if '--render' in a else None
    base = os.path.dirname(os.path.abspath(a[0]))
    bg = spec['bg'] if os.path.isabs(spec['bg']) else os.path.join(base, spec['bg'])
    avs = []
    for v in spec.get('avatars', []):
        src = v if v.startswith(('http', '/')) else os.path.join(AV_DIR, v + '.webp')
        avs.append(f'<img src="{src}">')
    L, R = spec['left'], spec['right']
    rep = dict(
        BG=bg,
        BGFIT='center/auto 720px' if spec.get('bgfit') == 'raw' else '0 0/1280px 720px',
        ROUND=spec['round'], TITLE=spec.get('title', 'S.I.T BATTLE LEAGUE'),
        DATE=spec['date'], VENUE=spec.get('venue', ''),
        BIG=spec['big'], BIGSIZE=str(spec.get('bigsize', 168)), SUB=spec['sub'],
        LN=L['name'], LC=L['color'], LH=L['label'], RN=R['name'], RC=R['color'], RH=R['label'],
        SCORE=spec['score'], AV=''.join(avs), RING=spec.get('ring', '#ffc83d'),
        AVCLS='one' if len(avs) == 1 else 'three')
    h = open(os.path.join(HERE, 'thumb_tpl.html'), encoding='utf-8').read()
    for k, v in rep.items():
        h = h.replace('{{' + k + '}}', v)
    if spec.get('bigsize', 168) < 168:
        h = h.replace('top:170px', 'top:190px')
    assert '{{' not in h, 'テンプレートに埋まっていない項目がある'
    html = os.path.join(tempfile.gettempdir(), 'thumb_' + os.path.basename(out) + '.html')
    open(html, 'w', encoding='utf-8').write(h)
    if not render:
        d = os.path.join(tempfile.gettempdir(), 'bey_thumb')
        os.makedirs(d, exist_ok=True)
        render = os.path.join(d, 'render')
        if not os.path.exists(render):
            subprocess.run(['swiftc', '-O', os.path.join(HERE, 'thumb_render.swift'), '-o', render], check=True)
    subprocess.run([render, html, out], check=True)

if __name__ == '__main__':
    main()
