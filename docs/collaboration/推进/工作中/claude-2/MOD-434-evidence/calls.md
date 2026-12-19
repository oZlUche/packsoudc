# MOD-434 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 读整本 | `XlsxReader.read` | workbook.xml 列表 + workbook.xml.rels 找文件；sharedStrings 按 si 收 t（含注音段）；`_sheet_rows` 按格子的 `r` 定行列，没写 `r` 的格子列号为 −1 被丢掉 |
| 定类型 | `XlsxReader._value` | s 查共享表（越界为空）；inlineStr / str 原文；b 只看是不是 "1"；e 为空；其余空串为空、否则 `float()`（读不成数的变 0） |
| 表头映射 | `XlsxReader.rows_as_dicts` | 第 1 行当表头，`String(表头)`（表头是数或布尔时脚本错误）；每行只取到这一行的宽度为止 → 短行右边缺键；空表头列跳过；重名后者覆盖；缺表进问题 |
| 格子文字 | `XlsxReader.cell_text` | 空 ""；整数值的浮点 `str(int(v))`（超出 64 位整数时溢出成下限）；其余 `str()` |
| JSON 格 | `XlsxReader.json_cell` | 空或全空白 → {}；解析不了或不是对象进问题 |
| 调用方 | `TechsTable.fields`（节点 / 等级）、`GodsTable`（神明总表等） | 本卡只读这两本实表，前后核 md5 与修改时间 |
| 本卡 | `core/run/mod_434/` `Mod434SheetCheck` | 独立按地址读值、独立定类型与表头映射，逐格 / 逐键对照，记首次错位与出处；临时工作簿写系统临时目录、用完删 |
