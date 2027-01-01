# Windows 版自动发布到 itch.io

[游戏页面](https://john-wang880.itch.io/dustline) · [工作流及运行记录](https://github.com/john-wang880/dustline-offline/actions/workflows/itch.yml)

## 发布新版

1. 按现有方式推送 `windows-vX.Y.Z` 成品分支。把游戏放在分支根目录，确保 `PLAY.txt` 第一行包含相同版本号。保留引擎及字体许可。
2. 更新 `main` 分支 README 开头的 Windows 下载链接，保留以下格式。首次二级标题前只放一个这样的链接。

   `https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-vX.Y.Z`
3. 推送 README 后，Actions 对照 itch.io 当前版本，校验成品，使用 Butler 上传到 `john-wang880/dustline:windows-x64`，并从 itch.io 回读版本。玩家始终从同一个页面下载。版本显示为 `X.Y.Z+提交前12位`。

同一版本分支有修订时，每 4 小时的定时检查会补发。想立即同步可以在 Actions 选择 **Dustline → itch.io → Run workflow → main**。手动运行默认勾选 **check_only**，只下载校验。取消勾选才会执行同步。版本号和提交均相同时跳过上传。分支中的历史版本、实验版、源码、网页文案和截图不自动发布。项目不会自动导出 Godot 包。

初始手动上传的 3.0.10 对应提交 `d5bb8fbcd91b`。在 Butler 通道尚未创建时，定时检查及 README 推送将该提交视作已发布。首次主动迁移或后续新版首次发布会创建独立的下载项。新通道就绪后可在 itch.io 隐藏手动 ZIP，保留回退副本。以后始终更新同一通道。

## 维护与恢复

- 游戏包必须与 Git 文件清单一致。脚本只接收已知的游戏文件、说明文档、地图图片及装备数据。新增合法文件类型时，先审查并更新 `.github/itch/sync.py` 中的校验规则，然后手动运行校验。
- 工作流拒绝发布比线上更旧的版本。需要恢复旧内容时，使用修正后的新版本号重新发布。若发布期间推荐版切换，检查最新一次运行。
- 上传完成后若回读超时，先看 itch.io 后台的构建处理状态，再重新运行。相同版本会跳过。GitHub 定时任务可能延迟，公共仓库长期无活动时可在 Actions 重新启用。
- `itch-production` 环境只允许 `main` 分支，环境密钥为 `BUTLER_API_KEY`。仅上传步骤使用它。更换密钥时使用 [Butler 授权](https://itch.io/docs/butler/login.html)，在 GitHub 环境中更新，核验后撤销旧授权。请勿提交凭据或粘贴进运行日志。
- 要暂停同步，在工作流页面选择 **Disable workflow**。已发布的下载不受影响。
