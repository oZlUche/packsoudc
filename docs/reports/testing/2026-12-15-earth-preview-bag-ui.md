# 大地牌池预览与三只包界面增量 · 主线核验

2026-12-15 · Godot 4.7.1.stable.official.a13da4feb，Linux。两个候选分别导出代码 SHA，在独立 HOME、XDG 和临时目录复用导入缓存，`godot --headless --path . --import` 均退出 0。核对交接提交相对被测代码只增加或修改文档及证据。开发交接可继续，未作阶段放行。

## P07-1H · 限练习窗口通过

[#1447](https://github.com/oZlUche/packsoudc/pull/1447) · `fed319a98` → [9a5cf650c84293d6743c3964a06445f5fd71e235](https://github.com/oZlUche/packsoudc/commit/9a5cf650c84293d6743c3964a06445f5fd71e235) · [简报](https://github.com/oZlUche/packsoudc/blob/b3ca61eb5/docs/collaboration/推进/工作中/claude-2/P07-1H.md)。五个新文件及 UID，未修改真实牌表、选牌模块、万神院和存档。预览按真实 eligible 取集合，复制选牌状态后只在副本排除一张。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_earth_pool_preview
godot --headless --path . --script res://tools/p07/earth_pool_preview.gd -- --table="$out/table.md"
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p07/earth_pool_preview.gd -- --replay --shot="$out/shots" --lang="$lang"
```

独立复跑规则 113、界面 352，共 465 项通过，跳过 0。表格与[开发提交的逐牌表](https://github.com/oZlUche/packsoudc/blob/b3ca61eb5/docs/collaboration/推进/工作中/claude-2/P07-1H-evidence/table.md)逐字一致。三组共 48 种合法排除均只少选定 ID，无新增，质变位不变，仍摆 3 张。表中数量是样例观测值。

| 练习样例 | 普通候选变化 | 可排除操作 | 质变位候选 |
|---|---|---|---|
| 刚开局 | 25 → 24 | 15 | 10 |
| 前置已拿 | 26 → 25 | 17 | 10 |
| 质变拿完 | 26 → 25 | 16 | 9 张通用牌 |

- 同种子对照运行草稿选择、替换、撤销、切样例和关闭。核对下一次质变、普通选牌和重选后结果相同，选牌模块序列化状态、局内随机、次数和正式禁用范围未改变。未测真实磁盘全档往返。
- 中英小中大各用独立 out 目录，六组每组 14 步，0 差异，无脚本异常。每组 13 张图，末步关闭只核对草稿销毁。抽读中文中号「驻扎」、英文大号「提炼」。开局拒绝排除「压缩」，前置满足后可排除「提炼」，切到质变耗尽样例清除失效草稿。旧编号、通用牌拒绝符合预期。以上命令均退出 0。
- 互斥、保底与强制牌使用内存覆盖样本。静音回放不能证明有声按键不动全局音效随机。选中态可读性与有声、已有待选牌样本交 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。Claude 自报快速档退出 1，含旧窗口独占错误及 bake.gd 警告，未由本轮全量复核。

## P06-2A · 领取入口与预告可交接，投放另验

[#1442](https://github.com/oZlUche/packsoudc/pull/1442) · [上次预验](2026-12-15-parcels-and-shield-hints.md) `b6ab4af23` → [876508d0fc36cf7584c8ce587079fbb1d0df75cb](https://github.com/oZlUche/packsoudc/commit/876508d0fc36cf7584c8ce587079fbb1d0df75cb) · [简报](https://github.com/oZlUche/packsoudc/blob/7e2ac7df1/docs/collaboration/推进/2026-12-15-claude-1-P06-2A-bag-access.md)。领取按钮移入筛选工具组，另改局部命名和测试引用，搜索、保存和结算逻辑未动。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_bag_access_ui
PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p06/bag_access_shot.gd -- "$out/shots" "$lang"
```

- 界面套件 55 项通过，跳过 0，退出 0。核对试验关闭、取消、领后隐藏、远征占用拒绝、空匣和双匣。中英大号各 7 图、退出 0，无脚本异常。抽读中文仓库领取键、英文双匣生效标记。英文携款快捷选项被遮挡交 [QA-Departure-Funds](../../collaboration/qa/未解决区/QA-Departure-Funds.md)，未确认点击影响和引入版本。退出有 ObjectDB、资源、RID 等清理日志。
- Claude 自报父版全量退出 1，改后仓库与领取三套 194 项退出 0。此处只计本轮界面增量。继续沿用 [Access](../../collaboration/qa/未解决区/QA-Bag-Access.md) 和 [Save](../../collaboration/qa/未解决区/QA-Bag-Save.md) 限制，不重复认定自然路线、保底和异常档已通过。

本轮未挂载共享截图目录，原始截图与日志仅留临时测试目录，复跑使用上方命令与可写 out 路径。真人、实机统一后验。阶段全量归检验线。两线继续 [P06 第二轮](../../collaboration/推进/发布/README.md)。
