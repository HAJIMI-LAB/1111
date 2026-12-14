# mapnovel 共享协作规则

适用于在 D:\mapnovel 工作的 Codex 与 Antigravity。用户当前指令优先。

## 开始任务

- 阅读 README.md、coordination/STATUS.md、coordination/TASKS.md。
- Codex 查看 coordination/TO_CODEX.md，Antigravity 查看 coordination/TO_GEMINI.md。
- 读取涉及文件的现有内容与 git status，保留其他执行者的修改。
- 在 TASKS.md 中记录任务编号、当前执行者、状态、涉及文件和验收标准。状态可用待办、进行中、待验收、阻塞、完成。

## 工作习惯

- 优先在当前 D 盘项目中存放资源、虚拟环境、缓存及输出。
- Python 使用 .venv\Scripts\python.exe，依赖清单为 scripts/requirements.txt。
- 工具以初始化后可离线使用为目标。新增依赖需要同时更新清单。
- 灰度母版采用北向上的全球 2:1 经纬度栅格。预处理默认居中补黑，保留原图比例。
- 写入文件使用 UTF-8，Windows 批处理保留 CRLF。
- 分工可随任务调整。Antigravity 侧重设计和效果验收，Codex 侧重实现、部署和测试。
- 同一文件由当前任务执行者修改。若另一方已在处理，先通过任务记录协调文件范围。共享记录不构成系统级文件锁。
- 新发现的并行修改需先核对，避免覆盖。一次任务的执行授权不等于授权执行所有待办。
- 桌面 Gemini 应用与 Antigravity 是不同入口。交接以当前工作区文件为准。

## 验证与交接

- 按修改范围验证。投影或高程脚本修改后运行 .venv\Scripts\python.exe scripts/test_world.py。
- 环境变化后运行 .venv\Scripts\python.exe -m pip check。
- 将已验证事实写入 STATUS.md，决策写入 DECISIONS.md，变更写入 CHANGELOG.md。
- 给另一方的交接需包含任务编号、修改文件、验证命令、结果、遗留问题和后续动作。
- 未运行的验证注明未验证。存在失败项时记录阻塞原因，避免仅凭脚本的完成提示判断验收成功。
- 交接文件用于保存上下文，需要另一方读取才能接续。写入文件不会自动唤醒另一方，也不会同步聊天历史。

## Git

- 根仓库跟踪自有代码、启动脚本和共享说明。缓存、虚拟环境、地图输出、第三方仓库不进入根仓库。
- 提交前检查暂存差异，只提交本任务文件，不覆盖或撤销其他人的改动。
- 使用已有 Git 身份，不编造用户身份。未经用户授权不配置远程仓库、不推送。
- 若修改第三方仓库，先阅读其中的规则并单独记录版本与改动。
