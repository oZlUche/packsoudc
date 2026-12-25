#!/usr/bin/env python3
"""百科搜索用的读音表：读音 → 字，写成 core/text/pinyin.json（core/text/page_search.gd 读它，认同音字和拼音）。

收 GB2312 一级常用字，加上打包字体里有的汉字。要 pypinyin：python3 -m pip install pypinyin。字集加了新字以后重跑。
"""
import collections
import os

from pypinyin import Style, pinyin

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARSET = os.path.join(ROOT, "assets", "fonts", "charset.txt")
OUT = os.path.join(ROOT, "core", "text", "pinyin.json")
# 一个字最多记几个读音（后面的多是古音、方言音）
MOST = 3


def chars() -> set:
    out = set()
    for high in range(0xB0, 0xD8):
        for low in range(0xA1, 0xFF):
            try:
                out.add(bytes([high, low]).decode("gb2312"))
            except UnicodeDecodeError:
                pass
    with open(CHARSET, encoding="utf-8") as fh:
        out |= {ch for ch in fh.read() if "\u4e00" <= ch <= "\u9fff"}
    return out


def main() -> None:
    table = collections.defaultdict(list)
    found = chars()
    for ch in sorted(found):
        for sound in pinyin(ch, style=Style.NORMAL, heteronym=True)[0][:MOST]:
            if sound.isascii() and sound.isalpha():
                table[sound].append(ch)
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        rows = ['  "%s": "%s"' % (sound, "".join(table[sound])) for sound in sorted(table)]
        fh.write("{\n" + ",\n".join(rows) + "\n}\n")
    print("%d 个字，%d 个读音" % (len(found), len(table)))


if __name__ == "__main__":
    main()
