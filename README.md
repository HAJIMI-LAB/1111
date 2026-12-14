# 纯离线架空地图制作环境（支持灰度高程图 Heightmap 工作流）

Codex 与 Antigravity 共用此工作区。开始任务先阅读 [共享规则](AGENTS.md)、[当前状态](coordination/STATUS.md) 和 [任务看板](coordination/TASKS.md)。双方分别读取 [给 Codex 的交接](coordination/TO_CODEX.md) 和 [给 Antigravity 的交接](coordination/TO_GEMINI.md)，完成后写回验证结果。详细决策和变更记录也位于 coordination。

在 Antigravity 中打开 D:\mapnovel 后，可以发送“读取 AGENTS.md、coordination/STATUS.md、TASKS.md 和 TO_GEMINI.md，说明当前任务及验收结果”。共享文件需要对方读取才能接续工作，不会自动同步对话或唤醒应用。根目录 Git 用于跟踪工具和交接记录，忽略虚拟环境、缓存、地图输出及两个上游仓库。

## 目录文件说明

| 文件 | 用途 |
| --- | --- |
| `1_一键安装与部署.bat` | 通过 `winget` 安装 Inkscape / GIMP / QGIS LTR，`git clone` 两个开源地图仓库，下载并内嵌 `milsymbol.js` 到单文件兵牌生成器，并安装 Python 图像处理依赖 |
| `工具_批量预处理灰度高程图.bat` | 双击批量处理 `heightmaps_input/` 中的 AI 灰度图，或直接把图片/文件夹拖到图标上处理 |
| `启动_Azgaar架空世界地图.bat` | 双击离线启动 `Azgaar/Fantasy-Map-Generator`（导入 8-bit 灰度高程图生成国界/河流并导出 SVG） |
| `启动_ProbableTrain城市地图.bat` | 双击离线启动 `ProbableTrain/MapGenerator`（生成城市路网） |
| `启动_离线兵牌生成器.bat` | 双击打开纯本地离线单文件 HTML 兵牌生成器 |
| `离线兵牌生成器.html` | 基于 `milsymbol.js` 的离线单文件兵牌生成器（含西幻/科幻兵种缩写与低饱和阵营配色，一键导出透明底 PNG / 矢量 SVG） |
| `scripts/preprocess_heightmap.py` | 轻量 Python 灰度高程图预处理脚本（单通道纯灰度 + 浮点高斯去 8-bit 断层 + 海洋压纯黑，输出 8-bit 与 16-bit PNG） |
| `工具_一键导出地图投影.bat` | 双击导出全部 2:1 母版的三种投影，或拖入单张图片、文件夹 |
| `scripts/requirements.txt` | Python 依赖列表（`pillow`、`numpy`、`opencv-python-headless`、`pyproj`） |
| `scripts/install_env.ps1` | 一键安装部署 PowerShell 脚本 |
| `scripts/local_server.ps1` | 零依赖本地静态 HTTP 服务器（无需 Python/Node） |

## 全球母版和离线投影

1. 把原图放进 `heightmaps_input`，双击 `工具_批量预处理灰度高程图.bat`。默认在平滑、压黑后居中补黑至最小 2:1 画布，不裁切、不缩放。输出在 `heightmaps_output`，文件名包含 `_2x1_heightmap_`。需要旧尺寸和旧文件名时给预处理命令加 `--keep-size`。显式指定 `--resize` 时会先缩放再补边。
2. 双击 `工具_一键导出地图投影.bat`，自动处理 `heightmaps_output` 下所有宽高比为 2:1 的图片。也可将图片或文件夹拖到此工具上，直接投影，跳过高程拉伸和平滑。拖入非 2:1 图片时会另存补黑后的 `master_2x1.png`。
3. 到 `projections\母版文件名\` 查看 PNG。Robinson 展示全球，Azimuthal_Equidistant 默认从北极俯视全球，Orthographic 只显示朝向观察者的半球。球外与海洋均为黑色。重复导出相同参数会更新对应文件。灰度图保留 8 位或 16 位，透明底图先合成到黑色背景。

**坐标约定**　以球体计算，图上方为北，左右边界为西经和东经 180°，上下为南北两极，中心为 0° 经线与赤道交点。补边只为架空世界指定经纬度范围，已有真实地理坐标或其他投影的地图需要先做地理配准。输出为图像文件，不带 GIS 坐标元数据。

在项目目录的 PowerShell 中运行以下示例。经度东正西负，纬度北正南负。默认宽度等于母版宽度。无需联网或运行 QGIS。

```powershell
.\.venv\Scripts\python.exe scripts\preprocess_heightmap.py heightmaps_input\Twin_Tides.png --land-min 57 --blur 0.85
.\.venv\Scripts\python.exe scripts\project_world.py
.\.venv\Scripts\python.exe scripts\project_world.py heightmaps_output\Twin_Tides_2x1_heightmap_8bit.png -p aeqd --pole south
.\.venv\Scripts\python.exe scripts\project_world.py heightmaps_output\Twin_Tides_2x1_heightmap_8bit.png -p ortho --lon 120 --lat 30 --width 2048
```

## 推荐离线制图工作流（Heightmap 核心）

1. **首次联网初始化**：双击 `1_一键安装与部署.bat`。
2. **预处理 AI 灰度高程图**：
   - 将 AI 生成的高程图放入 `heightmaps_input/` 文件夹，双击 `工具_批量预处理灰度高程图.bat`（或直接拖图到 `.bat` 上）；
   - 在 `heightmaps_output/` 中自动得到：
     - `*_heightmap_8bit.png`：纯黑海洋 + 去断层单通道灰度，直接导入 **Azgaar's**（`Tools -> Heightmap -> Erase -> Image Converter`）生成国界、城市、河流并导出 **SVG**；
     - `*_heightmap_16bit.png`：无色阶断层 16-bit 高程图，直接拖入 **QGIS** 生成高质量山体阴影（Hillshade）与平滑等高线。
3. **生成低饱和战棋兵牌**：打开 `离线兵牌生成器.html`，选用低饱和阵营配色与西幻/科幻兵种缩写（如 `MAG`、`MCH`、`DRG`、`魔导`、`机甲`），一键导出透明底 PNG 或矢量 SVG。
4. **合成与精修**：在 **Inkscape** / **GIMP** 中合并 QGIS 地形阴影、Azgaar's 矢量国界河流与离线兵牌，完成最终成品。
