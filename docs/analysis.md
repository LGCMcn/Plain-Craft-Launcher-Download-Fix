# 项目分析与验证

记录日期：2026-12-07（Asia/Shanghai）。

## v1.3.0 更新记录

本版基于 PCL 官方公开源码 2.99.1.1（2026-12-05 发布），第三方产品名为 `Plain Craft Launcher (PCL) · Download Fix`。

- [ + ] 同步官方公开源码中的上游修正，并保留 Modrinth／CurseForge 搜索及 Mod 下载校验。
- [ + ] 保留上游个性化页面和资格判断；第三方毛玻璃外观开关默认开启。
- [ - ] 移除此前单独加入的微软多账号管理器、UUID 账号库和切换／移除逻辑；保留上游原有登录与令牌刷新。
- [ - ] Minecraft 游戏本体下载入口保持关闭，不实现绕过。
- [ ? ] 真实 Microsoft 登录取决于 Client ID 的 Minecraft Services 授权；CurseForge 需要有效 Key。网络覆盖、真实登录和完整游戏启动需在目标设备验证。

本版基于官方公开源码完整更新；不使用付费快照文件或授权绕过实现。历史章节保留较早版本的分析，引用旧版本特性的内容不代表本版仍包含这些功能。

## 来源与版本

- 官方仓库：<https://github.com/Meloong-Git/PCL>
- 官方发行：2.99.1.1
- 第三方源码：<https://github.com/LGCMcn/Plain-Craft-Launcher-Download-Fix>

## 架构

主程序为 VB.NET + WPF，目标 .NET Framework 4.8。`PCLCS` 使用 C#，包含 Minecraft 模型、Java 与资源相关能力；`MeloongCore` 提供任务、文件、路径、日志和 WPF 基础组件。主程序集通过资源嵌入依赖库，程序启动时解析加载。

### Mod 下载调用链

1. `Pages/PageDownload/Resource/PageResource` 提供 Mod、版本、加载器和资源来源筛选。
2. `Modules/Resource/ResourceSearcher.vb` 调用 Modrinth 与 CurseForge 对应搜索接口并发查询、合并去重。
3. `Modules/Resource/ResourceProject.vb` 解析项目元数据；`ResourceVersion.vb` 解析版本、文件地址、大小、SHA1／MD5 及依赖信息。
4. `Modules/Minecraft/ModDownload.vb` 处理 Mod 接口地址、镜像、重试；`ModNet.vb` 承担实际下载和校验任务。

没有 CurseForge Key 时不保证其独占内容可获取。Minecraft 本体下载继续遵循上游关闭状态。

### 登录与个性化边界

微软登录代码保留 OAuth 设备授权、Xbox Live／XSTS／Minecraft Services 流程及 HTTPS 验证。上游原有登录页面及账号保存行为保留；本版移除了额外的跨账号 UUID 管理器。个性化页面采用上游公开源码和原有授权判断，不修改赞助资格，不绕过授权。

### 复核范围

自动检查覆盖 Release 构建、Mod 下载来源与校验、登录协议边界、配置密钥隔离、个性化页面及授权接口。自动测试不会替代目标电脑上的真实 Microsoft 登录、CurseForge Key 验证、完整游戏启动或多种显卡／系统环境测试。
