# 集市道具悬浮窗背景实截

Godot 4.6.3，Compatibility 渲染器，1600 × 1000，中号文字。中英文各摄取 16 件道具，覆盖六档稀有度和全部 13 种描述背景。

用基地商店测试夹具指定散货摊库存、显示真实集市界面，把鼠标移动事件送到商品实际占用的格子。待正常浮窗显示并完成绘制后，从游戏视口读取整帧。逐件核对实例 ID、窗口可见性及铭牌稀有度。对照图按窗口矩形从同一帧裁取，价格、描述和操作栏均来自游戏。

| 画面 | 中文 | 英文 |
|---|---|---|
| 普通至神话 | [六档](evidence/2026-12-04-item-backgrounds/zh-1.webp) | [六档](evidence/2026-12-04-item-backgrounds/en-1.webp) |
| 武器、珍货、药剂、军功牌、行囊、种子 | [六件](evidence/2026-12-04-item-backgrounds/zh-2.webp) | [六件](evidence/2026-12-04-item-backgrounds/en-2.webp) |
| 原料、防具、弹药、佩饰 | [四件](evidence/2026-12-04-item-backgrounds/zh-3.webp) | [四件](evidence/2026-12-04-item-backgrounds/en-3.webp) |
| 完整游戏视口 | [16 帧](evidence/2026-12-04-item-backgrounds/zh/) | [16 帧](evidence/2026-12-04-item-backgrounds/en/) |

首轮实截发现机关圆规带入了原图的文字，已调整素材取样并重新截图。道具浮窗回归套件 test_tooltip_170 通过 198 项断言；逐项比对设计表的 359 条道具定义及 435 条派生关系，分类差异为零。独立数据核对工具退出时 Godot 报告仍有 6 个资源被引用。图形环境报告无法更改 VSync；成功读回了视口。未覆盖其他字号、图形后端及非集市入口。
