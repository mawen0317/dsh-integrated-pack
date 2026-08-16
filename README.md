# 🐟 大肥鱼整合包 — DeepSeek Harness Community Pack

开箱即用的 [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) 插件整合包，一键安装即可获得精选插件、自定义皮肤和优化配置。

> 基于 DeepSeek Harness v0.1.0-rc.6 | Node.js 22+

## ✨ 包含内容

| 插件 | 说明 | 来源 |
|------|------|------|
| **gal-view** | Galgame 风格对话界面 | [Ayase34/gal-view](https://github.com/Ayase34/gal-view) |
| **dsh-reasoning-effort** | 模型 + 推理强度滑块 | [HanaAyane/dsh-reasoning-effort](https://github.com/HanaAyane/dsh-reasoning-effort) |
| **dshmarket** | 可联网可视化插件市场（300+ 社区插件） | [npm: dshmarket](https://www.npmjs.com/package/dshmarket) |
| **dsh-ui-status-label** | 可配置的运行状态文本 | [alingalingling/ui-status-label](https://github.com/alingalingling/ui-status-label) |
| **hindsight** | AI 编码代理框架 | [npm: @vectorize-io/hindsight-coding-agents](https://www.npmjs.com/package/@vectorize-io/hindsight-coding-agents) |

### 内置优化配置

- 📦 **上下文压缩**：自动折叠长对话历史，控制 token 消耗（thresholdRatio: 0.35）
- 🔧 **命令压缩**：手动 `/compact` 命令，随时压缩当前对话
- ✂️ **工具结果裁剪**：自动精简过长的工具调用结果（保留首尾）
- 🪙 **Token 计量器**：实时显示 token 消耗
- 🎨 **女仆工坊皮肤**：预置 UI 主题

## 🚀 一键安装

### 前提条件

- Windows 10/11（64 位）
- 约 500MB 可用磁盘空间
- 需要联网（安装过程会下载 Node.js 和插件）

### 安装步骤

1. **下载**这个仓库（Code → Download ZIP）
2. **解压**到任意位置
3. **双击运行** `install.bat`
4. 等待安装完成（约 2-5 分钟）
5. 按提示填写你的 API Key
6. 运行 `dsh web` 启动！

### 安装后的目录结构

```
~/.dsh/                           ← DSH 配置目录
├── settings.yaml                 ← 全局设置（需要填写 API Key）
├── cordis.patch.yml              ← 插件配置（压缩组等）
├── assets/                       ← 皮肤资源
├── writing/                       ← 场景文件夹
├── office/
├── roleplay/
└── profiles/web/                 ← Web Profile
    ├── package.json              ← 插件清单
    ├── .npmrc                    ← npm 源配置
    └── node_modules/             ← 已安装的插件
```

## ⚙️ 手动安装

如果你想手动安装或自定义选择插件：

```bash
# 1. 安装 Node.js 22+（https://nodejs.org）

# 2. 安装 DSH
npm install -g @deepseek-ai/dsh

# 3. 初始化 DSH（首次运行自动创建配置）
# 下面这一步只是确保目录存在，实际安装器会自动完成
# dsh --profile web --dump-config > nul 2>&1

# 4. 安装插件（在 ~/.dsh/profiles/web 目录下）
cd ~/.dsh/profiles/web
pnpm add dshmarket
pnpm add @vectorize-io/hindsight-coding-agents
pnpm add github:Ayase34/gal-view
pnpm add github:HanaAyane/dsh-reasoning-effort
pnpm add github:alingalingling/ui-status-label

# 5. 启动
dsh web
```

## 📋 已知问题

- **GitHub 插件安装失败**：部分地区可能无法访问 GitHub，可尝试设置代理或使用 `dshmarket` 插件市场安装
- **pnpm 404 错误**：安装脚本已自动配置 npm 官方源，通常不会出现
- **API Key 未配置**：启动后如果无法对话，请检查 `~/.dsh/settings.yaml` 中的 API Key

## 🤝 贡献

欢迎提交 PR 和 Issue！

- 如果你有好的插件推荐，欢迎提 Issue
- 如果安装脚本有问题，请附上 `~/.dsh/install.log` 日志

## 📄 许可证

[MIT License](LICENSE)

本项目基于 [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) (MIT)，感谢 DeepSeek AI 的开源贡献。

## 🔗 相关链接

- [DeepSeek Harness GitHub](https://github.com/deepseek-ai/deepseek-harness)
- [DSH 社区插件市场](https://github.com/awesome-dsh-plugins/awesome-dsh-plugins)
- [DSH 插件开发文档](https://github.com/deepseek-ai/deepseek-harness/tree/master/docs)
