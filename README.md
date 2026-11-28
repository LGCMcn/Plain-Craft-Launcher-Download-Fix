# Plain Craft Launcher (PCL) · Download Fix

**第三方版本声明：** 本项目由 LGCMcn 基于 PCL 公开源码独立修改。产品名称为 **Plain Craft Launcher (PCL) · Download Fix**；原项目作者仍为 PCL 官方（龙腾猫跃及原项目贡献者）。本第三方修改与原作者及 PCL 官方无关，不代表 PCL 官方发布。

原作者：[龙腾猫跃](https://github.com/LTCatt) · [赞助原作者](https://meloong.com/afd/a/LTCat) · [PCL 官方项目](https://github.com/Meloong-Git/PCL)。保留仓库内 [LICENCE](LICENCE)，并在关于页面首位保留原作者署名与赞助入口。

## 当前版本

当前版本为 **v1.2.9**（文件版本 `1.2.9.0`），基于官方公开源码 **2.99.0.1**。第三方版本与上游版本分开编号。

- [GitHub 最新运行版与完整源码](https://github.com/LGCMcn/Plain-Craft-Launcher-Download-Fix/releases/latest)：运行包 `PCL.DownloadFix.Windows-x64.zip`，源码包 `PCL.DownloadFix.Source.zip`。
- [NAS 备用下载](https://ug.link/lgcm/filemgr/share-download/?id=3fb99fd396a54ed0835d5300e18540ce)：为新手提供备用下载入口，帮助加快获取文件。NAS 由维护者手动同步；版本以 GitHub Release 为准，可用同一发行版的 `SHA256SUMS.txt` 校验。
- [v1.2.9 发行说明](docs/releases/v1.2.9.md) · [使用说明](docs/usage.md) · [项目分析与验证](docs/analysis.md)。

## 本次更新

- **[ + ] 下载修复：** 保留 Modrinth 搜索和文件下载，支持按配置使用 Mod 镜像，并继续校验下载文件的大小和哈希。CurseForge 官方 API 按其要求使用用户自行配置的 Key。
- **[ + ] 个性化：** 保留背景图片、背景音乐、标题栏与自定义主页；Windows 主色保持蓝色，个性化不提供其他主题色。
- **[ + ] 恢复原版动效：** 导航、页面切换、滚动、控件、启动、最小化与关闭使用 PCL 2.99.0.1 上游实现。
- **[ - ] 修复：** 移除第三方导航缓存、页面入场、胶囊、平滑滚动和窗口快照动效，避免这些叠加效果继续影响输入与页面呈现；原版动效已在源码层恢复。
- **[ ? ] 尚未解决：** 已恢复上游动效实现，仍需在你的设备上复测页面切换与窗口操作，确认当前环境下的流畅度；完整游戏启动、真实 Microsoft 登录及跨设备网络环境不在本次更新的验证范围。

**Minecraft 游戏本体下载入口保持关闭。** 上游 2.99.0.1 已移除该入口，本项目继续遵循，不提供绕过实现。Mod 资源搜索与下载仍可使用。

## 技术实现

| 部分 | 技术 | 说明 |
| --- | --- | --- |
| 启动器界面 | VB.NET、WPF、XAML、.NET Framework 4.8 | 沿用 PCL 公开源码结构与页面生命周期 |
| 辅助模块 | C#、MeloongCore、PCLCS | 共用网络、文件、UI 与系统能力 |
| Mod 下载 | HTTPS、JSON、异步下载任务 | 使用来源元数据；按可用信息校验大小、SHA1 或 SHA256 |
| 界面动效 | PCL 2.99.0.1 原版 WPF 动效 | 使用上游页面、控件、启动与窗口过渡；未添加独立动画调度器 |
| 构建与检查 | PowerShell、MSBuild、C# SmokeTests、Python | 构建、运行程序集检查、生成发行包与 SHA256 清单 |

公开源码不表示可以解除上游限制，也不表示本项目与 PCL 官方具有隶属关系。第三方 Mod、镜像和外部网络仍由相应提供方负责；哈希校验用于核对文件完整性，不等于安全审计。

## 安全与源码

维护者声明：**本第三方版本不会主动植入病毒、木马、挖矿程序、盗号功能或隐蔽后门。源码公开，欢迎随时检查和复核。**

维护者表态：**“藏毒作者迪克爆炸。”**

声明是维护者对本项目的承诺，不是对第三方文件或所有运行环境的绝对安全保证。请从发行页获取文件并核对 SHA256。

## 构建

需要 .NET SDK 9、Visual Studio .NET 桌面构建工具及 .NET Framework 4.8 Targeting Pack。

```powershell
git clone https://github.com/LGCMcn/Plain-Craft-Launcher-Download-Fix.git
cd Plain-Craft-Launcher-Download-Fix
.\build.ps1 -Configuration Release
.\tests\run-smoke-tests.ps1
```

运行包需要 64 位 Windows。解压后请保留可执行文件旁的配置文件和“组件”目录。完整源码、许可、已知问题和测试范围都随项目公开。