# MOD-470 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 枚举 | `ContentPaths.resource_names` | `get_files()` 每个名字去掉一层 `.remap`，留 `.tres` / `.res` 结尾的（分大小写），整体 `sort()`（字节序，不去重） |
| 装载 | `ContentPaths.load_resources` | 按枚举顺序 `ResourceLoader.load`，装不出来的跳过、不报 |
| 按类型 | `ContentPaths.load_typed` | 在 `load_resources` 上用 `is_instance_of` 过滤，类型不符的静默丢掉 |
| 作者 id | `ContentPaths.ids_in` | 先排序再留 `.json` 结尾（分大小写），`get_basename()` 只去最后一段后缀 |
| 内容版本戳 | `ContentPaths.content_stamp` | 六个目录的 `resource_names` 拼起来取哈希，重复名也进哈希 |
| 调用方 | `Forge`、`ItemDatabase`、`TagRegistry`、`SetDatabase`、`NpcChatter`（load_resources）；`RecipeDef`、`SmithRecipeDef`、`Market`（load_typed）；`ContentLibrary`、`ContentCheck`（resource_names）；编辑器表格、`TextLint`、`ContentSnapshot`（ids_in） | 只读核过，本卡不改 |
| 本卡 | `core/run/mod_470/` `Mod470AssetDirCheck` | 在 `user://` 外的临时目录造样本，独立枚举、独立认类型，与上面四个函数逐项比；真实六个资产目录、四个作者目录只读比，前后比文件戳与 export_presets.cfg 的 md5 |
