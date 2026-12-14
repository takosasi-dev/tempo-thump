# render.py の連番を、物ごとに 1 枚のシート(assets/sprites/<物>.png)とコマの表(<物>.json、共通 §5.3 の形)にまとめる。
# 使い方: python tools/art/pack.py <render.py の出力> <assets/sprites>
# 検査: json のコマの数が連番の PNG の数と一致しなければ終了コード 1(AC-11)。不透明な所の平均の色を印字する(照りで色が寄っていないかを見る)。
# meta の pack が "crop" の物(大きな枠の敵・ボス・背景)は、コマを絵のある所で切り詰めて棚に詰める(足元の点もずらす)。
# 写し元: knock-chain の tools/art/pack.py(コミット 242bcba)。動きの拍の長さ beats(仕様書 §9.9)を表に写す。
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageStat

SCALE = 0.5  # 2 倍で描いて画面では半分(共通 §5.2)
PAD = 6  # crop で詰める時のコマの間(px。ミップマップで隣の絵がにじまない)
MAX_WIDTH = 4096  # crop で詰めるシートの幅の上限


def avg_color(images):
    total, n = [0.0, 0.0, 0.0], 0
    for im in images:
        mask = im.getchannel("A").point(lambda a: 255 if a > 200 else 0)
        st = ImageStat.Stat(im.convert("RGB"), mask=mask)
        if st.count[0]:
            total = [t + m * st.count[0] for t, m in zip(total, st.mean)]
            n += st.count[0]
    return "#%02X%02X%02X" % tuple(round(v / max(n, 1)) for v in total)


def _cropped(im, pivot):
    """絵のある所(と 1 px)で切り詰めた画像と、それに合わせた足元の点。空のコマは足元の 1 px。"""
    box = im.getchannel("A").getbbox() or (pivot[0], pivot[1], pivot[0] + 1, pivot[1] + 1)
    box = (max(box[0] - 1, 0), max(box[1] - 1, 0), min(box[2] + 1, im.size[0]), min(box[3] + 1, im.size[1]))
    return im.crop(box), [pivot[0] - box[0], pivot[1] - box[1]]


def _shelves(sizes):
    """大きさ [(w, h)] を、決まった幅の棚に左から順に置く。[(x, y)] と全体の高さ。コマの間は PAD 空ける(縮めた絵で隣がにじまない)。"""
    area = sum((w + PAD) * (h + PAD) for w, h in sizes)
    width = min(MAX_WIDTH, max(max(w for w, _ in sizes), math.ceil(math.sqrt(area * 1.15))))
    out, x, y, shelf = [], 0, 0, 0
    for w, h in sizes:
        if x > 0 and x + w > width:
            x, y, shelf = 0, y + shelf + PAD, 0
        out.append((x, y))
        x += w + PAD
        shelf = max(shelf, h)
    return out, y + shelf


def pack(thing: Path, out: Path) -> bool:
    meta = json.loads((thing / "meta.json").read_text(encoding="utf-8"))
    w, h = meta["size"]
    anims = meta["animations"]
    crop = meta.get("pack") == "crop"
    doc = {"version": 1, "name": meta["name"], "scale": SCALE, "animations": {}}
    ok = True
    all_images = []
    cells = []  # [(動き, コマの番号, 画像, 足元の点)]。crop なら絵のある所で切り詰めた物
    for row, (name, a) in enumerate(anims.items()):
        files = sorted((thing / name).glob("*.png"))
        if len(files) != len(a["frames"]):
            print(f"NG  {meta['name']}/{name}: 連番 {len(files)} 枚、表 {len(a['frames'])} コマ")
            ok = False
            continue
        for i, (f, fr) in enumerate(zip(files, a["frames"])):
            im = Image.open(f).convert("RGBA")
            all_images.append(im)
            pivot = list(fr["pivot"])
            if crop:
                im, pivot = _cropped(im, pivot)
            cells.append((name, i, im, pivot))
        doc["animations"][name] = {"fps": a["fps"], "loop": a["loop"], "frames": []}
        if "beats" in a:
            doc["animations"][name]["beats"] = a["beats"]
    if crop:  # 棚に左から詰める(動きの境は見ない)
        at, height = _shelves([c[2].size for c in cells])
        sheet = Image.new("RGBA", (max(x + c[2].size[0] for (x, _), c in zip(at, cells)), height), (0, 0, 0, 0))
    else:  # 動き 1 つに 1 行、コマは枠の大きさのまま
        rows = list(dict.fromkeys(c[0] for c in cells))
        at = [(c[1] * w, rows.index(c[0]) * h) for c in cells]
        sheet = Image.new("RGBA", (max(len(a["frames"]) for a in anims.values()) * w, len(anims) * h), (0, 0, 0, 0))
    for (x, y), (name, i, im, pivot) in zip(at, cells):
        sheet.alpha_composite(im, (x, y))
        fr = anims[name]["frames"][i]
        doc["animations"][name]["frames"].append({"x": x, "y": y, "w": im.size[0], "h": im.size[1], "pivot": pivot, "marks": fr["marks"]})
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / f"{meta['name']}.png", optimize=True)
    (out / f"{meta['name']}.json").write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    counts = ", ".join(f"{k} {len(v['frames'])}" for k, v in doc["animations"].items())
    print(f"{'OK' if ok else 'NG'}  {meta['name']}: {sheet.size[0]}x{sheet.size[1]}、{counts}、平均の色 {avg_color(all_images)}")
    return ok


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(sys.argv) != 3:
        print("使い方: python tools/art/pack.py <render.py の出力> <assets/sprites>")
        return 2
    src, out = Path(sys.argv[1]), Path(sys.argv[2])
    things = sorted(p for p in src.iterdir() if (p / "meta.json").exists())
    if not things:
        print(f"{src} に meta.json のある物が無い")
        return 1
    return 0 if all([pack(t, out) for t in things]) else 1


if __name__ == "__main__":
    sys.exit(main())
