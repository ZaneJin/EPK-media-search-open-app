#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""建 Release + 传附件（本机没有 gh CLI，走 API）。

⚠️ 踩过的坑：
  1. GitHub 的附件上传接口**不接受中文文件名** ——
     percent-encoding → 它悄悄改名成 default.xxx；
     原始 UTF-8 → 422。所以附件名一律用 ASCII。
  2. 25 MB 的附件用 urllib 传会被**对端直接断开**
     （RemoteDisconnected）。改用 curl。
  3. 上传 URL 的模板是 …/assets{?name,label}，光把 {} 截掉会 POST 到
     一个没有文件名的地址 → 400。得自己拼 ?name=。
"""
import hashlib
import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

REPO = "ZaneJin/EPK-media-search-open-app"
TAG = "v1.1.9"
API = f"https://api.github.com/repos/{REPO}"
ZIP = "EPK-database.app.zip"

TOKEN = subprocess.run(
    ["security", "find-internet-password", "-s", "github.com",
     "-a", "x-access-token", "-w"],
    capture_output=True, text=True).stdout.strip()
if not TOKEN:
    sys.exit("拿不到 token")


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for blk in iter(lambda: fh.read(1 << 20), b""):
            h.update(blk)
    return h.hexdigest()


def api(method, url, data=None):
    hdr = {
        "Authorization": f"Bearer {TOKEN}",
        "Accept": "application/vnd.github+json",
        "User-Agent": "epk-release",
    }
    body = json.dumps(data).encode() if data is not None else None
    if body is not None:
        hdr["Content-Type"] = "application/json"
    r = urllib.request.Request(url, data=body, headers=hdr, method=method)
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    try:
        with opener.open(r, timeout=120) as resp:
            return resp.status, json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        print(e.status, e.read().decode()[:800], file=sys.stderr)
        raise


def curl_upload(url, path, name):
    url = f"{url}?name={urllib.parse.quote(name)}"
    cmd = ["curl", "-sS", "--fail-with-body", "--http1.1", "--retry", "4",
           "--retry-all-errors", "--retry-delay", "3",
           "-X", "POST",
           "-H", f"Authorization: Bearer {TOKEN}",
           "-H", "Content-Type: application/octet-stream",
           "--data-binary", f"@{path}", url]
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        print(p.stdout[:800], p.stderr[:800], file=sys.stderr)
        raise SystemExit(f"上传 {name} 失败")
    return json.loads(p.stdout)


SHA = sha256_of(ZIP)
MB = os.path.getsize(ZIP) // 1024 // 1024
print(f"{ZIP}  {MB} MB  sha256 = {SHA}")

NOTES = """## EPK数据库 1.1.9（macOS app 版）

**下载下来就是 app —— 不用装 Python，不用敲命令。**

| 文件 | 说明 |
|---|---|
| `EPK-database.app.zip`（约 {MB} MB） | 解压得到 `EPK数据库.app` 和两个 install-models 脚本 |
| `install-models-intl.command` | 单独一份「install-models（非CN地区）.command」 |
| `install-models-cn.command` | 单独一份「install-models（CN地区）.command」 |

### 1.1.9 改了什么

- **源码里的一句示例台词换成了通用词**：那句话是从真实素材的转写结果里拿的，
  用在代码注释、文档示例和转写相关测试里。现在换成同类的通用词 ——
  **功能一行没变**（简繁转换、2-gram 切词、AND 语义、短语匹配的行为完全一样），
  只是不再带着公司素材的原文。
- 本次发布**没有任何功能改动**，可以直接从 1.1.8 升上来。

### 1.1.8 修了什么

- **页面重载后，正在跑的任务「不见了」**：macOS 内存压力大的时候，
  窗口里的网页渲染进程会被系统杀掉，页面**自动重新加载** ——
  后台的任务还在跑，但进度条直接消失，按钮回到「能再点一次」的样子。
  用户看着像任务死了，说不定又点出一个新任务（两个任务抢同一个库）。
  现在页面一加载就把**正在跑**的任务整套接回去：进度条、进度文字、
  「暂停 / 取消」按钮、任务按钮的禁用状态。任务跑完之后照样收尾。
- **打包版 app 里「看画面 → 检测空镜」整批失败**（报「装不上 clip 兼容层」）：
  打包时漏了 `_vendor/` 目录。现在一起打进 app。
- **「新增人物」传完照片不用再点一次「创建并归类」**：名字填好、照片选好，
  选完最后一张就直接上传并归类。
- **删参考照片时，正在加载的那张缩略图偶尔会裂掉**：
  服务端发图片的顺序有缝 —— 先记下文件大小、再发响应头、**之后**才开文件；
  这中间用户把照片删了，头已经发出去了、正文却是 0 字节。
  现在改成**先把文件打开再记大小**：文件被删了也已经打开的句柄照样能读完，
  图片一定是完整的。缩略图那个接口也一样修了。

### 1.1.8 改了什么

- **「看画面」三个任务的进度文字改成跟进度条同一个口径**：
  「本轮已检测 N / M 个视频 · 还剩 Z 个没检测 ·（空镜 X 个 · 含人物 Y 个）」——
  括号里是**这次新检测出来的**数。以前写的是项目累计，
  整项目重跑时显示「248 / 248」看着像已经做完了。
- **进度文字不再被截断**：进度条拉满标题和文字之间的空间，
  统计文字按内容宽度贴着右边的「暂停」按钮放，放不下就换行。

### 1.1.7 修了什么

- **打包版 app 里「新增人物」上传照片、「识别人脸」全部失败**：
  报错 `No module named 'faces'`。打包时只把人脸 worker 脚本本身放进了 app，
  漏了它要 import 的 `faces.py` 和 `vectors.py`。现在一起打进 app。
  （「新增人物」传照片、「看画面 → 识别人脸」都恢复了。）

### 1.1.6 修了什么

- **「搜人物」的搜索现在会写进使用统计（埋点）**：点人名搜索时以前统计里拿不到
  查询词，「搜人物」的搜索一条都没记进事件流。现在会按人名记（「其他」视图记「其他」、
  旧簇记簇号）——「搜人物」的搜索次数、零结果、BadCase 入口都能看见了。

### 1.1.5 修了什么

- **从「搜人物」切到「搜画面内容 / 搜文件名」时，「多选」工具条不再残留**：
  在「其他」/ 簇内视图（或开了「多选」）切到别的模式后，
  「多选 / 想把这个簇里的几个素材归给同一个人？ / 返回」那条工具条会收起，
  人物视图状态和勾选也一起重置；再切回「搜人物」也不会残留。

### 1.1.4 改了什么

- **「搜台词 → 搜说过的内容」结果按素材顺序分组**：
  原来按相关度排，同一个素材的几句会被别的素材隔开。现在按素材的原始顺序
  （库里扫描/文件夹顺序）排，同一个素材命中的句子按时间先后连着列完再进下一个素材。
- **「搜台词」里的「这条不对 ✕」记完不再把那行删掉**：
  提交后照常刷新结果，但这一行保留、计数不变（后续要加「用户提交正确转写
  替换模型转写」）。看画面板块（搜文件名 / 搜画面内容 / 搜人物）仍按以前一样记完移除。

### 1.1.3 改了什么

- **记完「这条不对 ✕」刷新结果时不再弹搜索历史下拉**：
  「看画面 → 搜画面内容」刷新结果时会把焦点放回搜索框，
  输入框一获得焦点就把「最近搜过 / 常用」下拉展开盖在结果上。
  现在记完 BadCase 的刷新不抢焦点，提交成功后也先收起历史下拉；
  输入框里原来的搜索词照常保留。

### 1.1.2 修了什么

- **新版 app 里还显示旧界面（新按钮「就是没有」）**：macOS 窗口用的 WebKit
  会把首页 HTML 缓存在磁盘上十几个小时，换了新版本 app 还是读到旧页面。
  现在首页响应禁止缓存（`Cache-Control: no-store`），窗口地址也带版本号
  （`?v=1.1.3`），不会再命中旧缓存。

### 1.1.1 改了什么

- **「这条不对」按钮挪到每一行结果框的右上角**：改成跟「点开看详情」一样的灰字，
  文字右边带个 ✕，不再挤在「在访达中显示」旁边。
- **「搜人物」也能记 BadCase 了**（按人物搜 / 簇内 / 「其他」三种视图都有）。
- **点完「记下来」会刷新当前结果并移除那一行**，计数行跟着减 1；
  只记在当前页面里（刷新浏览器恢复），不改检索结果。
- **弹窗的原因类别按板块区分**：
  - 搜台词：素材没进库 / 没转写、在错的模式里搜了、文本层面错了、其他
  - 看画面：素材没进库 / 没算向量、在错的模式里搜了、语义没对上、
    关键画面没被抽到帧、其他
- 打包签名前先清掉 `.app` 里的 `._*` 垃圾文件，签名不会再因此失效。

### 三步装好

1. 双击 `EPK-database.app.zip` 解压
2. 把 `EPK数据库.app` 拖进「应用程序」
3. 双击打开

### 国内用户注意 ⚠️

解压出来有两个模型安装脚本，**别用错**：

| 你的网络 | 双击哪个 |
|---|---|
| **中国大陆** | `install-models（CN地区）.command` |
| 港澳台 / 海外 / 有代理 | `install-models（非CN地区）.command` |

国内直连 `huggingface.co` 和 `raw.githubusercontent.com` 是完全不通的（实测连接直接失败），
CN 版会自动换镜像（hf-mirror / 清华源 / ghproxy）。

### macOS 拦了一下？

这个 app 是 ad-hoc 签名的，Gatekeeper 会拦 —— **这是预期的**。
最省事的解法：**右键点 app → 打开 → 打开**（只有第一次需要）。
或者终端里跑：`xattr -dr com.apple.quarantine "/Applications/EPK数据库.app"`

### 哪些功能不用装东西

- **搜文件名 / 搜路径** —— 装完就能用
- **搜台词 / 看画面 / 搜人物** —— 要先跑一次 install-models（**国内用 CN 那份**，约 6.7 GB）

装完不用改配置，程序默认就找 `~/Library/Application Support/MiniMedia/`。
装完**把 app 退出重开一次**就生效。

### 系统要求

macOS 11 Big Sur 或更新，**Apple Silicon（M 系列）**。Intel Mac 请用
[源码仓](https://github.com/ZaneJin/EPK-media-search-open)自己打包。

### 校验

```
EPK-database.app.zip
sha256  {SHA}
```

### 许可

程序本体 AGPL-3.0（跟源码仓一致）。模型权重各有各的许可 ——
**InsightFace buffalo_l 上游声明仅限非商业研究用途，商用要另行授权**，
其余（SigLIP / YOLOE / Whisper / silero-vad）商用没问题。
完整清单见仓库里的 MODEL_LICENSES.md。
""".replace("{MB}", str(MB)).replace("{SHA}", SHA)

# 1. 同名的 release 先删掉重发
try:
    st, rel = api("GET", f"{API}/releases/tags/{TAG}")
    print(f"删掉旧 release id={rel['id']}")
    api("DELETE", f"{API}/releases/{rel['id']}")
except urllib.error.HTTPError as e:
    if e.code != 404:
        raise

# 2. 建 release
st, rel = api("POST", f"{API}/releases", {
    "tag_name": TAG,
    "target_commitish": "main",
    "name": "EPK数据库 1.1.9（macOS app 版）",
    "body": NOTES,
    "draft": False,
    "prerelease": False,
})
print(f"release 建好了：{rel['html_url']}  id={rel['id']}")
upload_url = rel["upload_url"].split("{")[0]

# 3. 传附件（名字必须是 ASCII）
for path, name in [
    (ZIP, ZIP),
    ("install-models（非CN地区）.command", "install-models-intl.command"),
    ("install-models（CN地区）.command", "install-models-cn.command"),
]:
    print(f"上传 {name}（{os.path.getsize(path)} 字节）…")
    out = curl_upload(upload_url, path, name)
    print(f"  → {out.get('name')}  {out.get('size')} 字节")
    print(f"    {out.get('browser_download_url')}")

print("\n完成 ✅")
