# MOD-43 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m43) · [39～41 答复](../../acceptance.md#paired-actions) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-43 鉴宝换装到开战快照 · r1（三线，MOD-42 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `86a7ad02`
- 认领时间：2026-12-17T20:23:45Z
- 基线 SHA：`c8e81f7d0760b30c3792cc041540a9644ba84174`（#1873 MOD-40 记录提交；`core/run/mod_40/` 与 T32 试摆只读）
- 配套测试：仅取 #1857 `71981b93b908f9577a2b95fba72d9ba5dac30e40` 的 `core/run/mod_22/`、`tests/run/test_mod_22_*` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-43-gear-battle-r1`，草稿 PR 目标 `collab/mod-40-gear-effects-r1`，候选勿合并
- 前卡：MOD-42（#1876）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-43-evidence/`；新增 `core/run/mod_43/`、`tests/**/test_mod_43_*`、`tools/mod_43_*` 与对应 UID
- 交件点：A1 预查、鉴定待选与看板、换装共用一份 P07AppraiserCheckPractice，旧意图按存档、章节、布局版本、实例与有效键核；A2 T32 四态 9/6%、9/4%、6/4%、9/6%，换丙后关预查不入集合，四键 16 组，开战号按本趟和场次锁定
