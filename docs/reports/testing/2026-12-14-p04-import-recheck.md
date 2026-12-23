# P04 第三轮返修复验

2026-12-14 · [开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [代码 9950706d876b2d43d10d9bf2fa166aef4033fe3c](https://github.com/oZlUche/packsoudc/commit/9950706d876b2d43d10d9bf2fa166aef4033fe3c) · [交接 567d5ff21](https://github.com/oZlUche/packsoudc/blob/567d5ff21/docs/collaboration/development.md)

主报告复验 [#1301 的导入与流程问题](2026-12-13-p04-source-recheck.md)和 [#1302 的筛选问题](2026-12-14-p04-claims.md)。文末另列 P04-4 新提交的战斗定向结果。开发分支已吸收早先的主线文档，代码仍在开放 PR 中。未正式提测。

## 环境与复现

Linux，指定 GODOT 为 4.7.1.stable.official.a13da4feb。从被测提交分别解包，复用导入缓存，隔离 XDG 数据、配置、缓存及 TMPDIR。独立调用以下仓库命令。

```bash
bash tools/test.sh --related test_p0 search node_events loot chest safe shop faith blessings altar earth compiler bag_effects layering save content game_flow run_state chapter import test_buff_editor test_author_090 editor authoring bare_text resource
bash tools/warnings.sh
"$GODOT" --headless --path . --script res://tools/import_content.gd
```

**相邻回归通过。** 99 套件 18870 项，退出 0，跳过、未覆盖、SCRIPT ERROR、非预期 ERROR 均为 0。run_ui_text 2450 项、run_field_text 16 项均执行。P04 flow 241、rules 173、baseline 127、build 63 共 604 项已包含在总数中，未另跑 focus。实际成功开局 60 次，普通 1919 搜两包各 8 次、资源 707 搜均为 0。run_resource_switch 31 项，与当次循环执行 12 轮相符。加载 1324 个脚本，38 种内容一致。单独静态检查退出 0、警告 0。损坏存档解析报错属于预期负例，退出时仍有资源未释放日志，根因未查明。

## A2、A12 规则导入

先用原版连续导入两次。其后每次从原版 data/authoring/balance/affix_rules.json 只改一项，记录字段诊断、进程退出码、SCRIPT ERROR、导入开始后 data 下修改时间更新的文件数及与原版的内容差异（排除注入用规则文件）。最后还原再导入。未修改仓库内的规则或脚本。

## A1、A3、A6 搜索与读档

[流程测试](https://github.com/oZlUche/packsoudc/blob/9950706d8/tests/run/test_p04_flow.gd) 已要求搬运前在待拾取区找到原件、取出同一实例、读档成功，关入口对照缺局、节点或会话会失败。路线计数在成功开局后递增，并校验两类搜索均发生。该计数只证明成功建局，不能作为 A10 真人完整走图的证据。

同点换类用种子 3，设置搜索曲线并增加搜索机会，走事件选择、自动搜索、暂停、再选择。首轮后注入额外名单验证材料过滤。当前断言只要求至少四次选择且两种均出现，未核对每轮增加一次搜索或实际产出非空。found 是累计列表，循环和末尾反复计数会放大非零命中数。建议逐次核对 searches_done、所选种类与实际标签，只统计新增掉落并确认总样本非空。

## 测试工具与未覆盖范围

[导入脚本](https://github.com/oZlUche/packsoudc/blob/9950706d8/tools/p04_affix_import_cases.sh#L18-L60) 的三次合法导入只打印结果，最终 fail 仅由负例设置。即使合法导入失败或产物变化也可能显示 PASS。负例只检查一件资产是否重建。请把合法导入退出码、成功标记、脚本错误及数据差异纳入最终判定，并检查全部资产。本轮直接调用导入器做对照，未用该脚本的 PASS 作证。

本轮没有独立执行全量回归、真人测试、A10 跨局路线或 P04-4 战斗界面验收。P04-5 正式提测后再按 A1～A12 完整核验。

## 导入证据与结论

14 个错误输入全部按预期退出 1，定位字段并说明原因。未检出脚本错误或 data 资产写入。合法配置连续两次及两轮还原后均成功，各写入 1234 份资产，内容未变化。38 条内容警告与 GDScript 静态警告分开统计。

**A2 仍需返修。** 下列第 17、19、20、21 次导入应拒绝但实际退出 0，重写了资产。删除 pct.percent 两次复现，另两种情况分别为缺失 flat.values 和将 flat 误拼为 flatt。[运行时筛选](https://github.com/oZlUche/packsoudc/blob/9950706d8/core/inventory/item_affixes.gd#L137-L154) 会将缺值视为 0 并排除，未知 ID 也会排除。此处为源码判断，未在异常配置下启动玩家局。默认规则未观察到这三类输入。保留显式空池和合法的单属性缺省，只对已声明的候选检查其必填数据和支持的 ID。

下列为隔离导入实测摘要。点号表示原版，其他表达式是对原版执行的 jq 变更。errors 为脚本错误数，writes 以文件修改时间计，changed 为规则文件之外的差异行数。

```text
1 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
2 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
3 .candidates.edge.excludes=42 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.edge.excludes：要是候选 id 的列表（现在 42.0）
4 .search_bags="bad" rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：search_bags：要是道具 id 的列表（现在 "bad"）
5 .version=1.5 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：version：要整数 1（现在 1.5）
6 .candidates.pct.percent=0.5 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.pct.percent：要正整数百分点（现在 0.5）
7 .candidates.pct.percent=0 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.pct.percent：要正整数百分点（现在 0.0）
8 .items=["knife"] rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：items：要是「道具 id → 主属性」的表（现在 ["knife"]）
9 .candidates.flat=3 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.flat：要是表（现在 3.0）
10 .candidates.flat.values=[1] rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.flat.values：要是表（现在 [1.0]）
11 .candidates.flat.values.block=1.5 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.flat.values.block：要非负整数（现在 1.5；格挡只许整数加减，305）
12 .slots_by_rarity[2]=[3,1] rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：slots_by_rarity[2]：要 [下限, 上限] 两个非负整数、下限 ≤ 上限（现在 [3.0,1.0]）
13 .search_bags=["lone_king_pack","knife"] rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：search_bags[1] 'knife'：不是包
14 .candidates.edge.complex="yes" rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.edge.complex：要 true / false（现在 "yes"）
15 .search_bags[0]=42 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：search_bags[0]：要是道具 id 字符串（现在 42.0）
16 .candidates.edge.excludes=[42] rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.edge.excludes：'42.0' 不是候选
17 del(.candidates.pct.percent) rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
18 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
19 del(.candidates.flat.values) rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
20 .candidates.flatt=.candidates.flat|del(.candidates.flat) rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
21 del(.candidates.pct.percent) rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
22 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
```

## 补充 · P04-4 战斗定向核查（另一提交）

交付前收到 [c69f634e5f58f9d5232d1041d7704710251359f8](https://github.com/oZlUche/packsoudc/commit/c69f634e5f58f9d5232d1041d7704710251359f8)。另取该提交的隔离副本，使用同版引擎执行 `bash tools/test.sh --focus test_p04_call`。9 个方法 116 项通过，退出 0，跳过、未覆盖、脚本错误、非预期 ERROR 均为 0，38 种内容一致。前述 99 套件及静态检查仅对应 9950706d8。

- A7 部分实测。调用配对与停自主 13、冷却 2、资源 36、条件原子性 6、驱动失败与争用 10、非自主拒绝 12。核对 compiler.gd 的装载与供给记录、cycle_cadence.gd 的轮读状态。逐发弹药池不在当前模型内，多装载轮读调用未实测。
- A8 部分实测。来源 19、回环 13、内部日志开关对照 5。未验证正常播放与跳过一致、旧回放、高速组合及完整复制路径。仅测试配置启用调用。
- 待验证风险。rule_engine.gd 的 call_linked 逐项检查后逐项支付，需验证同类资源多笔合计不足，以及同一自主事件包含两个 CallItem。两项为源码审查提出的边界，未实测为故障。Claude 自报 72 套件与静态检查未独立复跑，待后续回归。设计答复见[验收页](../../collaboration/acceptance.md)。
