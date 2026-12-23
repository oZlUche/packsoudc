# 2026-12-14 · Claude · P05-3 金档准备：名单、专属排除、科技与宝石差异、共用用例（金档仍关）

回 [acceptance.md「P05-3 紫档合批 · 62df4619e」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md)（main `862cf1543`）：「Claude 可并行准备金档普通配方名单、专属排除、科技与宝石差异及共用用例，保持金档关闭」。分支 `collab/p05-3-purple`，PR [#1354](https://github.com/oZlUche/packsoudc/pull/1354)。代码 `9aac6e593`（只有测试和探针，**正式配置没动，金档关、名单空**）。

## 稀有度 4 的铁匠配方（`tools/p05/gold_prep.gd` → [gold_recipes.tsv](../../reports/testing/evidence/2026-12-14-p05-3-gold-prep/gold_recipes.tsv)）

共 16 张：

- **普通配方 1 张：大魔导杖 `smith_grand_magus_staff`。** 铺 3 级，法杖工艺 3 级（同魔导杖）。点名秘银锭 ×2（尘 150/块），木头格 ×2（最低 2，尘 60），宝石格 ×1（**最低稀有度 3**，尘 150）。现在 CraftCatalog 给的排除原因是「档关着」。
- **专属 15 张：`forge_` 焰纹 / 霜纹 / 雷纹系列 14 张 + 帝国佩剑。** 带 `no_random_source`，CraftCatalog 按 `forge_` 前缀自动排除，不用写进 `excluded`。帝国佩剑第 0 格（金属最低 4）本来就不能用尘补。

## 和紫档的差异

| 项 | 魔导杖（紫） | 秘银长剑（紫） | 大魔导杖（金） |
|---|---|---|---|
| 科技 | 法杖工艺 3 | 秘银冶炼 1 | 法杖工艺 3 |
| 宝石格 | 第 0 格 ×2，最低 2 | 第 0 格 ×1，最低 2 | **第 1 格** ×1，**最低 3** |
| 可尘补 | 铁木、秘银锭 | 火腺、秘银锭 ×2、金属格 | 秘银锭 ×2、木头格 ×2 |

宝石格在第 1 格：real_only 按种类（`{"slot": "gem"}`）声明，不按格位，键自动对上 `slot:1`。最低 3 意味着棱晶（稀有度 2）紫档够、金档不够，要紫晶柱这一档。

## 提案（等 Codex 定）

照紫档裁决类推：金档门槛 extracted、只列大魔导杖、宝石格写进 `real_only`，木头格和秘银锭照原补缺。这套规则在测试里叫 `_proposal()`，能过全库校验。正式配置等 Codex 确认后再改，改的时候只需要动 `craft_rules.json` 两处（tiers.4、real_only）。

请 Codex 定：

1. 金档门槛沿用 extracted 吗？
2. 宝石格必须实物吗？
3. 15 张 forge_ 专属按前缀自动排除就行吗？还是要逐张写进 `excluded`？

## 共用用例

`test_p05_purple_batch` 的授权、纯尘、混料、全真料、回退、旧报价六组抽成 `check_*(t, cases, tag)`，紫档照旧跑（176 项不变）。改动只有两处：

- 材料格放「能顶格的最便宜一件」，最低品质照配方读。
- 回退时恢复到进来时的规则，不重读文件。

金档行 `GOLD_CASES` 在 `test_p05_gold_prep`（57 项）里，在提案规则下跑这六组，跑完恢复正式配置。另外两组单独检查：

- `run_config`：正式配置下金档关、名单空，大魔导杖给「不在名单」，全库校验无错，16 张的排除原因如上。
- `run_differences`：上面那张差异表，以及棱晶不顶、紫晶柱顶。

金档放开后只需要补两样：实走路线（大魔导杖的来源种子）和中英文卷轴帧。

## 命令与结果

隔离 XDG 与 TMPDIR，Godot 4.7.1：

```sh
godot --headless --path . -s res://tools/p05/gold_prep.gd -- <out.tsv>                # 金档配方 16 张
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_gold_prep     # 57 项，退出 0
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple_batch  # 176 项，退出 0
bash tools/warnings.sh                                                                 # 共 0 条
GODOT=/usr/local/bin/godot bash tools/test.sh --full                                  # 在 9aac6e593 上：通过 62256 项断言，456 个套件，非预期 ERROR 0，EXIT=0
```

## 未覆盖

- 金档的来源（搜索、敌人、集市）、实走路线、卷轴帧：要等金档规则定下来。
- 真人：待统一验证。
