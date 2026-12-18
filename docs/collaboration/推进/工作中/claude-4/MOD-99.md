# MOD-99 · 集市付费刷新与返营补货分开结算 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-99](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m99) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 0d660cf3 |
| 认领时间 | 2026-12-18 01:47 UTC |
| 基线 | `cdf45afab27acacf718c587d548c31f55b5d5f6d`（#1797，MOD-05） |
| 分支 | `collab/mod-99-market-restock-r1` → `collab/mod-05-camp-r1` |

## 写入范围

本记录与同级 `MOD-99-evidence/`；新增 `core/meta/mod_99/`、`tests/**/test_mod_99_*`、`tools/mod_99_*` 及对应 UID。MOD-05 实现、集市原商品池 / 权重 / 费用、存档、注册表、界面与双语只读；公共入口与正式接线交一线。

## 下一交件点

A1：为 refresh_market（付费）与 after_run_market（免费返营补货）分设提交入口，沿用 Mod05CampHost 的两项开关。付费按报价时摊位版本、费用与请求号核对；免费按实际趟号去重；只读预览不抽取。核同趟两次返营、刷新后旧价确认、余额不足、两项分别关、读回重发、提交中断。

## 交件（2026-12-18）

代码与测试 `f054f787a`；证据 [MOD-99-evidence/table.md](MOD-99-evidence/table.md)（`tools/mod_99_market.gd` 输出，本层与原 GameFlow 逐步对照）。MOD-05 实现、Market 与 GameFlow 一行没改；商品池、权重、费用原样。

### A1（亲测：MOD-05 宿主 + 真实 GameFlow / Market）

- 两个新键：`market.paid_refresh`（付费换货）、`market.after_run_restock`（返营免费补货），默认开、坏值只停本项、各管各的；MOD-05 的 `camp.*`（集市、换货、依赖）原样交 MOD-05 快照，本层先问它；存档键 `mod99` = 开关 + 回执本
- 报价 `Mod99Market.quote`：只读，给费用、摊位版本（种子 : 付费次数 : 货列哈希）与余额，不扣不抽
- 付费 `pay(flow, cfg, book, ticket, rid)`：同号同参 = 原回执、同号异参 = mismatch；关项 / MOD-05 拒 / 没集市 / 余额不足 / 摊位版本变了（stale_stall）/ 费用不对（price_changed）一律拒、零消耗、不记回执；全过才调 MOD-05 宿主的 refresh_market
- 免费 `after_run(flow, cfg, book, run_id)`：按实际趟号只补一次、不扣钱；关项那一趟记「跳过」，开回来重发同一趟也不补；新一趟照补
- 提交中断：调原服务前先在回执本记 pending（种子、余额、版本、费用）；下次任何提交先结清：种子已动 = 那次已落账，补记回执（recovered），不再扣；没动 = 丢掉，照常重来

### 对照（证据表 + 测试）

- 逐步与原 GameFlow 比：货列、余额、种子、付费次数在每一步都一样（付费、返营、关项、中断补记）
- 同趟两次返营：第二次 done，种子不动；换货价从头算照原规则
- 换货后用旧报价确认 → stale_stall；报价后锁一格 → stale_stall；费用不对 → price_changed；余额不足 → poor；都零消耗，报价也标不可
- 两键分别关：关付费 = 付费拒、返营照补、固定摊照买；关补货 = 那一趟跳过、付费照换；两键都关 = 买照常；MOD-05 关换货 = 两项都按原规则停
- 读回重发：回执本存读一字不差（整数不变浮点），读回后重发付费 / 返营都是原回执；旧档无 `mod99` = 全开、空回执本

### 阻断调用点

- 原 `GameFlow.refresh_market` 没有报价版本与请求号；原 `after_run_market` 没有趟号：正式接线要宿主在集市页报价、确认时带 ticket + 请求号调 `pay`，返营时带趟号调 `after_run`（`Mod99Market.BLOCKED`、`Mod99Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_99`（`f054f787a`） | 通过 36 项 | 0 |
| 同上 `-- test_mod_05` / `-- test_layering` | 通过 249 项（2 套件）/ 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_99_market.gd` | 16 步本层与原对照 | 0 |
| `WARN_PORT=6093 bash tools/warnings.sh` | 只有基线整除警告，本卡 0（测试里 `seed` 改名已修） | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 60809 项 / 442 套件通过；非预期 ERROR 只有基线 5 条子窗口独占 | 0 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面（集市页报价与确认）、双语；宿主正式改调与写盘顺序（回执本与 meta 同盘存才保中断可结清）

### 想请 Codex 定的四点

1. 摊位版本含货列（买走一格、锁一格都算变了，旧报价要重报）—— 照这样，还是只看种子与付费次数？
2. 关补货那一趟记「跳过」，开回来也不补这一趟 —— 照这样？
3. 拒绝（过期、余额不足等）不记回执，同号可改正后再交 —— 照这样，还是同号一旦被拒就作废？
4. 中断结清以种子是否前进判定已落账 —— 照这样？

### 余量

本卡交出后，main `9340bd7dc` 发布表里 claude-4 待接 MOD-101，共 **1**。下一张 MOD-101，请 Codex 补单。
