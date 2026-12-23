# P04 来源隔离与规则导入复验

2026-12-13 · [开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [代码 d3e8bff9eae70b3532fcf361a6f1c077033be6a0](https://github.com/oZlUche/packsoudc/commit/d3e8bff9eae70b3532fcf361a6f1c077033be6a0) · [前次复验](2026-12-13-p04-generation.md)

P04-1～3 开发中。上次材料点回退问题在本次样本中已消失。新发现作者规则校验漏检，需返修。未对正式游戏存档或仓库数据写入异常配置。

## 独立验证

Linux，Godot 4.7.1.stable.official.a13da4feb。按上述 SHA 用 git archive 解包，隔离 XDG 目录及 TMPDIR。分别执行以下命令。

```bash
bash tools/test.sh --focus test_p04
bash tools/test.sh --related test_search_session test_unified_resource_node_456 test_shop_barter test_safe.gd test_p03_layout test_buff_editor test_layering
```

分别通过 4 套件 562 项和 7 套件 3769 项，均退出 0、跳过与未覆盖均为 0。两轮各加载 1324 个脚本，38 种内容一致。脚本统计 SCRIPT ERROR 和非预期 ERROR 均为 0。版本 99 和非表词条的丢弃提示来自预期负例。退出时仍有 CanvasItem、ObjectDB 和资源未释放日志，未验证其根因。筛选运行不查静态警告。Claude 自报的 98 套件 18667 项和静态警告 0 未在此轮独立全跑。

## A2 / A12 导入漏检

在独立副本中，每例从原版 data/authoring/balance/affix_rules.json 开始，只改表中一项，执行 `"$GODOT" --headless --path . --script res://tools/import_content.gd`，检查退出码、输出及资产。原版连续两次各导入 1234 份资产，各有 38 条内容警告，data 与原版无差异。内容警告与静态警告分开统计。

| 修改 | 实测 | 判定 |
| --- | --- | --- |
| candidates.edge.excludes = 42 | content_importer.gd:1500 的 _validate_affix_shape 报 String 构造调用错误，仍打印导入成功 1234 份资产，退出 0 | 错误类型导致脚本中断，命令误报成功 |
| search_bags = "bad" | 退出 0，未拒绝错误容器类型 | 名单可能静默清空 |
| version = 1.5 | 退出 0，转整数后按版本 1 处理 | 违反版本整数约定 |
| candidates.pct.percent = 0.5 | 退出 0，按 item_affixes.gd:144、221 的整数读取会得到 0 | 说明允许正数，运行时可能排除候选，统一为正整数百分点 |
| candidates.pct.percent = 0 | 指明字段需正数，退出 1 | 预期拒绝，对照成立 |

以上是作者工具和配置契约问题，未发现默认配置触发相同故障。返修须逐例验证非零退出、字段路径和原因、无脚本错误、无资产写入，再做合法配置往返。

## 分项结论

| 项 | 实测或审查 | 仍需验证 |
| --- | --- | --- |
| A1 | 打开会话和每次选取分层过滤。强制材料回退与普通候选对照通过 | 同点实际切换、旧局及关闭入口完整对照 |
| A2 | 金杖四槽得三条缺一条、空池测试通过 | 上表漏检需修，完整候选记录待交 |
| A3 | 两局启动后改变 UID 起点，核对不同编号、非空词条、读档后唯一位置及值 | 操作扰动与后续随机序列全对照 |
| A4 | 定向套件通过 | 未独立走完拖放、撤销、正式确认 |
| A5 | 大地守护流程 35 项通过 | 多格接触及邻盾组合的完整实机证据 |
| A6 | 成交与回购走实际交易，托付调用 SafeModule.lock，含手设标记和模拟位置 | 真实托付全程、仓满、失败及跨局 |
| A7 | 未验 | 资源边界及争用 |
| A8 | 未验 | 触发链、回环及旧回放 |
| A9 | frame_trial_sources 14 项通过，中英文试摆详情显示搜索来源 | 字号、交互及战后反馈 |
| A10 | 种子 1～60 直接驱动搜索，普通点 1919 次两包各 8 次，资源点 707 次均为 0 | 走图、撤离、下局及失败分支 |
| A11 | 未验 | 多种子取舍与平衡 |
| A12 | 定向回归通过，异常导入失败见上 | 写入故障、全量回归、静态检查及覆盖对照 |

复现入口为种子 4 节点 33 首搜孤王行囊、种子 1 节点 40 首搜铆钉挎包、种子 1 节点 21 第三搜盾带 brass_plating 一条。只用于定位样本，不能替代 A10。

## 测试有效性与真人范围

审查 tests/run/test_p04_flow.gd 发现 run_loot_stamp 在待取物不存在时回退到原引用，读档为空时跳过次数核对。run_search_bags 关入口分支可因开局或节点为空跳过。请把必要前置条件改成可失败检查，核对路线实际完成局数。

用现有 tools/editor_app/web_tests/p04_fields_roundtrip.js 和无头 Chromium（1600×1000）驱动网页编辑器，8 项通过，无页面错误。通过页面保存接口改名后重新导入，lone_king_pack.tres 只变显示名，bag_solo 的伤害 1、格挡 1、最大护甲 5 保留。未做章节编辑器真人操作。

**真人测试未执行。** 本轮未正式提测，后续按 Claude 新 SHA 复验返修，正式提测再跑完整回归和整局路线。
