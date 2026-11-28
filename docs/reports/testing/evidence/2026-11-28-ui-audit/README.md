# 2026-11-28 UI 审查证据

基线 `9367041b`；主报告 [../../2026-11-28-full-ui-audit.md](../../2026-11-28-full-ui-audit.md)。

- `screenshots.json`：152张原始PNG的文件名、桌面尺寸、字节数和SHA256。图像不提交仓库。
- `pairs.json`：14组前后截图、差异边界与阈值12的变化像素比例。包含切页/背景/鼠标变化，不能直接作为缺陷判定。
- `contrast.json`：45项调色板与两处实际渲染局部采样，保留采样局限。
- `analyze_evidence.py`：只离线读取图像、输出以上清单；依赖 Pillow，不驱动游戏。
- `new-player-meta.json`：完全独立的新档测试存档，来自跳过教程、完成三份设施委托后的保存；不含真实玩家资料。
- `prepare_fixture.py`：从上面的新档生成成熟布局样本，只增加设施权限、阵营到访、声望、资金和尘；输出必须不存在。不能用它证明正常解锁流程。
- `verification.txt`：本轮实际命令、结果及错误分类摘要。

原始截图和完整日志：`/workspace/ui-audit-evidence/2026-11-28/`。该云环境没有现行报告约定的 `/mnt/project-files` 挂载；不能保证跨环境持久性。`review.html` 用两列并排展示所有配对图，直接打开或解压证据包后打开；保持 screenshots 子目录相对位置。

## 复现测试环境

使用官方 Godot 4.7.1；不要使用本云端预装的4.6.3。下载来源：`https://github.com/godotengine/godot/releases/download/4.7.1-stable/Godot_v4.7.1-stable_linux.x86_64.zip`，实际版本 `4.7.1.stable.official.a13da4feb`。

游戏进程使用以下独立目录（测试目录可以换为另一份工作区路径）：

```sh
XDG_DATA_HOME=/workspace/ui-audit-mature/data \
XDG_CONFIG_HOME=/workspace/ui-audit-mature/config \
XDG_CACHE_HOME=/workspace/ui-audit-mature/cache \
DISPLAY=:0 XAUTHORITY=<云桌面提供的授权文件> \
/path/to/Godot_v4.7.1-stable_linux.x86_64 \
  --path /workspace/packsoudc --rendering-method gl_compatibility --audio-driver Dummy
```

尖括号是占位符，不是可以直接执行的命令。遵守云桌面的现有授权；本任务没有更改显示服务器安全设置。

全量测试使用另一套独立用户目录：

```sh
XDG_DATA_HOME=/workspace/ui-audit-check-471/data \
XDG_CONFIG_HOME=/workspace/ui-audit-check-471/config \
XDG_CACHE_HOME=/workspace/ui-audit-check-471/cache \
GODOT=/path/to/Godot_v4.7.1-stable_linux.x86_64 bash tools/test.sh
```

准备一个未被进程打开的测试存档副本，将 `new-player-meta.json` 放到 `<XDG_DATA_HOME>/godot/app_userdata/背包搜打撤/slots/1/meta.json`。成熟样本先用 `prepare_fixture.py` 生成到新路径，再放到另一套隔离目录，不能覆盖当前游戏正在使用的存档。

截图通过云桌面 Sky 工具采集，输入也通过原生桌面执行。除创建隔离样本外，没有用测试脚本直接切玩家页面或伪造点击成功。
