# 当前项目状态

记录日期为 2026-12-14。后续执行者应在改变状态前核验相关事实。

- 工作区为 D:\mapnovel。
- Python 使用 .venv\Scripts\python.exe，含 Pillow、NumPy、OpenCV-headless、pyproj。
- 本次复核 pip check 退出码为 0，输出 No broken requirements found（Codex 宿主实测；Antigravity 沙盒因 `.venv` 指向 `C:\Users\h1395\python.exe` 受路径隔离限制未在沙盒内重复运行 Python 进程）。
- 本次复核 scripts/test_world.py 的 4 个测试全部通过（Codex 宿主实测）。
- 预处理默认居中补黑至 2:1，支持 --keep-size 保持旧尺寸。
- project_world.py 支持 Robinson、极地 Azimuthal Equidistant、Orthographic，保留 8/16 位灰度。PNG 不附带 GIS 坐标元数据。
- 示例输入为 heightmaps_input/Twin_Tides.png（`2048×1280`），母版位于 heightmaps_output（`2560×1280`），投影位于 projections。`MAP-001` 已由 Antigravity 完成 PNG IHDR 二进制规格（尺寸、8/16 位深、单通道 ColorType=0）与视觉几何效果验收，状态更新为完成。
- Fantasy-Map-Generator 与 MapGenerator（含 `dist/bundle.js`）及内嵌完整 `milsymbol.js` 的 `离线兵牌生成器.html`（815,780 字节）均已核实在位；两个上游仓库内容由根仓库忽略。
- Inkscape 与 GIMP 实际可执行文件已由 Antigravity 核实在位：`C:\Program Files\Inkscape\bin\inkscape.exe`、`C:\Users\h1395\AppData\Local\Programs\GIMP 3\bin\gimp-3.2.exe`。
- QGIS 前次 MSI 安装返回 1603，`D:\mapnovel\.cache\qgis-install.log` 显示 `Install server not responding`。本次核查 `C:\Program Files`、`D:\Apps`、`D:\Program Files` 均无 QGIS 目录，不能标记安装成功；但离线安装包 `D:\mapnovel\.cache\qgis.msi`（`580,468,736` 字节）已完整在位，修复 `ENV-001` 时可直接复用而无需重下。
- 协作通过本地 Markdown 与 Git 交接。无自动唤醒或跨应用聊天同步。
- 本地根 Git 仓库已初始化，分支为 main，忽略规则已验证。不含远程仓库。
- 当前未配置 user.name 和 user.email，尚未创建首次提交。现有文件仍为未跟踪状态，Git 历史尚无恢复基线。使用用户指定或已有的提交身份后再建立首次快照。
