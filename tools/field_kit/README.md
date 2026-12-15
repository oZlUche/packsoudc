# 行囊道具美术规范

## 开画前锁定观察方向

每件道具先确定 ID、原始占格、辨识特征、观察方向、摆放主轴、必要厚度。旧图用于理解语义，生成时只提供文字。按观察方向分组，禁止用同一句“正交投影”替代方向说明。商店、战利品、仓库、容器和玩家背包共用同一方向。

| 观察方向 | 应用对象 | 必须满足 | 退回重画 |
|---|---|---|---|
| 纯正视 | 瓶罐、酒杯、竖立药卷、挂鱼、直立袋装物 | 镜头与物体中心等高，正对主面，俯仰与偏航为零，口沿和底边水平 | 能看进容器、看到整片盖顶或明显侧面 |
| 纯俯视 | 食物、碗盘、平铺布料、根茎、卷口 | 镜头沿竖直方向向下，垂直于承托面，正圆盘和卷口保持圆形 | 圆盘被压成椭圆、同时看见顶面和大片侧壁 |

默认主轴水平或竖直。像弯角杯这样的自然曲线可以保留，杯口与底座仍水平。只允许物体结构必需的局部偏斜。旋转占格由游戏处理。厚度可为零，需要时以短边约 3%～8% 的窄边表现，不能借此倾斜镜头。禁止等距视角、三分之四视角和透视缩短。

## 每次生成的方向提示词

选一条写入提示词，另附具体主轴、轮廓、材质和识别特征。

- 正视用 “Orthographic straight-on front elevation, camera at object center height, zero pitch and yaw. Only the front face. Horizontal rim seen edge-on. No visible lid surface, interior or side wall.”
- 俯视用 “Orthographic plan view, camera directly overhead looking vertically down 90 degrees. Circular rims remain perfect circles. Top face only, optional narrow lower contour for thickness. No foreshortening.”
- 两者均加 “Align the main axis exactly vertically or horizontally. Zero roll. No diagonal staging, isometric or three-quarter view. No cast shadow, text or UI.”

## 出图与验收

1. 用深暖棕轮廓、简洁色块和少量材质笔触。沿用 12% 干刷与统一接触阴影，避免重复烘焙。生成后按道具定义切图，核对 60 与 160 像素每格两套 PNG。
2. 逐件检查上述退回条件，再将物品放回同包。固定底板、格宽、位置与邻居，检查 80、60、48 像素。重点看盖顶、碗盘、卷口、侧边、主轴和浅色轮廓。方向不合格的素材单独重画。尺寸测试通过不代表方向合格。
3. 报告记录每件的方向、替换范围、基线提交和实机证据。运行 apothecary.tscn 时用 --before 指向基线 assets/items 目录，空格切换对照尺寸。无此参数时保留原有笔触对照。