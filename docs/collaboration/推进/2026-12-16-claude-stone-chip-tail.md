# 石签没按下时掉末尾的词（修复线）

- 来源：二线（claude-2）做 L2-05 自然接枝演练窗时发现（中文小号、大号），交修复线。未在检验未解决区建档；排查 Codex 如需编号可另建记录，本修复照填。
- 分支：`fix/stone-chip-tail`，从 main `ce3822cb1` 切出，PR 回 main（不合并）。缺陷在 main 与所有用到 `StoneChip` 的分支上都在。
- 可测：`c9129f3f8`。证据：[evidence/2026-12-16-stone-chip-tail/](evidence/2026-12-16-stone-chip-tail/)。

## 原因

`ui/widgets/stone_chip.gd` 的签宽按粗体量，这样选中换粗体时不跳宽。平时（没按下、悬停、不可用）却用常规体画，画字的限宽仍是粗体字宽。

常规体里的数字和空格比粗体宽一两像素。签刚好是最小宽时（放在不拉伸的横排里就是），常规体放不下，引擎按限宽把末尾裁掉，没有省略号。比如「只缺 1」少了「1」，「先 1 层后 10 层」只剩「先 1 层后 1」。开关行同理。

无头测里量得「只缺 1」小号常规 50、粗体 49；真渲染下字体过采样，差得更多，「先 1 层后 10 层」小号也会裁（见截图）。

## 改动

新增 `StoneChip.text_layout()`，给出当前这一态画字用的字体、起点、对齐与限宽，`_draw` 照它画。量字宽和画字用同一个字体、在同一时刻，所以真渲染下的差别也覆盖得到。

- **选项签**：放得下时照旧居中、限宽。放不下时整句居中，往两边各让出一半（最多一两像素，落在 19 像素的边距里），不限宽。
- **开关行**：放不下时不限宽。
- **选中态（粗体）**：本来就按它留宽，照旧。
- **目录条**：照旧限宽，长标题本来就该裁。

签的大小、粗体留宽、色样、开关印都不变。

## 测试

`tests/ui/test_stone_chips.gd` 新增 `frame_chip_regular_tail`：

- 小、中、大三档，中英带数字的 6 句，选项签、开关行各放到最小宽。
- 平时检查三点：用常规体；不限宽或限宽放得下整句；整句在签里。
- 放得下的选项签照旧居中、限宽；选中态粗体照旧居中、限宽到粗体宽。
- 目录条照旧限宽。
- 还断言样本里确有常规体比粗体宽的，不然这条测不到。

| 情况 | 结果 |
|---|---|
| 修复后 | `test_stone_chips` 197 全过；用到石签的 `test_bag_window_232` 71、`test_encyclopedia` 1019、`test_altar` 88、`test_theme` 182 全过；`check_scripts` EXIT 0（[suites.txt](evidence/2026-12-16-stone-chip-tail/suites.txt)） |
| 变异 old_trim（`text_layout` 一律按修复前的居中限宽） | 6 / 197 失败，全是「只缺 1」「先 1 层后 10 层」常规体放不下的几条（[mutation_old_trim.txt](evidence/2026-12-16-stone-chip-tail/mutation_old_trim.txt)） |
| 告警 | 只有 main 上已有的 `tools/field_kit` 11 条整数除法（#1364），石签与新测 0 条（[warnings.txt](evidence/2026-12-16-stone-chip-tail/warnings.txt)） |
| 截图（真渲染，上行小号、下行大号：平时、选中、长句、开关行） | 修复前 [chip_tail_before.jpg](evidence/2026-12-16-stone-chip-tail/chip_tail_before.jpg) 掉「1」和「0 层」；修复后 [chip_tail_after.jpg](evidence/2026-12-16-stone-chip-tail/chip_tail_after.jpg) 整句都在 |

截图探针（未入库，文本在证据夹 [probe_chip_tail.gd.txt](evidence/2026-12-16-stone-chip-tail/probe_chip_tail.gd.txt)）：复制到仓库根目录为 `zz_probe_chip_tail.gd`，然后运行：

```
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://zz_probe_chip_tail.gd -- out.png
```

## 合流提示

`fix/QA-Faithless-Scout-Chip`（#1558）和 `fix/QA-Brute-Delay`（#1571）也改了 `stone_chip.gd`，加的是焦点框。用 `git merge-tree` 试合，两条都无冲突。

## 未做（待统一验证）

- 没跑快速档全量。只改了石签画字，签的大小不变，跑了所有直接用到石签的套件。
- 没逐个窗口截图（设置屏、百科、神坛、各演练窗）。
- 没加变更记录行（合并时按当时第一行 +0.01 补）。
