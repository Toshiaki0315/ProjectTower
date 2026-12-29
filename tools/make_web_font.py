#!/usr/bin/env python3
"""Web版に同梱する日本語フォント（assets/fonts/ProjectTowerJP.otf）を作る。

ブラウザの中ではOSのフォントを使えないので、Web版だけは日本語の字形を自分で持つ必要がある。
元のフォントは源ノ角ゴシック Code JP（SIL Open Font License 1.1）。使う文字だけを抜き出して小さくする。
ライセンスの決まり（予約された名前 'Source' を改変版に使わない）に合わせて、名前を変えている。

使い方（fonttools が必要。作り直すのは、足りない文字が出たときだけでよい）:
  python3 tools/make_web_font.py ~/Library/Fonts/SourceHanCodeJP.ttc
"""
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTCollection

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "assets/fonts/ProjectTowerJP.otf"
SOURCE_NAME = "SourceHanCodeJP-Regular"
FAMILY = "ProjectTower JP"
PAUSE, PAUSE_SUBSTITUTE = 0x23F8, 0x2016  # ⏸ は元のフォントにないので、形の近い ‖ で代える


def jis_characters() -> set[int]:
    """JIS X 0208 の文字（第1・第2水準の漢字、かな、記号）。ビルの名前に普通の漢字を使えるように全部入れる。"""
    found = set()
    for row in range(0xA1, 0xFF):
        for cell in range(0xA1, 0xFF):
            try:
                found.update(map(ord, bytes([row, cell]).decode("euc_jp")))
            except UnicodeDecodeError:
                pass
    return found


def used_characters() -> set[int]:
    """ゲームのコードに出てくる文字（⌘ や ⚠ などの記号も拾う）。"""
    return {ord(c) for path in (ROOT / "scripts").rglob("*.gd") for c in path.read_text(encoding="utf-8")}


def main() -> None:
    fonts = TTCollection(sys.argv[1]).fonts
    font = next(f for f in fonts if f["name"].getDebugName(6) == SOURCE_NAME)
    # 英数字は Godot の標準フォントで描く（パソコン版と同じ見た目にする）ので、ASCII は入れない
    wanted = {c for c in jis_characters() | used_characters() if c > 0x7F}
    options = subset.Options()
    options.layout_features = []
    options.hinting = False
    options.desubroutinize = False
    options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=wanted | {PAUSE_SUBSTITUTE})
    subsetter.subset(font)

    for table in font["cmap"].tables:
        if table.isUnicode() and PAUSE_SUBSTITUTE in table.cmap:
            table.cmap.setdefault(PAUSE, table.cmap[PAUSE_SUBSTITUTE])
    missing = sorted(chr(c) for c in used_characters() if c > 0x7F and c not in font.getBestCmap())

    ps_name = FAMILY.replace(" ", "") + "-Regular"
    for name_id, text in {1: FAMILY, 2: "Regular", 3: ps_name, 4: FAMILY, 6: ps_name}.items():
        font["name"].removeNames(nameID=name_id)
        font["name"].setName(text, name_id, 3, 1, 0x409)
    cff = font["CFF "].cff
    cff.fontNames = [ps_name]
    top = cff.topDictIndex[0]
    top.FamilyName = FAMILY
    top.FullName = FAMILY
    for index, sub_font in enumerate(getattr(top, "FDArray", [])):
        sub_font.FontName = f"{ps_name}-{index}"

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUTPUT)
    print(f"{OUTPUT.relative_to(ROOT)}: {len(font.getBestCmap())}文字 / {OUTPUT.stat().st_size / 1e6:.1f}MB")
    if missing:
        sys.exit(f"ゲームで使う文字が足りません: {''.join(missing)}")


if __name__ == "__main__":
    main()
