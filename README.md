# EPK数据库（macOS app 版） _(EPK-media-search-open-app)_

[![standard-readme compliant](https://img.shields.io/badge/readme%20style-standard-brightgreen.svg?style=flat-square)](https://github.com/RichardLitt/standard-readme)
[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL--3.0-blue.svg)](LICENSE)
[![macOS](https://img.shields.io/badge/macOS-11%2B-lightgrey.svg)]()
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-informational.svg)]()
[![Release](https://img.shields.io/github/v/release/ZaneJin/EPK-media-search-open-app)](https://github.com/ZaneJin/EPK-media-search-open-app/releases)

macOS 桌面 app：下载即用的本地素材检索工具，搜台词、搜人物、搜画面 —— 素材不上传，全部留在本机。

这个仓库只放一样东西：给 macOS 用的 `EPK数据库.app`。
想看源码、改代码、跑命令行工具，去另一个仓库
**[EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)**（同一个程序的源码版）。

| | 这个仓库（app 版） | [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)（源码版） |
|---|---|---|
| 装法 | 下载 → 解压 → 拖进「应用程序」 | 装 Python 依赖 → 敲命令 |
| 适合谁 | 只想用的人 | 想改代码 / 在服务器上跑 / 想要命令行工具的人 |
| 里面有什么 | `EPK数据库.app` | 全部源码 + 测试 + 打包脚本 |

> **关于标题**：仓库名是 `EPK-media-search-open-app`，app 的显示名是「EPK数据库」——
> 前者是 GitHub 上的路径，后者是 Finder 里看到的名字，指同一个东西。

---

## 目录

- [背景](#背景)
- [安装](#安装)
  - [依赖](#依赖)
  - [下载](#下载)
  - [安装](#安装-1)
  - [macOS 说「无法验证开发者」怎么办](#macos-说无法验证开发者怎么办)
  - [装模型](#装模型)
    - [先选对版本](#先选对版本)
    - [怎么跑](#怎么跑)
    - [要下多少、多久](#要下多少多久)
    - [双击没反应？](#双击没反应)
- [使用](#使用)
  - [第一次用：建一个项目](#第一次用一个项目)
  - [界面速览](#界面速览)
  - [搜台词](#搜台词)
  - [看画面](#看画面)
- [数据存在哪](#数据存在哪)
- [Intel Mac 怎么办](#intel-mac-怎么办)
- [已知问题](#已知问题)
- [API](#api)
- [这个版本有什么变化](#这个版本有什么变化)
- [维护者](#维护者)
- [致谢](#致谢)
- [贡献](#贡献)
  - [自己构建这个 app](#自己构建这个-app)
- [许可](#许可)

---

## 背景

「EPK数据库」是一个本地素材检索工具：扫一遍素材文件夹，中文搜**台词**、**人物**、**画面**。
完整的说明在源码仓 [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)。

但源码版要装 Python 环境、敲命令 —— **影视制作现场的素材多半不是由程序员保管的**，
剪辑师、制片、助理拿到的是一堆硬盘，不是一个终端。

所以有了这个仓库：**只放打包好的 app**，下载、解压、拖进「应用程序」，
双击就能用。跟源码版是同一个程序，同一个界面，同一份数据。

| 你在哪 | 拿到什么 |
|---|---|
| 只用 | 这个仓库的 app —— 下载即用 |
| 要改代码 / 要命令行 / 要在服务器上跑 | [源码仓](https://github.com/ZaneJin/EPK-media-search-open) —— 全套源码 |

两个仓库的许可、模型许可完全一致（AGPL-3.0 + 各模型自己的许可）。

---

## 安装

### 依赖

**运行环境**

| 项目 | 要求 |
|---|---|
| 系统 | **macOS 11 Big Sur 或更新** |
| 芯片 | **Apple Silicon（M 系列）** —— Intel Mac 用不了，见 [Intel Mac 怎么办](#intel-mac-怎么办) |
| 磁盘 | app 约 48 MB；想用「看画面 / 搜台词 / 搜人物」再留 **15 GB**（模型约 6.7 GB） |
| 网络 | 只有装模型的时候需要 |

**功能依赖** —— 哪些功能要先装模型：

| 功能 | 要装模型吗 | 说明 |
|---|---|---|
| 搜文件名 / 搜路径 | **不用** | 装完 app 直接能用 |
| 搜台词（搜字幕） | 要 | 需要 Whisper + silero-vad |
| 看画面（画面里有什么） | 要 | 需要 SigLIP + YOLOE |
| 搜人物（画面里有谁） | 要 | 额外需要人脸模型 |

> 国内网络请用 **`install-models（CN地区）.command`**（会自动换镜像），
> 详见[装模型](#装模型)。

**「搜文件名」是唯一开箱即用的** —— 装完 app 就能用，不装任何东西。

### 下载

去 **[Releases](https://github.com/ZaneJin/EPK-media-search-open-app/releases)** 下这些文件：

| 文件 | 大小 | 什么时候要 |
|---|---|---|
| `EPK-database.app.zip` | 约 22 MB | **必须** —— 里面是 app 和两个 install-models 脚本 |
| `install-models-intl.command` | 5 KB | 可选 —— 单独一份「安装模型（非CN地区）」 |
| `install-models-cn.command` | 5 KB | 可选 —— 单独一份「安装模型（CN地区）」 |

仓库根目录里也有 `EPK-database.app.zip`，两边下哪个都行。

> **为什么 Release 上的文件名是英文的？**
> GitHub 的附件上传接口不接受中文文件名 —— 传中文会被它悄悄改名成
> `default.xxx`（percent-encoding）或直接报 422（原始 UTF-8）。
> 所以 zip 在仓库里叫 `EPK-database.app.zip`；
> 但**解压出来的东西还是中文的**：`EPK数据库.app`、
> `install-models（非CN地区）.command`、`install-models（CN地区）.command`。

### 安装

1. **解压** —— 双击 `EPK-database.app.zip`，Finder 会展开成三个东西：

   ```
   EPK数据库.app                  ← 应用程序本体
   install-models（非CN地区）.command  ← 装模型用的（先不用管，见「装模型」）
   install-models（CN地区）.command    ← 装模型用的（国内用这份）
   ```

   > 解压出来**只有这三个**，不会有 `._` 之类的垃圾文件
   > （打包时已经特意去掉了 macOS 的资源叉伴生文件）。

2. **拖进「应用程序」** —— 把 `EPK数据库.app` 拖到 Finder 左侧的「应用程序」图标上。

   > ⚠️ **别用 `cp` 命令复制 app**（如果你非要用命令行）：
   > ```bash
   > ditto "EPK数据库.app" "/Applications/EPK数据库.app"
   > ```
   > `cp` 在某些磁盘格式下会带出 AppleDouble 之类的垃圾文件，签名就废了。

3. **双击打开** —— 第一次打开 macOS 会拦一下，见下一节。

### macOS 说「无法验证开发者」怎么办

这个 app 是 **ad-hoc 签名**（没有苹果开发者账号签发的那种），
所以 Gatekeeper 会拦。**这是预期的，不是坏了。**

三种办法，挑一个：

**① 最省事：右键 → 打开**（推荐）

在「应用程序」里 **右键点 `EPK数据库.app` → 打开 → 打开**。
macOS 会弹一个「无法验证开发者」的小窗，但下面有「打开」按钮 —— 点它就行。
**只有第一次需要这样**，之后双击就能直接开。

**② 彻底去掉隔离标记**

打开「终端」，粘这一行：

```bash
xattr -dr com.apple.quarantine "/Applications/EPK数据库.app"
```

然后双击就能开。

**③ 系统设置里放行**

「系统设置 → 隐私与安全性」→ 往下翻，会看到「仍要打开」或「已阻止」的条目 → 点进去放行。

> ⚠️ **看仔细是哪一条错误**：
> - 「**无法验证开发者**」/「已损坏」→ 正常，按上面三招之一放行。
> - 「**无法打开，因为无法验证签名 / invalid signature**」→ 这才是不正常，说明文件在下载过程中坏了，重新下载一次。

### 装模型

「看画面」「搜台词」「搜人物」三个功能要用机器学习模型，得先装一遍。
**只有一个功能「搜文件名」是不用装的** —— 装完 app 就能用。

#### 先选对版本 ⚠️

解压出来的有**两个** install-models 脚本，**别用错**：

| 你的网络 | 用哪个 |
|---|---|
| **中国大陆** | `install-models（CN地区）.command` |
| 港澳台 / 海外 / 公司有代理 | `install-models（非CN地区）.command` |

**为什么分两个？** 国内直连 `huggingface.co` 和 `raw.githubusercontent.com`
是**完全不通**的（实测连接直接失败），而模型基本都在这两个地方。
用错版本的表现是：卡在下载上不动，或者下到一半断掉。

CN 版会自动用上三个镜像：

| 换掉的东西 | 换成 | 实测速度 |
|---|---|---|
| `huggingface.co` | `hf-mirror.com` | 405 KB/s（官方源：**不通**） |
| `pypi.org` | 清华源 | 672 KB/s（官方源：43 KB/s） |
| `github.com` 的文件 | `ghproxy.net` 镜像 | 直连只有 45 KB/s，慢到不可用 |

> ⚠️ 这三个镜像都是**第三方服务**，哪天挂了脚本会自动退回直连；
> 直连还不通的话，它会**明说哪个模型没装上**（不会像以前那样悄悄跳过）。

#### 怎么跑

双击对应的那个 `.command` 就行。它会：

1. 检查有没有 Python 3.12（没有的话会告诉你怎么装）；
2. 装三套独立的 Python 环境（视觉 / 语音 / 人脸）；
3. 下载模型权重。

装完的东西都在你自己的内置盘上：

```
~/Library/Application Support/MiniMedia/
├── vision_env/     ← 视觉
├── ai_env/         ← 语音
├── face_env/       ← 人脸
└── models/         ← 模型权重
```

**不用改任何配置** —— 程序默认就找这些位置。装完**把 app 退出重开一次**就生效。

#### 要下多少、多久 ⚠️

**约 6.7 GB**（不是 2.8 GB —— 那个数字是错的）。

| 模型 | 大小 | 干什么用 | 国内直连要多久 |
|---|---|---|---|
| SigLIP | 4.5 GB | 「看画面」的语义检索 | 不通（走镜像约 3 小时） |
| Whisper | 1.6 GB | 「搜台词」的语音转写 | 不通（走镜像约 65 分钟） |
| buffalo_l | 288 MB | 「搜人物」的人脸聚类 | 约 1.5 小时 |
| YOLOE + mobileclip | 332 MB | 「看画面」的目标检测 / 空镜判定 | 约 1.5 小时 |
| silero-vad | 2.2 MB | 转写时的语音切段 | 不通（走镜像 1.5 分钟） |

> ⏱ **建议整夜挂着下**。中途断了直接重跑就行 —— 已经装好的会跳过，
> 不会重下。

#### 双击没反应？

多半是下载下来丢了「可执行」权限（macOS 上很常见）。
打开「终端」，粘这一行（把文件名换成对应那个）：

```bash
# 国内
bash ~/Downloads/install-models（CN地区）.command
# 海外
bash ~/Downloads/install-models（非CN地区）.command
```

**关于人脸模型（buffalo_l）的许可**

InsightFace 的 `buffalo_l` 权重，上游声明是**仅限非商业研究用途**。
个人学习、研究、非商业项目随便用；**公司项目或商业交付，请先跟上游确认授权**，
或者在「设置 → 模型目录」里指到别的权重。

其余模型（SigLIP / YOLOE / Whisper / silero-vad）都是宽松许可，商用没问题。
完整清单见本仓的 [MODEL_LICENSES.md](MODEL_LICENSES.md)。

---

## 使用

### 第一次用：建一个项目

app 打开是个空界面，得先告诉它「你的素材在哪儿」。点顶栏的 **「+ 新建项目」**：

1. **选素材根目录** —— 你的素材文件夹（走 macOS 原生对话框）。
2. **选数据目录** —— 索引库和缩略图放哪。点「用建议位置」就是
   `<素材根目录>/.素材库`，一般不用改。
   > ⚠️ **素材在外接盘上时**：macOS 只让「你自己用对话框选过的目录」能被写入。
   > 所以第一次打开 app，如果它弹了个文件夹选择器，**选一次你的 `.素材库` 目录**，
   > 选完就一直有权限了 —— 不然 SQLite 连库都打不开，界面全是报错。
3. **填项目名** —— 默认用文件夹名，可以改。这个名字存在数据目录里，
   换电脑打开项目时能看到。
4. **等它扫完** —— 进度条在界面上。扫完就能用了。

> 扫完之后**新素材不会自动进来**。素材文件夹有变动时，点顶栏的 **「同步素材」** 增量同步一次。
> 另外，**抽帧档位（稀疏 / 适中 / 密集）是在「看画面」里点「同步素材」时才问的** —— 建项目时不问。

### 界面速览

```
顶栏    EPK数据库 │ 搜台词 │ 看画面 │ +新建项目  打开项目  同步素材
搜台词  [搜文件名][搜说过的内容]   搜索框………………        [开始转写]
看画面  [搜文件名][搜人物][搜画面内容]  搜索框………………  [检测空镜][识别人脸][算向量]
共用区  找到 N 个文件 · 当前关键词                          设置 · 筛选
```

- **两个板块**：「搜台词」找视频里**说过的话**；「看画面」找画面里**空镜/人物、有什么、有谁**。
- **设置**和**筛选**两个板块共用 —— 在一边设的条件，切到另一边照样生效。
- **搜索都是按回车**（搜索框右边没有「搜索」按钮）。
- **切板块、切搜索模式时，搜索框里的词会被清空** —— 两个模式是两个功能，不互相继承。

### 搜台词

**「搜文件名」** —— 不用装模型，装完就能用。输入关键词 → 按回车。
结果按相关度排序，一行一个文件：点缩略图直接打开，点「在访达中显示」是在访达里定位并选中它。

**「搜说过的内容」** —— 搜视频里**说出来的那句话**（「我马上就到」在哪个素材、第几秒）。
需要先点右边的 **「开始转写」**：

- 点了会先弹一个预估窗口（要转写几个视频、占多少空间、大概要跑多久），确认后才开始；
- 任务在后台跑，**进度条在搜索框正下方**，随时可以暂停 / 继续 / 取消；
- **慢**：1000 个视频大约 8 小时。丢后台跑着，别的功能照用；
- **只认中文** —— 素材里是英文的话会被转成中文谐音。

结果一行一条命中，右上角标着「第几分几秒」；**点缩略图会用 QuickTime 打开视频并跳到那句话的开头**
（准确说是上一句的开头，这样能听清整句）。

### 看画面

**先点「同步素材」** —— 它会问你要什么抽帧档位：

| 档位 | 说明 |
|---|---|
| 稀疏 | 快、省空间。**15 秒以下的片子只抽 2 帧，空镜会漏判** |
| 适中 | 默认 |
| 密集 | **要准确判空镜就用这档** |

抽帧只是用 ffmpeg 截几张图，不调用任何 AI。档位只影响下面三个任务，跟「搜台词」的缩略图无关。

**三个任务**（都在后台跑，可暂停 / 继续 / 取消；互相独立，可以一起提交）：

| 按钮 | 回答什么问题 | 跑完能得到什么 |
|---|---|---|
| **检测空镜** | 这个视频里有没有人？ | 每个视频判成「空镜」或「含人物」 |
| **识别人脸** | 画面里都有谁？ | 认出每一帧里的人脸；跑完自动弹出「新增人物」窗口 |
| **算向量** | 画面里有什么？ | 每一帧的视觉向量，之后才能「搜画面内容」 |

**三种搜法**：

- **搜文件名** —— 搜**已经检测过**的素材。搜索框下方有「范围」下拉：
  `全部` / `空镜`（没人出镜的）/ `人物`（有人出镜的），括号里是实时数字。
- **搜人物** —— 找**画面里真的有这个人**的镜头。要先跑「识别人脸」，再传几张主要演员的照片
  建人物（3～4 张起，最多 8 张）。人物可以多选，选中几个人 = 找「这些人都在画面里」的素材。
- **搜画面内容** —— 用中文描述画面（「导演在讲戏」「监视器回放」），按相似度排序。
  要先跑过「算向量」。结果标着「相似度 xx%」，点缩略图跳到命中的那一帧。

> 📖 **完整的功能说明在源码仓 README 的「使用手册」** ——
> [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open#使用手册)，
> 逐个按钮讲得比这里细。

---

## 数据存在哪

| 东西 | 位置 |
|---|---|
| 索引数据库 | `<数据目录>/mini_media.db` |
| 缩略图 | `<数据目录>/thumbs/` |
| 抽出的帧 | `<数据目录>/frames/` |
| 项目名 / 素材目录记录 | `<数据目录>/library.json` |
| 后台任务队列 | `<数据目录>/jobs.db` |
| 配置与日志 | `~/Library/Application Support/MiniMedia/` |
| 模型 | `~/Library/Application Support/MiniMedia/models/` |

**素材本身一个字节都不会被复制或修改** —— 只读，只在数据目录里写索引。

把整个数据目录拷到另一台电脑上，插上盘，「打开项目」就能接着用。

---

## Intel Mac 怎么办

这个 app 是 **Apple Silicon 专用**的（构建机是 M4，PyInstaller 不做跨架构构建）。

Intel Mac 上的两个选择：

1. **用源码版** —— [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)，
   照着 README 在自己机器上 `./build_app.sh` 打包（就在你自己机器上构建，架构自然对）。
2. **用「终端 + 浏览器」跑源码版** —— 不用打包，`./setup.sh && ./run_api.sh`，
   然后浏览器开 `http://127.0.0.1:8848`。

---

## 已知问题

诚实列几个，免得你以为是坏了：

- **app 每次启动都开一个本地服务**（127.0.0.1 上的随机端口，从 8848 往上找）。
  端口占用不是你的问题 —— 它会自己往后找。
- **macOS 第一次打开会拦一下** —— 见[放行那一节](#macos-说无法验证开发者怎么办)。
- **素材在外接盘上时，第一次打开会弹文件夹选择器** —— 选一次 `.素材库` 目录。
- **转写慢在短视频上** —— whisper 每次补齐成 30 秒窗口，6 秒的片段也按 30 秒算
  （实测约 2.2× 实时）。
- **反查命中偏宽** —— 搜「海上」会命中「上海」（中文 2-gram 倒排索引的固有代价，
  靠权重压后，不是 bug）。
- **「空镜」判定在稀疏档下不准** —— 15 秒以下的片子只抽 2 帧。要准就重跑「密集」档。
- **数据库在 exFAT 外接盘上不稳** —— SQLite 在 exFAT 上没有真正的文件锁，
  掉电 / 拔盘可能损坏库文件（开了 WAL 缓解）。重要项目建议把数据目录放内置盘。

完整清单见源码仓 README 的「已知局限」。

---

## API

app 启动时会在本机起一个 FastAPI 服务（`127.0.0.1`，端口从 8848 往上自动找），
**只监听本机**，不开对外端口。端口号可以从小程序的标题栏看到。

打开 `http://127.0.0.1:<端口>/docs` 能看到全部接口的 OpenAPI 文档，可以直接点着试。
接口清单和参数含义跟源码仓一样（88 个端点）。

---

## 这个版本有什么变化

**1.1.2（当前）** —— 修复：新版 app 里还显示旧界面（新按钮「就是没有」）：

- macOS 窗口（WKWebView）会把首页 HTML 缓存在磁盘上十几个小时，
  换了新版本 app 还是读到旧页面。现在首页禁止缓存（`Cache-Control: no-store`），
  窗口地址也带版本号（`?v=1.1.2`），不会再命中旧缓存。

**1.1.1** —— BadCase「这条不对」按钮的体验更新：

- **按钮挪到每一行结果框的右上角**，颜色跟「点开看详情」一样（灰字），
  文字右边带个 ✕；「搜人物」板块也有了。
- **点「记下来」后刷新当前结果、把那一行移除**，计数行跟着减；
  只记在当前页面里，不改检索结果。
- **弹窗的原因类别按板块区分**：搜台词 4 类（没转写 / 错模式 / 文本错了 / 其他），
  看画面 5 类（没算向量 / 错模式 / 语义没对上 / 画面没抽到帧 / 其他）。

**1.1.0** —— 检索从「能搜」推进到「能量、能归因」：

- **每一行结果旁边多了个「这条不对」按钮**：点了弹窗选一个原因类别
  （语义没对上 / 转写错字 / 没抽到帧 …），不用打字。
- **程序自己记「哪些词搜不到、每次搜多久」**（埋点）；
  命令行和接口能看到零结果率、零结果词排行。
- **评测集**：把「查询 → 应该搜到哪个素材」写成固定考卷，
  改检索前后各跑一遍，有退步会自动报出来。
  归因过的 BadCase 可以一键回流进考卷，下次改检索就不会把它改坏。

想看「装上之后多了什么、少踩什么坑」，去源码仓的
**[CHANGELOG.md](https://github.com/ZaneJin/EPK-media-search-open/blob/main/CHANGELOG.md)**；
想看「当初为什么这么设计」，去
**[docs/decisions/](https://github.com/ZaneJin/EPK-media-search-open/tree/main/docs/decisions/)**。

本仓只放**打包好的成品**和安装脚本，源码和开发记录都在源码仓。

---

## 维护者

[@ZaneJin](https://github.com/ZaneJin)

---

## 致谢

- [FastAPI](https://fastapi.tiangolo.com/) · [SQLite FTS5](https://sqlite.org/fts5.html) ·
  [PyInstaller](https://pyinstaller.org/) · [pywebview](https://pywebview.flowrl.com/)
- [SigLIP](https://huggingface.co/google/siglip-so400m-patch14-384) ·
  [YOLOE](https://docs.ultralytics.com/models/yoloe/) ·
  [Whisper](https://github.com/openai/whisper) ·
  [silero-vad](https://github.com/snakers4/silero-vad) ·
  [InsightFace](https://github.com/deepinsight/insightface)
- [standard-readme](https://github.com/RichardLitt/standard-readme) 

---

## 贡献

问题和 bug 都开 [issue](https://github.com/ZaneJin/EPK-media-search-open-app/issues)。

- **功能改动、代码修改** → 去源码仓 [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)。本仓库只放构建产物，不放源码。
- **报 bug 请附上**：「设置」面板里的版本号、macOS 版本、芯片型号。
- **发行版里不能出现的东西**：真实素材、本机绝对路径、开发者账号签名。这个仓库里的任何东西都会进到别人电脑上。
- PR 接受：欢迎，改动前先开 issue 说一下打算怎么做。

### 自己构建这个 app

```bash
./build-app.sh          # 从公开仓的干净源码构建 + 打包 + 自检
```

产出 `EPK-database.app.zip`（含 app 和两个 install-models 脚本）。

- 脚本会做 5 项自检：没有本机路径（文本 + 二进制都查）、签名有效、**打包进去的 Python 只要 macOS 11 以上**、
  可执行位在、能在全新 HOME 上起来。
- **为什么必须重新签名**：`build_app.sh` 在 PyInstaller 打包**之后**才改 `Info.plist`，
  改完没重新签名 → macOS 认为 app 被篡改（`invalid Info.plist`）。
  `build-app.sh` 补了这一步（ad-hoc 签名，不需要开发者账号）。
- **为什么必须从公开仓构建**：开发仓在 `/Volumes/` 上，代码注释里有本机路径，
  发行版里一个字都不能带。
- **为什么要单独准备一个 Python**：Homebrew 的 Python 是跟着当前 macOS 编的。
  在 macOS 27 上装 python@3.12，装出来的是从源码编的（部署目标 macOS 27），
  打进 app 就只有 macOS 27 能跑。脚本改成用 python.org 官方的
  `python-3.12.10-macos11.pkg`（部署目标 macOS 11），
  再用 `relocate_python.py` 把里面写死的绝对路径改成 `@rpath`。

---

## 许可

程序本体：[AGPL-3.0](LICENSE)（跟源码仓一致）。

**注意 AGPL-3.0 的传染性** —— 如果你把这套东西**改成自己的产品**再分发给别人，
必须公开你的修改。内部自用不触发。

模型权重各有各的许可，见[装模型](#装模型)一节和 [MODEL_LICENSES.md](MODEL_LICENSES.md)。