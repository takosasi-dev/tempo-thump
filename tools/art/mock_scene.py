"""シートから面の画面を 1 枚に組む確認画像(窓なしでは画面を撮れないため。Phase 5)。区域 1〜4 を 2×2 に並べて docs/ に書く。
背景(奥・手前)→ 床の線 → 敵(予兆の絵は数えの色を掛ける)→ ボス(太鼓の型は大太鼓、構えの型は盾を重ねる)→ 殴る人。置き方は ui/stage_view.gd と同じ
(シートの scale と足元の点、床の線 y = 560)。使い方: python tools/art/mock_scene.py <assets/sprites> <出力.png>"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

FLOOR = 560
BOSS_DRUM_DX, BOSS_SHIELD_DX = 130, 105  # core/balance.gd と同じ値
TELL = (1.0, 1.0 - 0.4 * 0.85, 1.0 - 0.5 * 0.85)  # 数え 1 の色(ui/enemy_art.gd の tell_tint)


class Sheets:
    def __init__(self, folder):
        self.folder, self.cache = Path(folder), {}

    def put(self, canvas, name, anim, i, x, y, face=1, tint=None):
        if name not in self.cache:
            self.cache[name] = (Image.open(self.folder / f"{name}.png").convert("RGBA"),
                                json.loads((self.folder / f"{name}.json").read_text(encoding="utf-8")))
        img, doc = self.cache[name]
        fr = doc["animations"][anim]["frames"][i]
        s = doc["scale"]
        im = img.crop((fr["x"], fr["y"], fr["x"] + fr["w"], fr["y"] + fr["h"]))
        px, py = fr["pivot"]
        if face < 0:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
            px = fr["w"] - px
        im = im.resize((max(1, round(fr["w"] * s)), max(1, round(fr["h"] * s))), Image.LANCZOS)
        if tint:
            bands = [b.point(lambda v, k=k: min(255, int(v * k))) for b, k in zip(im.split()[:3], tint)]
            im = Image.merge("RGBA", (*bands, im.split()[3]))
        canvas.alpha_composite(im, (round(x - px * s), round(y - py * s)))


def scene(sh, area):
    c = Image.new("RGBA", (1280, 720), (27, 24, 32, 255))
    sh.put(c, f"bg_{area}", "far", 0, 0, FLOOR)
    sh.put(c, f"bg_{area}", "mid", 0, 0, FLOOR)
    d = ImageDraw.Draw(c)
    d.line([(0, FLOOR), (1280, FLOOR)], fill=(255, 255, 255, 64), width=2)
    sh.put(c, "guard", "idle", 0, 110, FLOOR, 1)
    sh.put(c, "puncher", "tell", 0, 290, FLOOR, -1, TELL)
    sh.put(c, "twin_a", "attack", 0, 600, FLOOR, -1)
    bx = 860
    if area == 3:  # 太鼓の型: 大太鼓を前に置き、拍の頭で叩く
        sh.put(c, "props", "drum", 0, bx - BOSS_DRUM_DX, FLOOR, -1)
        sh.put(c, f"boss_{area}", "drum", 0, bx, FLOOR, -1)
    else:
        sh.put(c, f"boss_{area}", "tell_slam" if area == 1 else "idle", 0, bx, FLOOR, -1, TELL if area == 1 else None)
    if area in (2, 4):  # 構えの型: 前に盾
        sh.put(c, "props", "shield", 0, bx - BOSS_SHIELD_DX, FLOOR, -1)
    sh.put(c, "drummer", "drum", 0, 1060, FLOOR, -1)
    sh.put(c, "rusher", "tell", 0, 1190, FLOOR, -1, TELL)
    sh.put(c, "brawler", "idle", 0, 440, FLOOR, 1)
    d.ellipse([440 - 64, FLOOR - 16, 440 + 64, FLOOR + 16], outline=(242, 225, 76, 255), width=4)
    for x, y in ((290, FLOOR - 186), (1190, FLOOR - 186), (bx, FLOOR - 300)):  # 数えの丸(字は省く。ボスは BOSS_COUNT_Y)
        d.ellipse([x - 26, y - 26, x + 26, y + 26], fill=(26, 20, 32, 255), outline=(242, 225, 76, 255), width=3)
    return c


def main():
    sh = Sheets(sys.argv[1])
    out = Image.new("RGB", (2560, 1440))
    for a in range(1, 5):
        out.paste(scene(sh, a).convert("RGB"), (((a - 1) % 2) * 1280, ((a - 1) // 2) * 720))
    out.save(sys.argv[2], optimize=True)
    print(sys.argv[2])


if __name__ == "__main__":
    main()
