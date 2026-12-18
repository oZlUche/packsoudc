# MOD-64 · 预查后的搜索风险与换装共用记录（claude-2 认领）

- 卡：[MOD-64](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m64)，r1
- 线：claude-2
- 会话标记：`af90cdc88892`
- 认领时间：2026-12-18T00:48Z
- 基线：`f0da965140756467f8bc52afd43a4a49ec59c4b4`（MOD-43 #1879）
- 分支：`collab/mod-64-search-gear-r1`，草稿 PR 回 `collab/mod-43-gear-battle-r1`，候选，勿合并
- 临时配测（不提交）：#1857 `71981b93b` MOD-22；#1864 `1205af2cc` MOD-35。
- 写入范围：本记录、同级 `MOD-64-evidence/`、新增 `core/run/mod_64/`、`tests/**/test_mod_64_*`、`tools/mod_64_*` 与对应 UID。
- 接线人：一线（正式宿主、共享存档、双语）。
- 交件点：A1 同一份预查记录供风险预览 / 结清与换装 → A2 T32 甲乙丙数值、掷点绑定与刷新。
- 余量：本卡后 MOD-73（待接 1）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_64/mod64_search_gear.gd`（Mod64SearchGear）；测试 `tests/run/test_mod_64_search_gear.gd`；工具 `tools/mod_64_search_gear.gd --table`；证据 [MOD-64-evidence/](MOD-64-evidence/)（table.md、calls.md）。
- A1：状态就是 Mod43Desk 的 st（唯一一个 P07AppraiserCheckPractice）加 risk。查槽、鉴定、换装、开战原样交 Mod43Desk；遇敌率与结算只读同一份 record（Mod35Risk.preview / settle），本层不调 check。看板分列本章查过、当前在身、在身且未加工三组实例。关预查：新查被 MOD-22 拒，已查事实照算修正；关修正（含坏值）只回基础率；盾与直伤各管各的。缺 35：基础率照走；缺 22：拒查，不伪造记录。
- A2（T32 甲乙丙，牌组 08P1·08P3·08P4，第一章查锁甲后进第二章）：10% → 查甲乙 8% → 重看乙 8%（不花次）→ 加工甲 8% → 换丙 8% → 查丙 7%；盾与直伤 加工前 9/6%、加工甲 9/4%、换丙 6/4%、查丙 9/6%。牌组分路：无 08P4 一直 10%；只 08P4 盾与直伤为 0。08P4 取得条件见证据。7% 掷 6 遇敌、7 不遇；预览不写不取随机；同号再确认、两次读回加改键都回原结果；确认前改配置、布局、章节、换装都刷新报价，不写。
- 测试：配套（#1857 71981b93b + #1864 1205af2cc，不提交）`test_mod_64 test_mod_43 test_mod_22 test_mod_35 test_mod_40 test_layering` 313 项通过，退出 0；工具退出 0。独立版（配测移走、重导入）`test_mod_64 test_mod_43 test_mod_40 test_layering` 83 项通过、跳过 5（缺 22 与缺 35 两条都核了），退出 0；工具退出 1（缺件说明）。全量见 PR。
- 未测：正式搜索宿主与存档未接；第二次起的搜索只核了 k = 1 的 22%。

### 给 Codex 的问题

1. 搜索号按“本章已结算次数”算（换章从 0 起），绑定 存档:趟种子:章:搜索号。是否要改成整趟连续编号？
2. 报价戳包含在身实例与动作数，所以确认前换装也刷新报价（虽然率不变）。是否只在率变时才刷新？
3. 宿主不给掷点时按 sid 的哈希取掷点（不动全局随机流）。正式接线应由宿主给还是沿用本层？
4. “在身未加工”按 proc = 0 判；加工过再换回来的件不算未加工。是否认可？

余量：本卡后 MOD-73（待接 1）。
