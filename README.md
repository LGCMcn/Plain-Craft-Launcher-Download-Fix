# Plain Craft Launcher (PCL) · Download Fix

**第三方版本声明：** 本项目由 LGCMcn 基于 PCL 官方公开源码独立修改。PCL 官方及龙腾猫跃仍是原项目的发布者和作者；本第三方修改与原作者无关，也不代表 PCL 官方发布。

原作者：[龙腾猫跃](https://github.com/LTCatt) · [赞助原作者](https://meloong.com/afd/a/LTCat) · [PCL 官方项目](https://github.com/Meloong-Git/PCL)。本项目遵守仓库内 [LICENCE](LICENCE)，保留上游署名和赞助入口。

## 当前版本

**Download Fix v1.3.1** 基于 PCL 官方公开源码 **2.99.1.1**（官方发布于 2026 年 12 月 5 日）。第三方版本编号与上游版本编号分开。

- [GitHub 最新运行版与完整源码](https://github.com/LGCMcn/Plain-Craft-Launcher-Download-Fix/releases/latest)：运行包 `PCL.DownloadFix.Windows-x64.zip` 或 `PCL.DownloadFix.Windows-ARM64.zip`，源码包 `PCL.DownloadFix.Source.zip`。
- [NAS 备用下载](https://ug.link/lgcm/filemgr/share-download/?id=3fb99fd396a54ed0835d5300e18540ce)：为新手提供备用下载入口；NAS 由维护者手动同步，版本以 GitHub Release 为准。可用同一发行版中的 `SHA256SUMS.txt` 校验。
- [v1.3.1 发行说明](docs/releases/v1.3.1.md) · [使用说明](docs/usage.md) · [项目分析与验证](docs/analysis.md)。

## 本次更新

- **[ + ] 跟随上游更新：** 同步到 PCL 2.99.1.1，包含官方版本中的下载器、资源搜索、登录及页面修正。
- **[ + ] 保留 Mod 下载修复：** 支持 Modrinth 搜索与下载、配置化 Mod 镜像及 CurseForge 自有 API Key；下载继续校验可用的文件大小和哈希。
- **[ + ] 保留官方个性化流程：** 上游个性化页面与其原有资格判断保持原样；不修改或绕过付费授权。此前独立加入的毛玻璃开关仍默认开启。
- **[ - ] 移除第三方微软多账号管理器：** 移除 UUID 账号库、切换／移除管理窗口及其保存逻辑；官方原有的登录与令牌刷新流程继续保留。
- **[ - ] Minecraft 游戏本体下载入口保持关闭：** 不新增绕过上游限制的实现。
- **[ ? ] 已知问题：** Microsoft 登录仍要求维护者的 Client ID 获得 Minecraft Services 接入授权；CurseForge 需要申请并配置 API Key。实际账号登录、所有下载网络环境和完整游戏启动均需在用户设备上验证。

## 技术实现

| 部分 | 技术 | 说明 |
| --- | --- | --- |
| 启动器界面 | VB.NET、WPF、XAML、.NET Framework 4.8 | 沿用 PCL 公开源码和官方页面生命周期 |
| 辅助模块 | C#、MeloongCore、PCLCS | 处理网络、文件、任务与系统能力 |
| Mod 下载 | HTTPS、JSON、异步下载任务 | 依据来源元数据进行大小、SHA1 或 SHA256 校验 |
| 构建与检查 | PowerShell、MSBuild、C# SmokeTests、Python | 构建、检查、发行包生成及 SHA256 清单 |

开源不表示可以解除上游限制或绕过赞助验证。本项目与 PCL 官方没有隶属关系；镜像和第三方下载站由其运营方负责。哈希校验可核对文件完整性，不是恶意软件审计。

## 安全与源码

维护者声明：本第三方版本不会主动植入病毒、木马、挖矿程序、盗号功能或隐蔽后门。源代码公开，欢迎随时检查和复核。声明不构成对第三方文件或所有运行环境的绝对安全保证；请从发行页获取程序并核对 SHA256。

## 构建

需要 .NET SDK 9、Visual Studio .NET 桌面构建工具及 .NET Framework 4.8 Targeting Pack。

```powershell
git clone https://github.com/LGCMcn/Plain-Craft-Launcher-Download-Fix.git
cd Plain-Craft-Launcher-Download-Fix
.\build.ps1 -Configuration Release
.\tests\run-smoke-tests.ps1
```

运行包面向 64 位 Windows。解压后请保留可执行文件旁的配置文件和“组件”目录。
