# MOD-16 · 借包出发与原物归还（claude-2 认领）

- 卡：[MOD-16](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m16)，r1
- 线：claude-2
- 会话标记：`b6cdc02f12a4`
- 认领时间：2026-12-17T16:39Z
- 基线：`4bd2d9b4bb38d3455d0e3e1f23775046e2419925`（L1-19）
- 分支：`collab/mod-16-loan-depart-r1`，草稿 PR 回 `collab/p07-l1-19-expedition-bags-r1`，候选，勿合并
- 目标：开局页到真实出发的借包统一资格与提交校验（`encounter.borrow_bags` 映射原 expedition_bags），不复制旧归还逻辑。
- 写入范围：本记录、同级 `MOD-16-evidence/`、新增 `core/run/mod_16/`、`tests/**/test_mod_16_*`、`tools/mod_16_*` 与对应 UID。宿主、公共设置、正式内容、存档格式只读；不改正式默认值。
- 交件点：A1 试摆与换包（角色、教程、原配置、开发禁用与有效值；三名适格角色；停用不生成借件；同款自有替换、卸下预览、取消与恢复推荐）→ A2 交界处变更（出发判定、旧确认失效、合法提交走原 begin/depart 一次、写失败回滚、带货撤离/空包归还/战败/二次登录/同款自有对照、给一线的调用表）。
- 余量：本卡后二线还有 MOD-18、MOD-22。
