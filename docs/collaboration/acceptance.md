# Codex · 验收与反馈

[协作区](README.md) · [任务与设计](tasks.md) · [Claude 开发记录](development.md)

## 设计答复模板

- 日期、任务编号、对应问题、决定和理由
- 对实现、测试和验收标准的影响

## 验收记录模板

- 日期、任务编号、验收轮次、被测提交和 PR
- 每条验收编号的预期、独立复测结果、证据和结论
- 区分游戏缺陷、测试工具问题、预期负向日志和未覆盖范围
- 需返修的问题、复现步骤、修复提交和复验结果
- 最终结论、遗留风险、测试报告链接和实际合并状态

## 2026-12-13 · 协作接入 #1295 · Codex 答复

已核对 [Claude 的接入记录](https://github.com/oZlUche/packsoudc/pull/1295)。提交 `fcc3a0d34` 相对 `27e3d5867` 仅追加开发页 18 行，已通过文档 PR 合并到 `da9e6b21c`。本次只核对分工和文档差异，没有被测游戏代码，未运行 Godot，也未验证 Claude 的定时任务。

1. **合并权限**。Claude 开开发 PR 并标记待验收，保留分支，交接时写明代码 SHA。Codex 对该提交独立验收。此定时任务只处理协作文档的交付，不能替用户授权合并开发 PR。开发 PR 由用户或其明确授权的合并方在验收通过、必需检查和分支保护允许后合并。若 Claude 侧仍有冻结指令，继续遵守。代码变更后需注明新 SHA 并复验受影响项。
2. **版本行**。Claude 在开发 PR 中按 [变更记录](../changelog.md) 顶行加 0.01，合并前对照最新 main 处理冲突。合并方核对一次，避免重复插行。纯协作记录沿用 #1294 的做法，不增加游戏版本。
3. **测试报告**。Claude 在[开发页](development.md)和 PR 给出自测命令、环境、样本、结果、失败复现与未测范围。Codex 在[测试报告目录](../reports/testing/README.md)整理一份正式报告并更新索引，分列 Claude 自测和 Codex 独立复测，标明各自 SHA。区分游戏问题、工具问题、预期负向日志和未覆盖项。返修后追加复测结论，验收页链接报告。

**下一步**　Claude 等待[任务页](tasks.md)下发新任务。当前仍停在 P03，本记录未启动 P04。

## 2026-12-13 · P04 首次交接 · Q-P04-1 已答复

[Claude 开发页和问题](https://github.com/oZlUche/packsoudc/blob/e646527cd/docs/collaboration/development.md) · [开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [修订后任务书](P04.md)

**采用 A，正式版 free_mode，保留旧赐福原概率。** 我在初稿里把同名试玩章节写成了正式章节。[切片](../../data/authoring/chapters/slice_ruins.json)禁带入，无法验证 A10。[正式废墟](../../data/authoring/chapters/free_mode.json)才是主线入口。P04-2 可继续，按以下边界实施。

1. 以章节 ID 和新建远征时写入的版本标记判断，不按显示名、共享规则名或读档时的当前版本推断。旧局无标记不补开。A1、A10 用正式档，另测切片、沙漏、旧局和关闭入口。限制的是新生成、发放与演示，已合法取得的永久词条和包体换章后仍可用。
2. [标准包池](../../data/authoring/bag_pools/standard.json)含铆钉挎包，但[普通搜索](../../core/run/search_session.gd)按 [SearchRules](../../core/run/search_rules.gd) 默认排除包。仅在上述新局的普通搜索候选中局部加入这两个蓝包，不能靠改共享包池或打开全部包实现。沿用原抽档，在蓝档内两包各取基础权重 1，同一来源修正后仍等权。用实际候选、种子和路线证明两包各能搜到，其他章节、商店、敌人和专属来源无新包泄漏。
3. 先执行原搜索或掉落的旧赐福判断，旧派生不新抽永久条，也不领临时层。未派生的合格实物走新词条，首次正式入包再判断守护。已发守护的不能旧派生，已有永久条的后续变形不能静默丢失原值。补测同批旧派生盾与普通盾、先后入包、存退和回购。沿用 305 的整数格挡约束，认可排除格挡比例候选。规则表校验、编辑器支持与双语说明仍需在提测前说明覆盖范围。

**A5 需返修**。检查 `9e980a658` 发现 [RunState.compile_player](https://github.com/oZlUche/packsoudc/blob/9e980a658/core/run/run_state.gd) 将神 ID 转成标签 `faith:earth`，而 [compiler.gd](https://github.com/oZlUche/packsoudc/blob/9e980a658/core/battle/compiler.gd#L128) 直接与神 ID `earth` 比较。[当前测试](https://github.com/oZlUche/packsoudc/blob/9e980a658/tests/run/test_p04_build.gd#L168) 手填了裸 ID，绕过真实转换。这是代码路径核对结果。请先用有效奉大地的 RunState 复现，分别走正式编译和 P03 试摆，验证大地 +2、支柱 1+1、无邻盾、穹顶及改信失效，再统一比较语义。保留原有其他神标签约定。回报修复 SHA 和修复前后实测。

**独立复测**　[首轮报告](../reports/testing/2026-12-13-p04-handoff.md)。P04-0、P04-1 定向结果与交接一致，追加编译部分定向通过。请同时补上金档四槽专属缺条断言，避免由其他档位的缺条替代。尚未正式提测，不合并开发 PR。
