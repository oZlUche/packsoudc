# 分批重绘与同包验收

基线 `720cea3cb` 包含 426 个 `data/items/*.tres` 定义。其中 65 个 ID 已在美术分支完成重绘，包括定稿的 A+ 釉彩砚。以 `7eae8a3c0` 到基线的生产贴图实际变更为依据。其余 361 个 ID 编入 [49 批清单](queue.tsv)。批号代表审阅次序，完成情况见[验收进度](progress.md)。已验收批次不重复派画。

## 交接和审图

- 逐批使用 [行囊道具美术规范](../README.md)。按实际物件分组，保留观察方向、主轴、稀有度和原占格。只对能借痕迹说明用途的用具选用一处使用痕迹。原图仅供理解物件。每批交付各 ID 的独立透明母图、实际提示词及修订说明。
- 绘画分支 `codex/field-kit-night` 以 `codex/item-art-refresh` 为目标。逐次核对提交号，只接入审过的 `tools/field_kit/masters/night/<批号>/<id>.png` 与 `prompts.md`。核对透明边界、画布短边至少 512 像素、视角、用色和 48 像素辨识度。需要重画时保持原 ID 和占格。仅在美术分支替换成品。
- 清单中 `mask` 从上到下用斜杠分行，`#` 为占格，`.` 为空位。x、y 是在 9×5 预览板中的左上角坐标，从 0 起算。fill 为等比缩放占比，可按实机反馈调整。工具逐条核对实际形状、重复 ID、重叠和越界。空位用已验收的真实道具填充。
- `ooze_sludge` 与 `lone_king_pack` 在基线没有两档独立 PNG。首次补图时另查原有回退和导入配置。背包还需单独检查作为容器时的底板和物品覆盖，混装图只覆盖物品展示。异形道具若进入缺口则拒绝写入，回到母图修正。不要通过更改数据来掩盖图形问题。

## 同一件物品的状态图

001 至 049 按独立道具 ID 统计。050 与 051 另列 [贴图清单](../../../assets/items/manifest.json) 中的 22 个变体，沿用相同的双档烘焙和三档实机检查。清单的 id 列填写包含后缀的文件名，不带扩展名。工具取 @ 前的部分读取道具定义及占格，校验后缀与贴图清单一致，保留完整文件名写图。补批不增加独立道具数。

- 050 为三种中阶魔晶石的十二张耐久图。三行依次为火焰、冰霜、闪电，从左到右为 c3、c2、c1、c0。预览使用 WearProfile.art_variant 在低于满耐久的次数中查找该档，当前依次为 19、10、1、0 次。
- 051 为军功牌四阶、月光草籽两阶、荆棘种子两阶和铁木苗两阶。每行按生长阶段从左到右排列，预览按 s 后的数字设置 growth_stage。

每件实例通过 ItemPainter.variant_of 校验实际状态。日志中应分别有 12 和 10 行 VARIANT_OK。Before 只拍原状态图的布局，须在新图接入后执行 After，再核对同一物品跨状态的形状和材质。状态写入仅发生在临时预览实例中。

## 装备后的背包

023 至 025 同时检查入库图和已装备的背包层。在通用流程的 Before 之后、After 之前追加一次同批 `-Phase Before -Equipped`。普通 After 完成烘焙和导入后，再执行 `-Phase After -Equipped`。附加检查复用成品，独立输出到批号下的 `equipped` 子目录，不覆盖入库图。

预览用需要背包覆盖的 GridInventory，按 [CONTENTS](preview.gd) 放置真实道具。每个包都要承载物品。023 与 024 分别用两枚魔晶石、金条和银杯跨包，确认每个覆盖格有包且跨包物件不归属于单个包。025 检查单个军用行囊的留白和边缘。日志记录 EQUIPPED_OK 和 CROSS_BAG。这里只测试摆放与静态显示，未模拟拖拽或战斗加成。

## 串行复现

在 Windows 仓库根目录执行。示例批号替换为实际三位数，输出到仓库外的独立证据目录。先在替换前运行 Before，避免覆盖已留存的基准画面。复查母图后可用 Check 做只读预检。After 自带相同检查，写回本批成品、重新导入、截取三个尺寸、比较像素和运行三个定向测试套件。

```powershell
$review = @{
    Batch = '001'
    Godot = 'G:/Godot_v4.7.2-stable_win64.exe'
    Evidence = 'G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/night'
}
& ./tools/field_kit/night/verify.ps1 @review -Phase Before
& ./tools/field_kit/night/verify.ps1 @review -Phase Check
& ./tools/field_kit/night/verify.ps1 @review -Phase After
```

手动运行预览时用 `godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/night/preview.tscn -- --batch 001`，空格切换 80、60、48 像素。截屏使用固定 48 fps 对齐红宝石相位。

按批查看 `bags-80.png`、`bags-60.png` 和 `bags-48.png`，核对每件的尺寸、轮廓、视角、反光和缺口邻物。确认 diff 日志只涉及目标，查看 tests.log 的断言结果及报错。记录实际缺陷、工具问题、负向日志和未覆盖项，更新测试报告与索引。只提交已验收文件，不提交临时图、缓存或截图。

异形批次的烘焙日志用 CELL_COVERAGE 记录实占格内 alpha 不低于 0.5 的像素比例，逐格复查肉眼是否会误认空位。占比用于提示审阅，不设置适用于所有物件的固定合格线。

异形批次额外运行一次 `--neighbors-only`。先按完整布局摆好所有物品，再移除本批目标，仅渲染原位置的邻物。新版图中目标占格外的每个像素必须与这张独立对照完全一致。仍逐像素比较旧图和新版，若差异只在旧图空缺格，且新版与独立对照完全一致，会记录坐标并警告，审阅时需回查旧 PNG 并在报告中说明。其他位置出现差异或新版影响邻物均报错。已有同一轮 Before、After 截图时，可用 `-Phase Review` 复查对照与测试，不覆盖这两组截图。
