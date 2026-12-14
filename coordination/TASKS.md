# 共享任务看板

更新日期为 2026-12-14，时间使用 Asia/Shanghai。

| 编号 | 任务 | 当前执行者 | 状态 | 涉及文件或范围 | 验收标准 |
| --- | --- | --- | --- | --- | --- |
| COOP-001 | 建立本地双向交接与版本管理 | Codex | 完成 | AGENTS.md、coordination、Git 配置文件、README.md | 记录可读，环境和投影测试通过，Git 排除大型目录 |
| MAP-001 | 2:1 母版和三种离线投影 | Antigravity | 完成 | scripts/project_world.py、preprocess_heightmap.py、projections | 自动测试通过（Codex），Antigravity 已核验视觉效果与 8/16 位 PNG 规格 |
| ENV-001 | 修复 QGIS 安装 | 未认领 | 阻塞 | QGIS 安装日志及安装目录（`.cache/qgis.msi` 已下载） | 安装成功、可启动且 winget 能识别，现有报错 1603 待诊断 |
| ENV-002 | 关联软件与 Python 迁移至 D 盘 | 待执行 | 待办 | scripts/migrate_to_d.ps1、工具_迁移软件环境到D盘.bat、.venv | Inkscape、GIMP 3、Python 迁至 D:\Apps 并保留兼容联接，.venv 绑定 D 盘 Python，QGIS 装入 D:\Apps\QGIS_LTR |

开始新任务时增加行。接手时更新当前执行者和状态，完成后保留验收记录。

## 验收记录

- **2026-12-14 `MAP-001`（Antigravity 验收通过）**：
  - **规格核验**：PowerShell 解析全部 10 张输入/输出 PNG 的 IHDR 头确认——母版 `Twin_Tides_2x1_heightmap_8bit.png` 与 `16bit.png` 均为 `2560×1280`（精确 2:1 居中补黑，未拉伸原 `2048×1280` 比例），`colorType=0`（单通道灰度），位深分别为 8 位与 16 位；三种投影 `Robinson.png`（`2560×1298`）、`Azimuthal_Equidistant_north.png`（`2560×2560`）、`Orthographic.png`（`2560×2560`）均完整保留 8/16 位单通道灰度。
  - **视觉审阅**：审阅对照图 `projections/Twin_Tides_comparison.png` 及各灰度投影原图，海面与球外纯黑干净无插值灰边，山脊至海岸高程过渡平滑无色阶断层，跨 `±180°` 日界线连续无接缝，球面透视与极地环抱几何准确。
  - **验证边界说明**：Codex 已跑通 `.venv\Scripts\python.exe scripts/test_world.py`（4 项通过）与 `pip check`；Antigravity 沙盒受 `C:\Users\h1395\python.exe` 路径隔离限制未在沙盒内复跑 Python 进程，通过代码审查、二进制头核验与视觉审阅完成交叉验收。
