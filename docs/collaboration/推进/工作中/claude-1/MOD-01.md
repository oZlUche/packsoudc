# MOD-01 · claude-1 工作记录

[任务卡](../../发布/功能开关与背包决策.md#m01) · [共同交付要求](../../发布/功能开关与背包决策.md) · [设计答复](../../acceptance.md#feature-control) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-01 战败保护分开运行 · r1（一线，T17 交件后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `e0b8435b`
- 认领时间：2026-12-17T10:55:46Z
- 基线 SHA：`ea5163fb6cec92c269c178845fed6195169fd0a2`（P06-4 r2）
- 远端分支：`collab/mod-01-protection-r1`，草稿 PR 目标 `collab/p06-4-open-parcel-r2`，候选勿合并
- 目标：免费点托付、信使远程托付、托付扩容科技、牺牲匣、旧包归架、遗失包裹及试发拆成可单独关闭的玩法；两个托付入口只依赖同一保管服务；战败结算按既有顺序、同一件只一个去向；关闭期间旧未开包冻结
- 允许写入范围：本文件与同级 `MOD-01-evidence/`（含 `.gdignore`）；新增保护配置、测试、工具（`core/run/p06/`、`tests/{run,ui}/test_mod01_*.gd`、`tools/mod01/` 及 UID）；按需修改 `core/settings/game_settings.gd`、`core/run/game_flow.gd`、`core/run/run_state.gd`、`core/run/run_result.gd`、`core/run/p06/*`、`core/run/p06_parcel_*.gd`、`core/run/modules/safe_module.gd`、开发设置（`ui/game/settings_screen.gd`）与本卡入口（信使、地图、保管箱界面）。首报列实际改动的共享文件。不动 P05 整合或修复分支，保留已合修复
- 交件点：A1 拆分与配置快照（逐项关闭）；A2 实际战败同一批物品的去向与包裹模块独立；A3（卡内第 3 条）关闭期冻结、恢复、16 组穷举与逐项对照
