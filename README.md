# Ming-Store

[![CI](https://github.com/Ming-QWQ520/Ming-Store-Eazo/actions/workflows/ci.yml/badge.svg)](https://github.com/Ming-QWQ520/Ming-Store-Eazo/actions/workflows/ci.yml)
[![Release](https://github.com/Ming-QWQ520/Ming-Store-Eazo/actions/workflows/release.yml/badge.svg)](https://github.com/Ming-QWQ520/Ming-Store-Eazo/actions/workflows/release.yml)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](LICENSE)

面向中国大陆用户的 **GitHub 项目浏览器**（Android 原生应用，Flutter 3.50.1 纯原生构建，非网页套壳）。

Ming-Store 把「找到项目 → 看懂项目 → 拿到 Release 安装包 → 管理本地文件」做成一条完整的链路：浏览与搜索 GitHub 热门项目，在详情页一次性看到仓库的十二个信息模块，用 LLM 把英文内容翻成中文（原文随时可切回），通过 `https://gh-proxy.com/` 加速下载 Release 资产，后台下载带通知栏进度和 APP 内灵动岛进度，更新时校验 SHA-256 后再安装，下载下来的文件统一进入 Library 管理。

界面完全参照 **FlClash** 的设计语言：悬浮式底部导航栏 + 液态玻璃材质，提供 **关闭 / 标准 / 极致** 三档玻璃效果，可随时切换。

---

## 功能特性

- **浏览**
  - 首页信息流：近期热门、按 Star 排序、按最近推送时间排序，支持下拉刷新与分页加载。
  - 搜索：关键词 + 语言 + 最低 Star 数 + 最近推送时间 + 排序方式组合筛选。
- **项目详情（12 个模块）**
  - 仓库主（Owner）、仓库名、简介（可自动翻译为中文）、标签（Topics）、Star / Fork / Watch / Issue 统计、语言、协议、主页链接、创建与更新时间。
  - Issue 列表与详情、PR 列表与详情（含状态切换：开放 / 已关闭）。
  - Actions 运行记录与运行详情（Job / Step / 日志入口）。
  - 贡献者列表、关注者（Star / Watch / Fork 关注者）统计入口。
  - 分支列表、代码浏览（目录逐层进入、文件内容查看，带自研语法高亮）。
  - 提交列表与提交详情（含文件变更与 diff 增删统计）。
- **LLM 翻译与原文切换**
  - 默认内置 **DeepSeek** 供应商，可在设置中填入自己的 API Key；也可自行新增任意 OpenAI 兼容（Chat Completions）供应商，配置 baseUrl、模型名与密钥。
  - 项目简介、README 自动翻译为中文；README 译文**覆盖**在原文位置展示，顶部提供「译文 / 原文」切换开关，随时可看原始 Markdown。
  - 翻译时保留 Markdown 结构：代码块、行内代码、链接地址、图片地址、表格、HTML 标签等被占位符保护，翻译后校验结构一致才采用，失败时回退原文。
  - 翻译结果本地缓存，减少重复调用。
- **gh-proxy 加速**
  - Release 资产与原始文件下载默认走 `https://gh-proxy.com/`，设置中可一键开关。
- **后台下载**
  - 基于前台服务 + 通知栏进度，退出应用后继续下载；支持暂停、继续、取消、全部暂停 / 全部继续、清除已完成。
- **APP 内灵动岛**
  - 下载进行中时，APP 顶部以灵动岛样式展示当前文件、百分比、总体进度条、已完成 / 总计数量与实时速度，点击直达下载管理页；可在设置中关闭。
- **更新检测与哈希校验**
  - 详情页与 Library 均可「检查更新」，检测到新版本先弹窗确认（版本号、文件名、大小、发布时间、更新说明），确认后加入下载队列。
  - 下载完成校验 SHA-256（来自 Release 资产的 `digest` 字段或 `SHA256SUMS.txt` 校验文件），校验通过才允许安装，失败会明确提示。
- **Library 管理**
  - 已下载文件按仓库分组，展示版本、大小、下载时间、SHA-256 摘要；支持安装 / 打开、删除单个文件、删除整个仓库的本地记录。
- **UI 与液态玻璃**
  - FlClash 风格：悬浮式液态玻璃底部导航栏（首页 / 搜索 / 下载 / Library / 设置）+ 全页面统一卡片、分段按钮、圆角与动效。
  - 三档玻璃效果：`关闭`（实色悬浮栏）、`标准`（整层雾面玻璃，blur ≈ 15.6dp，无色散）、`极致`（72% 雾面 + 28% 清晰底图混合，边缘色散与折射增强）。
  - 支持浅色 / 深色 / 跟随系统主题。

---

## 截图

> 截图待补：Release 构建产物安装后可在真机截取下列页面，放到 `docs/screenshots/` 并在此处替换占位。

| 页面 | 占位 |
| --- | --- |
| 首页信息流（标准玻璃） | `docs/screenshots/feed.png` |
| 项目详情 · README 译文 | `docs/screenshots/detail-readme.png` |
| 下载管理 + 灵动岛 | `docs/screenshots/downloads-island.png` |
| Library 管理 | `docs/screenshots/library.png` |
| 设置 · 液态玻璃档位 | `docs/screenshots/settings-glass.png` |

---

## 技术栈与架构

- **框架**：Flutter 3.50.1 / Dart 3.x，仅 Android（`com.ming.store`）。
- **路由**：`go_router`，`StatefulShellRoute.indexedStack` 承载 5 个底部 Tab 的独立导航栈，详情类页面为根导航栈上的语义化路径（`/repo/:owner/:repo/issues/:number` 等），并带路由守卫拦截空参数与非法 owner/repo。
- **状态管理**：`Riverpod`（`flutter_riverpod` + `riverpod_annotation` + `riverpod_generator` 代码生成），Provider 按「数据源 → Repository → Controller → UI」分层，控制器采用 `AsyncNotifier` / `Notifier`。
- **架构**：Clean Architecture + MVVM
  - `lib/core/domain`：纯 Dart 实体（`RepoSummary`、`RepoDetail`、`IssueSummary`、`ReleaseInfo`、`DownloadRecord`…）与仓库接口。
  - `lib/core/data`：`GitHubRepositoryImpl`（Dio 请求 GitHub REST API，分页与错误统一处理）、`LibraryRepositoryImpl`（sqflite）。
  - `lib/core/network`：`GitHubClient`（鉴权、限流错误映射）、`GhProxy`（`gh-proxy.com` 加速）。
  - `lib/core/translation`：`ChatCompletionClient`（OpenAI 兼容 Chat Completions）、`TranslationService`（缓存、去重、结构校验）、`markdown_protection`（Markdown 占位符保护）。
  - `lib/core/download`：`DownloadBackend` 抽象 + `background_downloader` 实现、`DownloadController`（任务队列 / 聚合统计）、`HashVerifier`、`UpdateService`。
  - `lib/core/providers`：全局 Provider、设置持久化（`shared_preferences`）。
  - `lib/app`：应用壳、主题、液态玻璃规格（`LiquidGlassSpec`）、路由表与守卫。
  - `lib/features/*`：按页面组织的 ViewModel（Controller）+ View。
  - `lib/shared`：公共组件（仓库卡片、Markdown 渲染、语法高亮、头像、导航栏）与纯函数工具（格式化等）。
- **下载**：`background_downloader`（Android 前台服务 + 通知栏进度），下载请求走 gh-proxy 加速地址。
- **校验**：`crypto` 计算 SHA-256。
- **依赖**：`dio`、`sqflite`、`shared_preferences`、`path_provider`、`flutter_markdown_plus`、`url_launcher`、`open_filex`。

---

## 安装与构建

> **所有构建与验证都在 GitHub Actions 中完成，本地不执行任何编译命令。**

- 推送到 `main` 或发起 PR 会自动触发 `ci.yml`：拉依赖 → 代码生成 → `flutter analyze`（零 error、零 warning）→ `flutter test` 全量单测与 Widget 测试 → 构建 debug APK。
- 需要安装包时，在 Actions 页面手动触发 `release.yml`（`workflow_dispatch`）：构建 release APK、生成 SHA-256、上传构建产物；勾选发布选项时会创建对应的 GitHub Release 并附带 APK 与校验文件。
- 真机安装：下载 Actions 产物中的 APK（或 Release 附件）直接安装，首次安装需允许「安装未知来源应用」。

---

## 使用指南

### 1. LLM 供应商配置（DeepSeek 默认）

1. 打开 `设置 → 翻译供应商`。
2. 默认已有 **DeepSeek** 条目，点击进入填写 API Key（在 DeepSeek 开放平台申请）并保存。
3. 返回后该供应商会显示为「可用」，此时开启 `自动翻译项目描述与 README` 即可翻译项目简介与 README。

### 2. 添加其他供应商

1. `设置 → 翻译供应商 → 右上角 +`。
2. 填写名称、Base URL（OpenAI 兼容地址，如 `https://api.openai.com/v1`）、模型名（如 `gpt-4o-mini`）与 API Key。
3. 保存后点击条目设为当前供应商。

### 3. gh-proxy 开关

`设置 → 使用 gh-proxy 加速`。开启后 Release 资产与原始文件下载地址会改写为 `https://gh-proxy.com/<原始地址>`，开关状态持久保存。

### 4. 液态玻璃档位切换

`设置 → 液态玻璃` 中选择：

- **关闭**：导航栏退化为普通实色悬浮栏，无模糊，性能最好。
- **标准**：整层雾面玻璃，blur ≈ 15.6dp，无色散。
- **极致**：72% 雾面 + 28% 清晰底图混合，边缘色散与折射增强，最接近 FlClash 观感。

页面内提供实时预览，可边看边切。

### 5. 灵动岛开关

`设置 → 下载灵动岛`。开启时下载进行中会在 APP 顶部显示灵动岛（文件名、百分比、总进度、已完成 / 总计、速度），点击进入下载管理页；关闭后仅保留通知栏进度。

### 6. README 原文 / 译文切换

项目详情页的 README 区域顶部有「译文 / 原文」分段按钮：

- 已配置可用供应商时默认展示译文，按钮切回「原文」即看原始内容，再切回「译文」使用缓存，不重复请求。
- 未配置供应商或翻译失败时，显示原文并提示「未配置翻译供应商，显示原文」。

### 7. 详情页模块说明

| 模块 | 说明 |
| --- | --- |
| 概要 | 仓库主、仓库名、简介（可译）、标签、统计、语言、协议、主页、时间信息 |
| README | Markdown 渲染，支持译文覆盖与原文切换 |
| 议题 | Issue 列表（开放 / 已关闭切换）与详情：正文、标签、评论 |
| PR | Pull Request 列表与详情：状态、分支、变更文件 |
| Actions | 工作流运行记录与运行详情（Job / Step） |
| 贡献者 | 贡献者头像、用户名、贡献数 |
| 关注者 | Star / Watch / Fork 统计（Stargazers、Watchers、Forks） |
| 分支 | 分支列表（含保护标记），可切换查看代码 |
| 代码 | 目录逐层浏览、文件内容查看（语法高亮） |
| 提交 | 提交列表与提交详情（文件变更、增删行数） |
| 下载 | 底部常驻「下载最新 Release / 检查更新」按钮 |
| 搜索/返回 | 顶部返回与仓库主页外链 |

### 8. 更新流程说明

1. 在详情页底部或 Library 中点击「检查更新」。
2. 应用请求 GitHub 最新 Release，若比本地版本新则弹出确认框（版本号、当前本地版本、文件名、大小、发布时间、更新说明）。
3. 确认后加入下载队列，后台下载并展示通知栏 / 灵动岛进度。
4. 下载完成后计算 SHA-256，与 Release 资产 `digest` 或 `SHA256SUMS.txt` 比对，一致才标记可安装。
5. 点击「安装」调起系统安装器。

---

## gh-proxy 加速说明

Ming-Store 的下载加速依赖 [gh-proxy 文档](https://gh-proxy.com/docs/github-accelerator) 所描述的 GitHub 加速服务：把 GitHub 原始链接拼接在 `https://gh-proxy.com/` 之后即可经由其节点获取文件。本项目仅对 Release 资产与 `raw` 文件等**下载类**链接做改写，不改写 API 请求；开关关闭时全部直连 GitHub。加速服务的可用性与带宽由第三方提供，若遇到失败可在设置中关闭后重试。

---

## CI 说明

| 工作流 | 触发方式 | 内容 |
| --- | --- | --- |
| `.github/workflows/ci.yml` | **自动**：push / PR 到 `main`，也可手动 | `flutter pub get` → `build_runner` 代码生成 → `flutter analyze --no-fatal-infos` → `flutter test` → `flutter build apk --debug` |
| `.github/workflows/release.yml` | **手动**：`workflow_dispatch` | 构建 release APK、输出 SHA-256 校验值、上传产物；可选创建 GitHub Release 并附带 APK 与校验文件 |

---

## 开源协议

本项目以 **GPL-3.0**（GNU General Public License v3.0）协议开源，完整协议文本见根目录 [`LICENSE`](LICENSE)。

---

## 致谢

- 参考并致敬 **komi-store**：项目浏览与下载管理的功能思路。
- 致敬 **FlClash**：界面风格与液态玻璃视觉体系（本项目的导航栏与玻璃材质规格以其为参照）。
- 感谢 GitHub REST API 与社区开源依赖。
