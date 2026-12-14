# P04-4 战后提示与返修复验

2026-12-14 · [开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [被测代码 68e7bd52d39f19a5539436bccd25ba07bfd764ec](https://github.com/oZlUche/packsoudc/commit/68e7bd52d39f19a5539436bccd25ba07bfd764ec) · [Claude 交接](https://github.com/oZlUche/packsoudc/blob/68e7bd52d/docs/collaboration/development.md)

对照 [#1304 的反馈](2026-12-14-p04-import-recheck.md)，检查 c69f634e5 以来的变化。开发中，未正式提测。云端 Linux 使用 Godot 4.7.1.stable.official.a13da4feb，按 SHA 解包，隔离 TMPDIR 和 XDG 数据、配置与缓存。

## A2、A12 导入

独立运行 `"$GODOT" --headless --path . --import` 刷新项目，再逐例运行 `"$GODOT" --headless --path . --script res://tools/import_content.gd`。每例从原版 data/authoring/balance/affix_rules.json 开始，以下为 jq 变更与命令摘要。点号代表原版。errors 为脚本错误数，writes 按导入开始后 data 文件修改时间统计，changed 比较原版内容并排除输入规则文件。

```text
1 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
2 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
3 del(.candidates.pct.percent) rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.pct.percent：比例条要写正整数百分点（现在缺）
4 del(.candidates.flat.values) rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.flat.values：要写「主属性 → 非负整数」的表（现在缺）
5 del(.candidates.edge.values) rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.edge.values：要写「主属性 → 非负整数」的表（现在缺）
6 del(.candidates.room.values) rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.room.values：要写「主属性 → 非负整数」的表（现在缺）
7 .candidates.flatt=.candidates.flat|del(.candidates.flat) rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.flatt：不是认得的候选（只有 flat, pct, edge, room）
8 .candidates.edge.excludes=42 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：candidates.edge.excludes：要是候选 id 的列表（现在 42.0）
9 .version=1.5 rc=1 errors=0 writes=0 changed=0 ✗ balance/affix_rules.json　affix_rules：version：要整数 1（现在 1.5）
10 .candidates={} rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
11 .candidates.flat.values={"damage":1} rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
12 . rc=0 errors=0 writes=1234 changed=0 导入成功：1234 份资产，38 条警告
```

前轮三类漏检均已修复。七次负例均指出字段并拒绝，无资产写入。五次正例均成功且资产内容一致。38 条为内容警告。未重跑 Claude 整份导入脚本。审查发现 tools/p04_affix_import_cases.sh:68 对两个合法变体传 -1，跳过差异校验，不能承诺产物有差异一定失败。建议排除输入文件后核对其余产物，并检查第 19 行项目导入的退出码和日志。

**测试环境异常。** 首次使用未刷新、早于 CallItem 的缓存直接调用导入器，脚本缺类型，首轮有 614 条 SCRIPT ERROR、561 处数据文件差异，仍报导入成功且退出 0。此批结果作废，换新副本刷新后重验如上。只在临时副本发生。未判定为正常配置下的游戏故障。

## A7～A9 证据边界

- A7 同一自主事件双调用、两笔各 6 耐力在余额 10 与 12 的对照、充能机会和支付分别检查。装载样本中供给列表为一颗，未装载时自主与调用各耗 6。test_p04_call.gd:531～550 只核对 fed_uids，尚不能证明真正执行战后耐久结算一次。
- A7 记录问题来自源码审查。rule_engine.gd 的 unpaid 在合计超额时返回最后一笔，调用拒绝记录再取该笔 trace_info。两笔各 6、余额 10 时，拒绝和零扣符合预期，但记录的 need 取单笔 6 而非合计 12。现有用例未断言该字段。请核对调用与自主拒绝日志中的总需求和可用余额。
- A8 核对正常加速播放与跳过的战记、战报和事实。旧格式用删掉新增字段的记录模拟，不能外推到全部历史文件。
- A9 定向样本分别有错失 3 次、格挡 9 点、反击 12 点。反击小盾仅增加属性时不把后续伤害归到该盾。抽查开发分支大字号英文战斗底栏和中英文回放簿截图，格挡 28 点提示可读，战记首行显示 0.6 秒的 4 点格挡，是首条证据，非整场合计。frame_facts_box 通过 pressed.emit() 触发，未实际点击。长英文名、双行提示与继续按钮同时显示时的遮挡仍需实机验证。

## A1、A3 搜索样本

60 个种子成功开局。普通点 1919 搜两包各 8 次，资源点 707 搜均为 0。另测种子 3 同节点换类，12 轮均有同类产出，记录首轮 3 搜、后续各 4 搜，共 47 搜 94 件，两包均为 0。该用例提高了搜索上限并禁用遭遇。

仍有一笔未计入。node_events.gd:497、1186～1193 在第一次 choose 内先发 search_opened，再自动搜索。test_p04_flow.gd 在 choose 返回后才连接 searched，故首搜没进 round_new。请在选择前通过 search_opened 监听，或用计数和新增物品差量覆盖整个选择过程。按当前设置每轮自动一次再手动三次，核对 48 次且无重复，勿把随机掉落件数写死。

## 定向回归与待验

- `bash tools/test.sh --related test_p04 replay test_battle_trace test_author_090` 退出 0，38 种内容一致，通过 11 套件 1260 项，含 6 个 P04 套件 902 项（301、182、127、63、152、77）。跳过、未覆盖、脚本错误、非预期 ERROR 均为 0。单独运行 `bash tools/warnings.sh` 加载 1330 个脚本，静态警告 0，退出 0。
- 首轮我误用了 test_battle_sim 过滤词，未命中导致退出 1。更正为 test_battle_trace 后复跑，未重复计数。异常词条剥离为预期负例，退出时的资源未释放日志未定位根因。
- Claude 自报的 166 套件 24541 项未独立全跑。A4～A6 未专门复走，A7 实际耐久结算、A8 真实旧档、A9 真人鼠标点击、A10～A12 完整路线、平衡与全量回归仍待验。未组织真人测试。继续 P04-4，待正式提测再按当期 SHA 完整验收。
