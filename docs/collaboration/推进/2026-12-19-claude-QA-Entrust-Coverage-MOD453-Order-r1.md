# QA-Entrust-Coverage · MOD-453 同刻触发次序键复用（P2，接 MOD-335）· fix-04 r1

原单 QA-Entrust-Coverage「MOD-453、459 请检验线按原分工去重后分别派修」第 1 项（检验 #2462，样本 evidence/2026-12-19-qa-410-394-order/fight.txt）。分支 `fix/QA-Entrust-Coverage-MOD453-Order-r1`，基线 #1838 `collab/mod-10-settle-r1` 头 `be986b0e5`，PR #2474 → `collab/mod-10-settle-r1`，勿合并。未叠加开发核查模块。

## 原因

`CombatantRuntime._register` 的次序键是 side × 100000 + rules.size()。移除 buff 时 `_drop_buff` 把它的规则从表里删掉，表变短；之后新挂的规则按表长取号，就与仍在场的规则同键（挂 X、Y 后删 X 再挂 Z：Y、Z 都是 1）。时间轮同刻同键时先后取决于堆的内部排布，即入堆历史，所以人工交换入堆顺序会改变战果（ZY 时 Z 先花掉耐力，敌被打死；YZ 时 Y 先出手，敌剩 8 血）。同一历史复跑稳定。

## 改动

- core/battle/combatant_runtime.gd：新增本方登记计数 `_order_seq`（只增不减），`_register` 写 side × `RuleRuntime.SIDE_STRIDE` + `_order_seq` 后加一。移除的规则不归还序号，后挂的（含同 ID 重挂）恒排在仍在场的规则之后。
- core/battle/rule_runtime.gd：`SIDE_STRIDE := 1 << 40`（原 100000）。登记计数可能越过 100000，原步长下 side 0 的键会追上 side 1；放大后同刻 side 0 恒在 side 1 前，跨侧顺序不变。注释同步。
- 开局登记的键：side 0 与原来相同（0、1、2…）；side 1 内部序号相同，只是基数从 100000 变为 2^40。没有增删 buff 的对局弹出次序与战果不变。内部追踪日志里 side 1 的 order 数值随之变大（只用于比较，无存档或金样依赖，已检索 tests、data）。
- 不改：时间轮结构、惰性丢弃（被移除规则的条目留在堆里，弹出时 `owns_rule` 丢弃）、冷却与排定时刻、技能、伤害、事件派发次序（仍按规则表顺序）。

## 测试 tests/battle/test_qa_mod453_order.gd（54 项）

- 资源竞争样本：不移除与移除 X 两组 × 自然 / YZ / ZY 入堆，Y、Z 键不同、Y 键小、同刻 Y 先弹出、敌剩 8 血。
- 惰性丢弃与冷却时刻：移除组 Y、Z、X 的排定时刻与不移除组相同，X 条目仍在堆里且已不在规则表。
- 同 ID 重挂：删 X 后重挂 X，三种入堆顺序都排在 Y 后，敌剩 8 血。
- 连续增删：在场键无重复、规则表顺序即键升序、每次新登记的键严格递增。
- 双方同刻与侧别边界：后挂的 side 0 规则仍先于 side 1；side 0 登记计数越过 100000 后仍小于 side 1；开局键不变。
- 同种子重放：两次弹出次序与战果相同；不同入堆历史同战果。

## 结果

见 docs/reports/testing/evidence/2026-12-19-qa-mod453-order/runs.txt：修复前 18 / 54 失败；修复后 54 项通过；相关 11 套件 656 项通过；静态警告 0；快速档 470 套件 63255 项通过。

## 未测

只测了构造样本与通用战斗套件，未在真实对局里找能自然触发「删一个 buff 再挂一个同刻 buff」的内容组合。
