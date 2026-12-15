# EPK数据库（macOS app 版）

**下载下来就是 app —— 不用装 Python，不用敲命令。**

这个仓库只放一样东西：给 macOS 用的 `EPK数据库.app`。
想看源码、改代码、跑命令行工具，去另一个仓库
**[EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)**（同一个程序的源码版）。

| | 这个仓库（app 版） | [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)（源码版） |
|---|---|---|
| 装法 | 下载 → 解压 → 拖进「应用程序」 | 装 Python 依赖 → 敲命令 |
| 适合谁 | 只想用的人 | 想改代码 / 在服务器上跑 / 想要命令行工具的人 |
| 里面有什么 | `EPK数据库.app` | 全部源码 + 测试 + 打包脚本 |

---

## 一、系统要求

| 项目 | 要求 |
|---|---|
| 系统 | **macOS 11 Big Sur 或更新** |
| 芯片 | **Apple Silicon（M 系列）** —— Intel Mac 用不了，见文末 |
| 磁盘 | app 约 85 MB；想用「看画面 / 搜台词 / 搜人物」还要另外 10 GB |
| 网络 | 只有装模型和查在线资源时需要 |

---

## 二、下载

去 **[Releases](https://github.com/ZaneJin/EPK-media-search-open-app/releases)** 下这两个文件：

| 文件 | 大小 | 什么时候要 |
|---|---|---|
| `EPK-database.app.zip` | 约 22 MB | **必须** —— 里面是 app 和「安装模型.command」 |
| `install-models.command` | 5 KB | 可选 —— 单独一份「安装模型.command」，不想下整个 zip 时用 |

仓库根目录里也有 `EPK-database.app.zip`，两边下哪个都行。

> **为什么 Release 上的文件名是英文的？**
> GitHub 的附件上传接口不接受中文文件名 —— 传中文会被它悄悄改名成
> `default.xxx`（percent-encoding）或直接报 422（原始 UTF-8）。
> 所以 zip 在仓库里叫 `EPK-database.app.zip`；
> 但**解压出来的东西还是中文的**：`EPK数据库.app` 和 `安装模型.command`。

---

## 三、安装（3 步）

1. **解压** —— 双击 `EPK-database.app.zip`，Finder 会展开成两个东西：

   ```
   EPK数据库.app          ← 应用程序本体
   安装模型.command        ← 给「看画面 / 搜台词 / 搜人物」装依赖用的（先不用管）
   ```

2. **拖进「应用程序」** —— 把 `EPK数据库.app` 拖到 Finder 左侧的「应用程序」图标上。

   > ⚠️ **别用 `cp` 命令复制 app**（如果你非要用命令行）：
   > ```bash
   > ditto "EPK数据库.app" "/Applications/EPK数据库.app"
   > ```
   > `cp` 在某些磁盘格式下会带出 AppleDouble 之类的垃圾文件，签名就废了。

3. **双击打开** —— 第一次打开 macOS 会拦一下，见下一节。

---

## 四、macOS 说「无法验证开发者」怎么办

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
> - 「**无法打开，因为无法验证签名 / invalid signature**」→ 这才是不正常，说明文件在下載过程中坏了，重新下载一次。

---

## 五、第一次用：建一个项目

app 打开是个空界面，得先告诉它「你的素材在哪儿」。点顶栏的 **「+ 新建项目」**：

1. **选素材根目录** —— 你的素材文件夹（走 macOS 原生对话框）。
2. **选数据目录** —— 索引库和缩略图放哪。点「用建议位置」就是
   `<素材根目录>/.素材库`，一般不用改。
   > ⚠️ **素材在外接盘上时**：macOS 只让「你自己用对话框选过的目录」能被写入。
   > 所以第一次打开 app，如果它弹了个文件夹选择器，**选一次你的 `.素材库` 目录**，
   > 选完就一直有权限了 —— 不然 SQLite 连库都打不开，界面全是报错。
3. **扫描档位** —— 一般选「密集」（抽帧多、搜画面准）。素材特别多可以选「稀疏」快一点。
4. 等它扫完（进度条在界面上）。

扫完就能用了。

### 各功能要不要先装模型

| 功能 | 要装模型吗 | 说明 |
|---|---|---|
| 搜文件名 / 搜路径 | **不用** | 装完 app 直接能用 |
| 搜台词（搜字幕） | 要 | 需要 Whisper + silero-vad |
| 看画面（画面里有什么） | 要 | 需要 SigLIP + YOLOE |
| 搜人物（画面里有谁） | 要 | 额外需要人脸模型 |

**「搜文件名」是唯一开箱即用的** —— 装完 app 就能用，不装任何东西。

---

## 六、装模型（看画面 / 搜台词 / 搜人物）

解压出来的 **`安装模型.command`**，双击就行。
（单独从 Release 下的话，文件名叫 `install-models.command`，是同一个东西。）

它会：

1. 检查有没有 Python 3.12（没有的话会告诉你怎么装）；
2. 装三套独立的 Python 环境（视觉 / 语音 / 人脸）；
3. 下载模型权重（约 2.8 GB）。

装完的东西都在你自己的内置盘上：

```
~/Library/Application Support/MiniMedia/
├── vision_env/     ← 视觉
├── ai_env/         ← 语音
├── face_env/       ← 人脸
└── models/         ← 模型权重
```

**不用改任何配置** —— 程序默认就找这些位置。装完**把 app 退出重开一次**就生效。

### 双击没反应？

多半是下载下来丢了「可执行」权限（macOS 上很常见）。
打开「终端」，粘这一行：

```bash
bash ~/Downloads/安装模型.command
```

### 关于人脸模型（buffalo_l）的许可

InsightFace 的 `buffalo_l` 权重，上游声明是**仅限非商业研究用途**。
个人学习、研究、非商业项目随便用；**公司项目或商业交付，请先跟上游确认授权**，
或者在「设置 → 模型目录」里指到别的权重。

其余模型（SigLIP / YOLOE / Whisper / silero-vad）都是宽松许可，商用没问题。
完整清单见本仓的 [MODEL_LICENSES.md](MODEL_LICENSES.md)。

---

## 七、数据存在哪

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

## 八、Intel Mac（老款）怎么办

这个 app 是 **Apple Silicon 专用**的（构建机是 M4，PyInstaller 不做跨架构构建）。

Intel Mac 上的两个选择：

1. **用源码版** —— [EPK-media-search-open](https://github.com/ZaneJin/EPK-media-search-open)，
   照着 README 在自己机器上 `./build_app.sh` 打包（就在你自己机器上构建，架构自然对）。
2. **用「终端 + 浏览器」跑源码版** —— 不用打包，`./setup.sh && ./run_api.sh`，
   然后浏览器开 `http://127.0.0.1:8848`。

---

## 九、已知问题

诚实列几个，免得你以为是坏了：

- **app 每次启动都开一个本地服务**（127.0.0.1 上的随机端口，从 8848 往上找）。
  端口占用不是你的问题 —— 它会自己往后找。
- **macOS 第一次打开会拦一下** —— 见第四节。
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

## 十、自己构建这个 app

```bash
./build-app.sh          # 从公开仓的干净源码构建 + 打包 + 自检
```

产出 `EPK-database.app.zip`（含 app 和「安装模型.command」）。

- 脚本会做 5 项自检：没有本机路径、签名有效、**打包进去的 Python 只要 macOS 11 以上**、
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

程序本体：[AGPL-3.0](https://github.com/ZaneJin/EPK-media-search-open/blob/main/LICENSE)（跟源码仓一致）。

**注意 AGPL-3.0 的传染性** —— 如果你把这套东西**改成自己的产品**再分发给别人，
必须公开你的修改。内部自用不触发。

模型权重各有各的许可，见第六节和源码仓的 MODEL_LICENSES.md。

---

## 致谢

- [FastAPI](https://fastapi.tiangolo.com/) · [SQLite FTS5](https://sqlite.org/fts5.html) ·
  [PyInstaller](https://pyinstaller.org/) · [pywebview](https://pywebview.flowrl.com/)
- [SigLIP](https://huggingface.co/google/siglip-so400m-patch14-384) ·
  [YOLOE](https://docs.ultralytics.com/models/yoloe/) ·
  [Whisper](https://github.com/openai/whisper) ·
  [silero-vad](https://github.com/snakers4/silero-vad) ·
  [InsightFace](https://github.com/deepinsight/insightface)

---

## 维护者

[@ZaneJin](https://github.com/ZaneJin)
