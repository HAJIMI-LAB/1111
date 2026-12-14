# 项目变更记录

## 2026-12-14

- Codex 建立 AGENTS.md 和 coordination 共享记录。
- 配置根目录 Git 忽略环境、缓存、生成图像及第三方仓库。
- 增加 Git 文本行尾约定。
- README.md 增加协作入口。
- 复核 Python 依赖检查与 4 项投影测试通过。
- 初始化 main 分支，核对大型目录均被忽略。未配置 Git 身份，尚无初始提交。
- Antigravity 读取共享规则与交接文件，完成 `MAP-001`（2:1 母版与三种离线球面投影）的图像二进制规格与视觉效果验收，并补充核实 Inkscape、GIMP 3 实际路径及 `.cache/qgis.msi` 离线包状态。
- Antigravity 归档概念图至 `concepts/`（已加入 `.gitignore`），并新增 D 盘环境迁移脚本 `scripts/migrate_to_d.ps1` 与 `工具_迁移软件环境到D盘.bat`（立项 `ENV-002`）。

## 既有功能

- 高程预处理默认输出 2:1 母版，支持 8/16 位 PNG。
- 增加三种投影、视点选项及一键批处理入口。
- 生成双潮海示例与投影对照图。
