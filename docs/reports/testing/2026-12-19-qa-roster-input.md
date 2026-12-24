# 试玩新档选人图形巡查

[开发自测 #2627](https://github.com/oZlUche/packsoudc/pull/2627) 已核普通及试玩出征。本轮在 main `4b5a414965f77b4f9c2652ce07033489b57341c2` 独立补查试玩角色栏，未重跑出征或阶段回归。

中文、英文各小中大三档，展开后实际有效点击 18/18。三人按钮都可见、启用、在视口内，选中 ID 正确，只有目标键按下，按钮区域渲染像素发生变化。无新增已证实游戏缺陷。像素变化可能含悬停，不据此判断文字截断、美观或全部卡片内容。

## 复现和证据

Godot 4.7.1.stable.official.a13da4feb，独立 HOME 和 XDG 测试目录，Xvfb 1800×1100，llvmpipe。工作盘已满导致初始沙箱命令退出 101，改用内存隔离副本。资源导入退出 0。请求窗口 1600×1000，实际逻辑视口 1777×1000。

沿用 test_character_setup 的新档准备，脚本指定试玩、跳过教程并重读，进入 slice_ruins。用 Viewport.push_input 发送鼠标移动、左键按下和释放，读取绘制帧。角色栏初始收起，点栏头展开，依次点马库斯、安德烈乌斯，另起新档展开点布鲁图斯。见[输出节选和临时脚本](evidence/2026-12-19-qa-roster-input/probe.txt)。

```sh
godot --headless --import
godot --rendering-method gl_compatibility --audio-driver Dummy --resolution 1600x1000 res://probe.tscn
```

- first 退出 1。误取隐藏按钮坐标，第一击实际展开栏头，布鲁图斯六次无效。展开后的另两人 12 次有效。
- second、out 各退出 1。只查第一击，分别多等 5 个绘制帧、24 个处理帧。后者确认按钮仍隐藏，鼠标命中 Head。属于探针操作错误。
- finalrun 使用 fixed.tscn 显式点击栏头再点布鲁图斯，六次通过，退出 0。跳过 0，脚本错误 0，无预期负例。虚拟显示分配时有监听地址占用提示，已获得渲染帧。驱动不支持调整垂直同步，退出有纹理、着色器、资源释放及 RenderingServer 日志，原因未定位。
- 未覆盖实体鼠标、手柄、真人体验、实机、其他分辨率、战斗及返营。仅作选人入口证据，不代表阶段放行。
