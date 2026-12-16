# 2026-12-15 · Claude · P05-3 金档准备（二）：大魔导杖来源实走、专属误列、提案规则用例（金档仍关）

回 [acceptance.md「P05-3 金档准备裁决」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md)、[tasks.md「P05-3 金档准备」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/tasks.md)（main `e414e86fa`）。分支 `collab/p05-3-purple`，PR [#1354](https://github.com/oZlUche/packsoudc/pull/1354)。

- 代码：`b5cdbe4ba`（准备二）+ `88a15598e`（工具警告归零）。
- 已合入修复线的 QA-Catalog-Reason：`2161e2b96`、`d9319fb57`。
- **正式配置没改：金档关、名单空。**

## 1. 大魔导杖来源：大魔导师战利品，正常来源可达

工具 `tools/p05/gold_route_seeds.gd`，证据见 [route_seeds_21-120.tsv](../../reports/testing/evidence/2026-12-14-p05-3-gold-prep/route_seeds_21-120.tsv)。

**控制项**
- 标准章节（free_mode，敌人池 standard_ruins），标准套装 `data/loadouts/standard.tres`。
- 玩家血量 10000：只是为了能打赢。
- 掉率、门槛都没动。

**来源链**
- 大魔导师只出现在 `standard_ruins` 的 core_ring / inner 的精英点或核心点（权重 0.6），招牌大魔导杖一定在它的棋盘上。
- 打赢后，按 `DropResolver.owned_chance` 掉落随身物：战斗胜利 → `loot_ready` → `_offer_loot(fresh)`，按件记录。

**种子扫描结果（21..120）**
- 有 9 张图出现了大魔导师。
- 种子 86 走通：点 41 打赢，大魔导杖编号 27 掉进战利品，按件记 `grand_magus_staff`，来源 loot。放进背包后走到撤离点真实撤离，认证包含 `grand_magus_staff`。
- 9 张里 6 张打赢没掉，2 张路上先进了撤离点（本局结束），1 张即种子 86。

**定成用例**：`test_p05_gold_prep.run_route`（种子 86）。断言依次是：点 41 是大魔导师 → 走到开打前 → 打赢，战利品里有它 → 按件记、来源 loot → 放进背包 → 背着走到撤离点 → 真实撤离 → 认证有它 → 存盘重载后资格在 → 正式配置给「不在名单」→ 提案规则下能做。

普通搜索在这批种子里没有翻出过大魔导杖；按裁决有一条正常来源就够，没有放宽门槛或掉率。

## 2. 提案配置下的宝石与卷轴（隔离，跑完恢复）

- `run_grand_gems`：
  - 只有稀有度 2 的棱晶时给「要宝石实物」，手挑棱晶给「缺料」。
  - 稀有度 3 的紫晶柱锁着时：不用它，也不拿尘顶，提示「锁着 1 件」。
  - 纯尘被拒，三种做法都做不出，零变化。
  - 解锁后混料只补秘银锭 ×2 和木头格 ×2，尘 = 手算。账上扣紫晶柱、工钱和尘，棱晶不动，成品无词条。
- 共用用例 `check_*`：授权、纯尘、混料、全真料（送词条）、回退（关档不抹资格、规则写错不退回尘补）、旧报价零扣。跟准备（一）一样照跑。
- `tests/ui/test_p05_gold_prep_ui.gd`，中英文各一遍，顺序是：
  1. 没带出过时，说明写原因，按钮灰着；
  2. 只有棱晶时，说明写「要宝石实物」；
  3. 放进紫晶柱后能按，卷轴报价 = 现算报价，做出一件，扣的是紫晶柱；
  4. 恢复正式配置重画后，没有做法键（金档关）。

## 3. 全库校验：专属不靠关档排除

- `CraftCatalog.audit`：`forge_` 专属和材料锭列进**任何**名单都报错，档开没开都一样。
- `test_p05_gold_prep.run_catalog`：在提案规则下（等于模拟开金档）逐 ID 核对，稀有度 4 的 `forge_` 集合 = 实际给「专属 forge」的集合（15 张），大魔导杖放行。
- 负例：误列 `forge_imperial_sword`、把 `smith_mithril_ingot` 误列进紫档、新增一张没归类的金配方，三种都报错。

## 命令与结果

隔离 XDG 与 TMPDIR，Godot 4.7.1：

```sh
godot --headless --path . -s res://tools/p05/gold_route_seeds.gd -- <out.tsv> 21 120   # 9 张有大魔导师，种子 86 认证带出
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_gold_prep     # 含 UI，107 项，退出 0
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_catalog       # 56 项（含修复线 2 个负例），退出 0
bash tools/warnings.sh                                                                 # 共 0 条
GODOT=/usr/local/bin/godot bash tools/test.sh --full                                  # 在 88a15598e 上：通过 62474 项断言，457 个套件，非预期 ERROR 0，EXIT=0
```

## 未覆盖

- 默认遇敌、正常血量下打不打得过大魔导师，掉率多少：本单只证明来源链可达，不评估难度。
- 正式开金档后在实际配置上验证 B5、B10 和图形交互：等放行。
- 真人：待统一验证。
