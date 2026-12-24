# 军功牌包外移动与留籽提示栏复测

2026-12-17 · 检验线 · main facb90bc6。Godot 4.7.1.stable.official.a13da4feb，隔离开发副本和独立 HOME，图形使用 Xvfb 1920×1200、Mesa llvmpipe、OpenGL3、Dummy 音频。

## [#1724](https://github.com/oZlUche/packsoudc/pull/1724) · QA-Honor-Placement · P2

代码 c44002811，交件 0bf939924，目标 collab/p07-l1-06-pantheon-play-r1。**合法包外落点显示红色，实际可放下并存读。** 自由模式马库斯，8×6 棋盘，原皮革包、小包，两匕首竖放 (2,0)、(4,0)，军功牌 3 点。开关开、关各走一遍地图背包拖动。颜色依据 InventoryView 的预览标志与绘制分支判定。

| 路线 | 预览与提交 | 包内空格 |
|---|---|---|
| 自带格 (3,2) → 小包 (3,1) | 绿，开启时写受益 +2，松手成功 | 9 → 8 |
| 小包 → (3,2)，再进小包 → (6,4) | 两处都在盘内、未禁用、无包无物。两档均红，开启时无提示，松手均成功 | 各 8 → 9 |
| (6,4) 保存并反序列化，再从现场回小包 | 读回同一编号在 (6,4)，现场可再入包 | 读回 9，入包 8 |
| 小包 → 皮革包 (2,2) → 越界 (-1,1) | 前者绿且成功，后者无预览，拒绝并留在 (2,2) | 保持 8 |
| 移到匕首 (2,0) | 黄，顶替后匕首在手，取消后核三件归属 | 未按空格落点判定 |

无头 pin2 共 56 项，6 项失败，退出 1。两档各两次红色错误，开启时另缺两次提示。图形 keys 独立 24 项通过，退出 0。视口输入 Q、E，方向 0 → 3 → 0，Esc 还原。顶替后取消手中匕首，现场和存读后军功牌及两匕首均各一件在盘，无地上副本。

[悬停路径](https://github.com/oZlUche/packsoudc/blob/0bf939924/ui/inventory/drag_layer.gd#L612-L618) 按定义判断，未通过便不调用候选提示。[提交](https://github.com/oZlUche/packsoudc/blob/0bf939924/ui/inventory/drag_layer.gd#L1033) 用实例放置，可识别自带底板。开关关闭同样红，候选增加的提示也受影响。应统一已有合法性判断，保留普通物品、固定物、越界和顶替规则。当前测试把 (6,4) 无提示当作预期，应同步修正。

未覆盖借包同版 17 → 16 → 17、精英胜场实记 7 → 10、多格单件及纯盾组合。初版 pin.log 常量写法导致脚本解析失败，退出 1，执行 0、未覆盖 2，已用 preload 修正。有效套件跳过和未覆盖均为 0。

## [#1735](https://github.com/oZlUche/packsoudc/pull/1735) · QA-Trial-Viewport 的 T13 分项通过

头 1095cf822，目标 collab/p07-t13-seed-trial-r1。吃红果串再吃赠送山梨，展开两级提示。英文大字、900 可用宽第 9 帧中两栏分开，未达标原因和两份梨的来源可读。中英文三档字号、普通和窄版 12 组，左栏右缘与右栏起点为 622 / 636 或 445.94 / 455.98。作物键均未越界，悬浮提示字段保留全文。重置后分别聚焦两份梨并派发回车，选择和焦点一致。未逐项等待悬浮气泡显示。

无头 /test_p07_trial_seed 两套件 288 项通过。中文大字普通宽无头、英文大字窄版图形重放各 19 步零不符。独立图形 columns 12 组通过，均退出 0。仅关闭此分项，不影响旧单盾裁切、短字和 T10 间距。

## 复现材料

[日志节选与帧哈希](evidence/2026-12-17-qa-honor-seed/results.txt) 与脚本同目录。pin、keys 去掉 .txt，分别复制到 tests/ui/test_qa_pin.gd、tests/ui/test_qa_pin_keys.gd，通过 -s res://tests/run_tests.gd -- 文件名运行。columns.gd 用 -s 独立运行。重放设 PACKSDC_TEXT_SIZE=large，入口 res://tools/p07/p07_trial_seed.gd，参数 --replay --lang=zh 或 --replay --lang=en --narrow --shot=空目录。

两次导入退出 0。越界拒绝是预期负例。退出时资源清理和 VSync 日志不计入玩法失败。原始日志与截图在工作区 /workspace/qa-1736.zip，未入库。未做阶段回归、真人或实机验证。
