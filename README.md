[README.md](https://github.com/user-attachments/files/36701617/README.md)
# DSH 浏览器自动化 · 干净部署包

一个用于 **DeepSeek Harness（DSH）** 的一键配置包：安装后，DSH 中的助手可以通过浏览器工具打开网页、点击、输入、截图，并且让浏览器**记住登录状态**。

**它是干净的：** 不包含任何账号、密码、Cookie、浏览器登录数据、聊天记录或个人信息；包含的浏览器配置目录是空的，第一次使用时由使用者自己登录。

---

## 1. 这个包解决什么

安装后在 DSH 的 profile 配置中加入一个 MCP 浏览器服务（`serverName: browser`）：

- 由 [Playwright MCP](https://github.com/microsoft/playwright-mcp) 驱动本机的 Chrome 或 Edge。
- 使用一个固定的、独立的浏览器数据目录：`%LOCALAPPDATA%\dsh-browser-mcp\browser-profile`。
- 这个目录会保存登录后的 Cookie，因此 DSH 重启后浏览器仍可保持登录；再次使用无需重复扫码。
- 不干扰你平时使用的浏览器和它的登录数据。

安装脚本不会修改 DSH 本体，也不会触碰你现有 `browser-profile` 中的任何登录数据。

---

## 2. 环境要求

- Windows 10 / 11（64 位）。
- 已安装 **DeepSeek Harness（DSH）**，并且至少启动过一次；安装脚本需要找到 `%USERPROFILE%\.dsh\profiles\desktop\cordis.patch.yml`（如果使用其他 profile，见第 5 节）。
- **Google Chrome**（推荐）或 **Microsoft Edge**。脚本会自动检测，优先 Chrome；没有 Chrome 就用 Edge。
- 不需要单独安装 Node.js：本包自带一个便携 Node 运行时（Node.js v24.15.0，见 `THIRD_PARTY_NOTICES.md`）。
- 不需要管理员权限。
- 不需要联网安装依赖（`node_modules` 已随包附带）；但网页本身当然需要网络。

---

## 3. 一键安装

1. 先**完全退出 DSH**（包括系统托盘中的后台进程）。
2. 把压缩包解压到任意目录（路径中有中文或空格一般也没问题）。
3. 双击 **`install.bat`**（请用当前 Windows 用户正常运行，不要“以管理员身份运行”，否则会装到管理员账户的 profile 下）。
4. 看到“安装完成”后，重新打开 DSH。
5. 在 DSH 中让助手用浏览器打开：

   > 打开 https://i.chaoxing.com/ ，停在登录页，我要扫码。

6. 弹出的 Chrome/Edge 窗口会显示学习通登录页；用**你自己的**学习通账号扫码或登录即可。
7. 之后正常使用 DSH 的浏览器工具操作页面；登录状态会保存在浏览器数据目录中。

> 提示：DSH 必须重新启动，新的 MCP 配置才会生效。浏览器工具显示为 `mcp__browser__...` 一类名称。

---

## 4. 登录状态与安全

- 登录状态所在的目录：
  `%LOCALAPPDATA%\dsh-browser-mcp\browser-profile`
- **请不要把这个目录发给任何人，也不要复制进公开共享的压缩包。** 它保存了你的登录 Cookie，等同于你的账号使用权。
- 学习通账号是实名的个人账号；请用**自己的**账号登录，不要让其他人使用你的登录状态。
- 登录过期（Cookie 失效）后，让助手重新打开学习通，按第 3 节的第 5 步再扫码/登录一次即可，配置无需重装。
- 这个包不绕过任何登录、验证码或权限；它只是把你正常的浏览器操作交给 DSH 的浏览器工具完成。
- 包内不包含任何浏览器登录数据。解压后查看 `payload` 与脚本即可确认。

---

## 5. 如果自动找不到 DSH profile

默认会寻找：

```text
%USERPROFILE%\.dsh\profiles\desktop\cordis.patch.yml
```

如果使用其他 profile（例如你有多个 profile），或者自动检测失败，可在 PowerShell 中指定：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install_browser_mcp.ps1 -ProfileDir "C:\Users\你的用户名\.dsh\profiles\你的profile"
```

也可以指定安装目录（默认 `%LOCALAPPDATA%\dsh-browser-mcp`）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install_browser_mcp.ps1 -ProfileDir "..." -InstallDir "D:\dsh-browser-mcp"
```

安装脚本会：

1. 把便携 Node 和 Playwright MCP 复制到安装目录；
2. 创建一个空的 `browser-profile` 目录；
3. 在 `cordis.patch.yml` 中写入一段带标记的 `insert` 配置；
4. 先备份原始 `cordis.patch.yml`（文件名追加 `.bak-日期-时间`）；
5. 检查 Playwright MCP 能否用自带的 Node 正常启动。

如果 profile 中已经有一个名为 `mcp-browser` 的旧配置（且不是本脚本写入的），脚本会中止，避免重复。请先手动移除旧条目，或换一个干净的 DSH profile。

---

## 6. 卸载

- 双击 **`uninstall.bat`**：从 DSH profile 中移除本脚本写入的配置；安装目录、浏览器登录数据保留。
- 彻底删除安装目录和登录数据：在 PowerShell 中运行

  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File .\uninstall_browser_mcp.ps1 -DeleteFiles
  ```

  这会删除 `%LOCALAPPDATA%\dsh-browser-mcp`，包括 `browser-profile` 中的 Cookie，请先确认不再需要登录状态。

无论哪种方式，都要先退出并重新打开 DSH 让配置变更生效。

---

## 7. 包内文件

```text
DSH-Browser-MCP-Clean/
├─ install.bat                       # 双击安装
├─ uninstall.bat                     # 双击卸载配置
├─ install_browser_mcp.ps1           # 安装脚本（可带参数）
├─ uninstall_browser_mcp.ps1         # 卸载脚本（可带参数）
├─ README.md
├─ THIRD_PARTY_NOTICES.md
└─ payload/
   ├─ node.exe                       # 便携 Node.js v24.15.0
   └─ mcp/                           # Playwright MCP 0.0.86 及依赖
      ├─ package.json
      ├─ package-lock.json
      └─ node_modules/
```

安装后的目录结构：

```text
%LOCALAPPDATA%\dsh-browser-mcp\
├─ node.exe
├─ mcp\
├─ browser-profile\                  # 首次登录后出现 Cookie；默认是空目录
└─ 其他自动生成的运行文件
```

---

## 8. 使用示例（对 DSH 助手说）

- “打开学习通 https://i.chaoxing.com/ ，停在登录页。”
- “登录后帮我打开「计算机网络原理」课程，列出未提交的作业。”
- “点开第六章应用层章节测试，读取题目列表，不要提交。”
- “把当前学习通页面截图。”
- “检查浏览器控制台有没有报错。”

这个包只负责浏览器自动化；具体的答题、提交等操作由使用者自己决定并承担相应责任。

---

## 9. 常见问题

**提示找不到 DSH profile？**
先用第 5 节的方法显式指定 `-ProfileDir`。

**安装成功但 DSH 里没有浏览器工具？**
- 确认已**完全退出**并重新打开 DSH；
- 确认安装时没有出现“已存在 mcp-browser 配置”的提示；
- 可查看 `%USERPROFILE%\.dsh\profiles\desktop\cordis.patch.yml` 中是否有 `# >>> dsh-browser-mcp >>>` 标记段。

**浏览器没有弹出？**
确认 Chrome 或 Edge 已安装。脚本默认使用 Chrome；未安装 Chrome 时会写入 `msedge` 配置。

**登录过一次后还要扫码吗？**
同一个 `browser-profile` 下不需要重复登录，直到 Cookie 过期；过期后重新扫码即可。不要把这个目录发给别人。
