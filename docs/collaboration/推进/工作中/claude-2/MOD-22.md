# MOD-22 · 鉴宝预查与鉴定分别停用（claude-2 认领）

- 卡：[MOD-22](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m22)，r1
- 线：claude-2
- 会话标记：`3b395a1289cb`
- 认领时间：2026-12-17T18:38Z
- 基线：`0b4a9954082c2cda47ac976dbebc25eded803a26`（L2-12）
- 分支：`collab/mod-22-appraiser-r1`，草稿 PR 回 `collab/p07-l2-12-appraiser-check-r1`，候选，勿合并
- 目标：鉴宝预查与鉴定两个独立键；只读真实演练服务 P07AppraiserCheckPractice，不引入 T30、T32 窗口。
- 写入范围：本记录、同级 `MOD-22-evidence/`、新增 `core/run/mod_22/`、`tests/**/test_mod_22_*`、`tools/mod_22_*` 与对应 UID。原服务、正式数据与存档只读。
- 交件点：A1 预查与换装（check_look、check、plan，T32 四态对照）→ A2 鉴定待选（appraise_look、appraise、appraise_take、round_trip）。
- 余量：本卡后二线还有 MOD-26。
