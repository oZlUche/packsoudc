# P05-7 · 最终候选加工回退核验

2026-12-16 · [#1601](https://github.com/oZlUche/packsoudc/pull/1601) · [两问与放行决定](../../collaboration/推进/acceptance.md#p05-final-rollback) · [检验交接](../../collaboration/qa/未解决区/QA-Process-Coverage.md)

**加工开关和待选恢复通过本轮定向验证。P05 尚未放行。**

## 候选与证据

被测代码 [`af934a247df3e3e41036c210db163416043d32e5`](https://github.com/oZlUche/packsoudc/commit/af934a247df3e3e41036c210db163416043d32e5)。用 Git 核实 `cb1154ebf`、刷新 `5b17cac53`、补槽 `568a1817c`、转移 `4f5caab9f` 均在祖先链。到 `bc9d283bf` 只增改文档和证据，主线基线至 `cd4224e30` 也仅文档变化。比对转移分支后的加工开关、报价、提交、导入和铁匠铺页签。按[迁移约定](https://github.com/oZlUche/packsoudc/blob/af934a247df3e3e41036c210db163416043d32e5/core/meta/meta_migrations.gd#L1-L8)与[副本条件](https://github.com/oZlUche/packsoudc/blob/af934a247df3e3e41036c210db163416043d32e5/core/meta/meta_save.gd#L52-L69)核对保持版本 10 的影响，同版本不会触发自动备份。

## 主线实测

Linux 隔离目录，导出该提交的 core、ui、assets、data、project.godot、tests 与 tools，独立 HOME，Godot `4.7.1.stable.official.a13da4feb`。项目根目录 `godot --headless --import` 退出 0，`godot --headless -s res://tests/run_tests.gd -- /test_p05_rollback` 退出 0。[规则 25 项](https://github.com/oZlUche/packsoudc/blob/af934a247df3e3e41036c210db163416043d32e5/tests/run/test_p05_rollback.gd)与[界面 9 项](https://github.com/oZlUche/packsoudc/blob/af934a247df3e3e41036c210db163416043d32e5/tests/ui/test_p05_rollback_ui.gd)共 34 项通过，跳过 0。定向日志未见脚本或引擎错误。

- 用测试规则切换三项开关。先取得报价，关闭后重新报价与旧报价提交均拒绝。核对余额、计数、待选、仓库和磁盘字节不变。重开后报价键一致。
- 刷新付 80 金、40 尘后关闭入口并读档，余额 920 金、960 尘，计数 1。第三槽锁位和待选保护仍在。换新后重读，待选和保护解除，第三槽保留新词条和锁位。
- 界面走留旧分支。全关有待选时仅留刷新入口，结清后收起加工入口，普通配方和补箭保留。重开恢复三项。
- 预期负例包含非字典、非布尔子项和未知键。显式空值的导入判定仅作静态疑点，已记原单。未实际降版，未验真实玩家存档。

## 引用与缺口

[修复线简报](https://github.com/oZlUche/packsoudc/blob/bc9d283bfbab7b074a9260e5aa3f14567059ab84/docs/collaboration/推进/2026-12-16-claude-P05-7-final.md)及[全量摘要](https://github.com/oZlUche/packsoudc/blob/bc9d283bfbab7b074a9260e5aa3f14567059ab84/docs/collaboration/推进/evidence/2026-12-16-p05-7-final/full_af934a247.txt)在候选上报 469 套件、64870 项断言、退出 0。附件后半退出 1 属于旧对照 `247d177f0`。这里引用自测，未代跑检验线全量。B8～B11 差集、旧档与图形等见原单，待同版 B12 独立报告再决定放行。真人与实机未测。
