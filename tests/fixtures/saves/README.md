# 真实存档回归样本（173 §3.4）

每个子目录是一份存档，目录名用日期（`2026-10-20/`），里面放 `meta.json`、可选 `run.json`，以及 `expected.json`：

```json
{"refunded": ["sniper"]}
```

`tests/run/test_save_reliability_173.gd` 把每一份读一遍，断言：读得回来、报告里 `dropped` 为空、
折钱的道具 id 和 `expected.json` 的 `refunded` 一致（没写就必须为空）。

- **作者的真实存档**（待定 3 A）：每次升版或每月放一份。存档在
  `%APPDATA%\Godot\app_userdata\背包搜打撤\slots\<n>\` 下（`meta.json` / `run.json`），几 KB，没有隐私。
- 合并前想知道这次更新会不会动到自己的档：`bash tools/check_saves.sh`（只读，打印每一位的修复报告，不写文件）。
- `2026-10-14-synthetic/` 是合成样本（不是真实存档）：模拟删了三件、改名一件、一件放不回原位，守着对账层本身。

## P00 冻结样本

`2026-12-13-p00-*` 来自 `b86a8da6d` 的隔离测试槽，全为合成数据。11 个局外档 v9、6 个配对局内档 v8，预期零丢失、零折钱。只读原件，迁移测试另写副本。后续更新规则时保留这些输入，按版本新增样本。

| 目录后缀 | 冻结时刻 |
|---|---|
| new / unlocked | 全新档 / 跳过序章后注入 731 金，旧规则已开放双图 |
| packed | 放入断水、品质 2 短剑、自然赐福药膏，再用纱布填满仓库 |
| intro | 接受序章教学，尚未处理开场事件 |
| ruins / clock | 两张正式图各自出发已扣款，尚未选落点 |
| open / sealed | 废墟移入纱布尚未封存 / 沙漏已封存 |
| due | 沙漏倒计时已归零，尚未写回局外 |
| loot / returned | 废墟撤离待收纳 / 已收纳。loot 来自独立重放，出征 ID 不同 |

[P00 用例](../../run/test_p00_baseline.gd) 刻意用 unlocked 或 returned 的局外副本配 ruins 的局内副本，分别模拟出发未提交和结算后残留。其余按目录配对。[复跑步骤与预期账目](../../../docs/reports/testing/2026-12-13-p00.md)
