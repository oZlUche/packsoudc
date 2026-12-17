# QA-Character-Glyphs · r1 修复简报（fix-05）

2026-12-16 · [原单](../qa/未解决区/QA-Character-Glyphs.md) · [认领记录](../qa/工作中/fix-05/QA-Character-Glyphs-r1.md) · 分支 `fix/QA-Character-Glyphs` → PR 目标 `main`（勿合并）

## 1. 原因

- 子集字体按 `assets/fonts/charset.txt` 裁，字集由 `tools/font_charset.py` 扫 data/ui/core/tools 的文本生成。已裁定的正式名称（[园丁八问](acceptance.md#garden-rules)第 8 问「园丁、移栽、借土、嫁接」，[布鲁图斯第 5 问](acceptance.md#brutus-a2)「压舱」，[L1-14](acceptance.md#wealth-a1)「敌人财富」）还没写进任何文本，所以「园、土、栽、嫁、舱、财」没进字集，候选只能用过渡名。
- 另：`tools/field_kit/alchemy.gd` 新增「奶、酪、俯」后没重裁，main 全量的 168 字体覆盖 4 项失败。

## 2. 修法

- `tools/font_charset.py` 固定字表加一行预留「园丁移栽借土嫁接压舱敌人财富」（注明出处，接入后可删）。
- `charset.txt` 只增不减：在 main 现有字集上并入新扫结果，净增「园土栽嫁舱财奶酪俯」9 字（2303 → 2312）。直接全量重生成会顺带删掉「哦室晾煮熬盔融贬」8 个 main 文本里已不用的字，但 L2-11 候选的「熬汤」等仍在用，合流后会缺字，所以保留。
- `tools/subset_fonts.sh`（原始字体 `/mnt/project-files/art/fonts/chosen`，fonttools 4.69.1）重裁思源宋体 Medium / Black、朱雀仿宋、展示体；Cinzel 不按字集裁，输出未变。
- 名称引用：候选按裁定保留过渡名（L2-11 06P3/06S3/06S4、L2-10 03P4、L1-14 收益行），本单不改开发候选；正式接入时直接写正式名。园丁「嫁接」与自然神「接枝」分属不同牌号，本单未做任何全局替换。

## 3. 在途冲突

- [#1601](https://github.com/oZlUche/packsoudc/pull/1601)（P05-7 候选）重裁同四个字体，字集只增「俯奶酪」。字集文本可自动合并；子集是二进制，后合并的一方在合流结果上重跑 `python3 tools/font_charset.py`（再按本简报保留旧字）与 `bash tools/subset_fonts.sh` 即可，结果与两边字集的并集一致。

## 4. 自测

| 命令（Godot 4.7.1） | 结果 |
|---|---|
| fontTools 逐字查四个子集 cmap（证据 `docs/reports/testing/evidence/2026-12-16-qa-character-glyphs/glyphs.txt`） | 9 字在四个字体都有字形；字集内全部汉字在思源宋体 Medium 都有字形 |
| `bash tools/test.sh --related test_fonts_168 test_theme`（`3983f0b4e`） | 224 项通过，内容校验通过，退出 0 |
| `bash tools/test.sh --full`（`3983f0b4e`） | 59856 项 / 437 套件全部通过（168 字体覆盖转绿），0 SCRIPT ERROR、0 非预期 ERROR；退出 1 仅因警告门 11 条 INTEGER_DIVISION（`tools/field_kit`，main 既有，不在本单范围） |

## 5. 未覆盖与交接

- 未开图形界面截取三档字号下的正式名称：正式名称尚无接入入口。检验线在正式接入时核实际加载字形、中英三档和自然神对照。
- 接收人：检验线复测；正式接入名称的开发线（claude-2 的 L2-10/L2-11，claude-1 的 L1-14）在合流 main 后改正式名。
