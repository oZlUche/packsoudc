# main 全量变红 r1 修复简报（fix-05）

2026-12-17 · 协调分派 · [认领记录](../qa/工作中/fix-05/main-full-red-r1.md) · 分支 `fix/main-full-red-r1` → PR 目标 `main`（勿合并）· 发现于 [QA-Entrust-Coverage main 收尾全量](https://github.com/oZlUche/packsoudc/blob/fix/QA-Entrust-Coverage-main-exit-r1/docs/reports/testing/evidence/2026-12-17-qa-entrust-main-exit/full.txt)

## 1. 原因

main 全量四类失败都来自 03add4eab（开发版模块开关面板）和 b9366982d（模块过滤），外加一直没合的 #1364 那批 field_kit 警告：

- 面板「自然生长」说明写「暂停按行动点生长和扎根」：179 定「行动点」退役，玩家面前只说「步」。
- 「食堂餐」的「餐」不在字集与子集字体里。
- 面板与设置页分页签新增 7 处 add_theme_，棘轮 82 > 75。
- `countdown_module.gd` 的 `@warning_ignore("integer_division")` 标在 `if` 上而不是整除那行；`run_module.gd` 的 `_used` 只由 `RunState` 读写，本类不用 → 私有变量未用；field_kit 11 条整除。

## 2. 修法

- 文案：「暂停按步生长和扎根。」英文不动。
- 字集按并集只加「餐」（全量重算会删 L2-11 候选还在用的 8 个字，不删），重出四份子集字体。
- add_theme_：面板自身间距 `UiTheme.spacing`、网格横竖不同间距新加 `UiTheme.gaps(c, h, v)`、右边距 `UiTheme.margins`、两处键盘焦点框收成 `ModalFocus.ring(b)`、保存反馈色改 `UiTheme.label` + `retone_label`（按底重算，同原 for_tone）。数值与外观不变，棘轮上限不动（82 → 75）。
- 警告：整除注解挪到 `return` 行；`_used` 加 `unused_private_class_variable` 忽略并注明由 `RunState.install_module` 读写；field_kit 照 #1364 原样补 11 处注解。
- 代码 `542e0f3ce`。

## 3. 自测

见 [full.txt](../../reports/testing/evidence/2026-12-17-main-full-red/full.txt)：`--full` 60698 项 / 441 套件全过，警告 0，EXIT 0。

## 4. 未覆盖与交接

- 保存反馈标签的变体从 LABEL_DIM 换成默认（字色仍是治疗绿 / 生命红按底重算），未做图形截图对照。
- #1364 合并时与本分支 field_kit 改动相同，可直接关掉 #1364 或合并时取任一边。
- 纹理退出错误按协调意见不动（待 Codex）。
- 接收人：检验线复测。
