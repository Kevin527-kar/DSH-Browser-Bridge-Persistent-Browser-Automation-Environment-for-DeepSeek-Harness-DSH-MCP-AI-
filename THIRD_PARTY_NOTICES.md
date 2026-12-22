# 第三方组件说明

本部署包仅附带以下运行时及其依赖，均保持原样，不包含任何登录数据、Cookie 或个人信息。

| 组件 | 版本 | 许可证 | 位置 |
| --- | --- | --- | --- |
| Node.js | v24.15.0 | MIT | `payload/node.exe` |
| @playwright/mcp | 0.0.86 | Apache-2.0 | `payload/mcp/node_modules/@playwright/mcp/` |
| Playwright / Playwright Core | 1.66.0-alpha-2026-11-18 | Apache-2.0 | `payload/mcp/node_modules/` |

许可证文本：

- Playwright MCP：`payload/mcp/node_modules/@playwright/mcp/LICENSE`
- Playwright：`payload/mcp/node_modules/playwright/LICENSE`
- Node.js：https://github.com/nodejs/node/blob/main/LICENSE （MIT）

如果你重新分发本包，请保留上述许可证和说明。
