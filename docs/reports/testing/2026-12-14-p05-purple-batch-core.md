# P05-3 紫档合批 · 核心验收

主 Codex 对 [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的 [62df4619e](https://github.com/oZlUche/packsoudc/commit/62df4619e2e39c8086d1adf6bc7c55e953f44ba1) 独立定向通过。对照 4db94d94d 检查名单、导入校验及用例变化，至 3e360aa0c 仅新增文档及证据。[开发简报](https://github.com/oZlUche/packsoudc/blob/3e360aa0c/docs/collaboration/推进/2026-12-14-claude-P05-3-purple-batch.md) 的全量对应 2aa382521，不用作最终候选验收。

## 复跑与结果

导入前比对临时副本的 12,712 个 Git 文件，无额外 gd 脚本。隔离 HOME、TMPDIR，Godot 4.7.1.stable.official.a13da4feb。依次启动导入、定向与图形命令，三者退出码均为 0。

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple /test_p05_catalog /test_p05_blue_gem
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/run_tests.gd -- /test_p05_purple_ui
```

[无头](evidence/2026-12-14-purple-batch-core/headless.txt) 5 套件 493 项通过，其中紫档 94 + 176 + 50、全库 54、蓝档宝石 119。[图形](evidence/2026-12-14-purple-batch-core/graphics.txt) 中英界面 50 项复跑通过，不重复累计。均无跳过。重复结算 p2 属负例。无头退出仍报对象和资源未释放，沿用[前轮](2026-12-14-p05-purple-extraction.md)清理日志分类，未查明根因。图形驱动不支持垂直同步设置。未发现新增脚本错误或玩法失败。

- B5 实测。种子 125 受控搜索魔导杖，放入背包，实际走到撤离点带出，存读保留资格，再全真料制作并比对账差。重载后手动设置科技、铺级、资金与尘。种子 271 复跑溃烂之刃。秘银附魔长剑实测差异，不另跑自然掉落。
- 三张逐定义验证门槛、旧报价、关档回退和制作。魔导杖要求两颗合格宝石，同件复用、低品质、锁料均拒绝。长剑一颗合格宝石为必需，金属格能补尘，点名秘银锭不能顶格。程序驱动默认字号中英卷轴。
- 名单与运行时放行双向差集为空，白绿 8、蓝 4、紫 3、金 0。错档、漏配、重复等负例通过。此项覆盖标准制作配方，不能外推到所有道具行为。
- 引用 [#1356 对照](2026-12-14-qa-purple-cross.md) 仅限 4db94d94d。新版覆盖等价性、B10 实卖实炼与反向兑换交检验线。未跑阶段全量、三档字号、自然遇敌及掉率。真人与实机单列待统一验证。

本次只通过代表玩法，整档待检验线证据。可同步准备金档规则差异，保持开关关闭。
