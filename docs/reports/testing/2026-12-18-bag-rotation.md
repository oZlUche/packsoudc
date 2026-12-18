# 拖拽格线与整包旋转

基线 4dcab69f8。InventoryView 默认使用 BagGrid.DRAG。格线依随拖拽占格提示，在同包相邻格之间显示。未改变容器容量、旋转规则或美术资源。

## 验证

- 导入后运行 Godot 4.7.2 `--rendering-method gl_compatibility --resolution 624x504 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_bag_grid.gd -- <输出目录>`，检查 BAG_GRID_OK、ROTATIONS_OK 和错误日志。C 使用默认值，跨包放下巨斧后再拿起并取消，两次操作结束均关闭格线，位置正确。
- 对每个背包调用 detach_bag 和 attach_bag，依次转至 0°、90°、180°、270°，最后归零。空包和每包一物分别检查包格归属、物品方向、归属及复位位置。16 个包、4 个方向、2 种装载量分别截取正常及模拟拖拽占格画面。没有发现格线跨包或内容物落错格。
- 本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/rims/lines/rotation/`。index.html 按包裁取实机原图排列，浏览器检查四组各 64 格。focus.png 展示重点样本。沿用[上次测试](2026-12-18-bag-grid.md)八套并补充 test_board_bags.gd 和 test_ctrl_whole_bag_274.gd，共 1011 项断言通过。

## 观察和限制

军用行囊的铆接件、工具卷绑带随包转动合理。百宝囊的流苏、粗麻袋的绳头在倒置时朝上，孤王行囊的皇冠倒置后辨识度下降。麦酒泡沫在倒置时朝下，密封药瓶则问题较轻。这些属于美术观察，暂未改图。

初次扩展截图工具时漏传 grab_requested 的视图参数，另一次把不符合标签的黄铜齿轮装入工具卷。已修正并换成电弧线圈芯，复跑通过。直接移除非空背包、取消换包后自动装填的警告符合预期，无头退出仍有未释放资源日志，原因未定位。未覆盖全部内容物组合、满包旋转、其他 UI 缩放或导出包。
