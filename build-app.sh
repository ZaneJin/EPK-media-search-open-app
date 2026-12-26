#!/usr/bin/env bash
# EPK数据库 —— 构建 macOS 发行版（EPK-database.app.zip）。
#
# 用法：
#     ./build-app.sh                  # 构建 + 打包 + 自检
#     ./build-app.sh --check-only     # 只自检已有的 zip（不重新构建）
#     ./build-app.sh --no-launch      # 自检时跳过「全新机器启动一次」
#     SRC_REF=v1.0.0 ./build-app.sh   # 构建别的版本（默认最近的 tag）
#     SRC_DIR=/path/to/src ./build-app.sh   # 从本地源码目录构建（不给源码的人用这个）
#
# 产出：仓库根的 EPK-database.app.zip（app + 两个 install-models 脚本）
#
# ⚠️ **为什么一定要从「干净副本」构建，不能从开发目录构建** ——
#    开发目录在 /Volumes/ 上，代码注释里有本机路径（/Users/<用户名>/…）。
#    发行版里**一个字都不能带**，所以这里用的是一份干净的副本。
#    两种拿法：
#      · SRC_REPO=...  从 git 仓库 clone（维护者用；公开/私有仓都行）
#      · SRC_DIR=...   直接用本地已有的干净源码目录（拿到源码的人用）
#
# ⚠️ **为什么构建完要重新签名** ——
#    build_app.sh 在 PyInstaller 打包**之后**用 PlistBuddy 改 Info.plist
#    （版本号、权限说明），**改完没有重新签名** →
#    签名和 plist 对不上，macOS 会认为这个 app 被篡改过：
#        $ spctl -a -vvv EPK数据库.app
#        ... invalid Info.plist (plist or signature have been modified)
#    重新做一次 ad-hoc 签名就好（不需要开发者账号）。
#
# ⚠️ **bash 的坑**：`$VAR` 后面紧跟中文时，bash 会把多字节字符当成
#    变量名的一部分（`$CODE（` 会去找一个叫 `CODE（` 的变量）→
#    一律写 `${VAR}`。
set -euo pipefail
cd "$(dirname "$0")"
REPO_DIR="$(pwd -P)"   # ⚠️ 第 2 步会 cd 到别处 —— 先记住自己在哪

SRC_REPO="${SRC_REPO:-https://github.com/ZaneJin/EPK-media-search-open.git}"
SRC_REF="${SRC_REF:-v1.1.8}"
SRC_DIR="${SRC_DIR:-}"
OUT_ZIP="$PWD/EPK-database.app.zip"
DO_LAUNCH=1
CHECK_ONLY=0

for arg in "$@"; do
  case "$arg" in
    --no-launch)  DO_LAUNCH=0 ;;
    --check-only) CHECK_ONLY=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "不认识的参数：${arg}（用 --help 看用法）"; exit 1 ;;
  esac
done

say()  { printf '\n\033[1m%s\033[0m\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '\033[33m  ⚠️  %s\033[0m\n' "$*"; }
die()  { printf '\033[31m❌ %s\033[0m\n' "$*" >&2; exit 1; }

# ⚠️ **要查的是「烤进去的个人路径」** ——
#    不是所有出现具体名字的地方都要拦：代码注释里的举例、
#    测试里用的临时目录名都没关系。真正要拦的是：
#      · /Users/<具体用户名>/…   ← 别人的机器上会指错地方
#      · /Volumes/<具体盘名>/…   ← 同上
#    「/Users/」这种前缀不算（web/index.html 拿它缩短路径显示）。
#
# ⚠️ **为什么用 scan-personal.py 而不是一行 grep** ——
#    盘名可能带中文和空格（grep -E 的字符类在 C locale 下按字节算，
#    中文根本匹配不对），而且「同一条命中里既有安全盘名又有个人盘名」
#    的情况必须**逐个匹配**判断，不能整行排除。
#    那个脚本还带一份「已知是上游第三方库自带的构建用户」白名单 ——
#    CPython / Pillow 自带的 CI 用户名不是我们的信息。
PERSONAL_RE='/Users/[A-Za-z0-9._-]+|/Volumes/[A-Za-z0-9._-]+'
scan_personal() {   # $1 = 目录
  python3 "$REPO_DIR/scan-personal.py" "$1" 2>&1 \
    | grep -v '^✓ 没有个人路径$' || true
}

WORK="$(mktemp -d "${TMPDIR:-/tmp}/epk-app-release.XXXXXX")"
cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT

# ══════════════════════════════════════════════════════════
# 0. 准备一个「部署目标够低」的 Python
# ══════════════════════════════════════════════════════════
# ⚠️ **为什么不能直接用系统的 python3** ——
#    Homebrew 的 Python 是**跟着当前 macOS 编的**：在 macOS 27 上装
#    python@3.12，装出来的是**从源码编的**（bottle 只到 arm64_golden_gate
#    = macOS 26），它的 LC_BUILD_VERSION 是 **minos 27.0**。
#    这个 framework 会被原样打进 .app —— 于是一个「声明支持 macOS 11」
#    的 app，实际上**只有 macOS 27 跑得起来**（dyld 会拒绝加载）。
#    本机实测：/opt/homebrew/opt/python@3.12 → minos 27.0。
#
# ⚠️ **所以这里用 python.org 官方的 universal2 包** ——
#    python-3.12.10-macos11.pkg 的部署目标是 **minos 11.0**
#    （官方就是给 macOS 11+ 用的）。
#    但它的 CLI 写死了 /Library/Frameworks/Python.framework/…，
#    搬不到别处 → 所以要改 install name + 重新签名。
#
# ⚠️ **相对 rpath，不是绝对路径** ——
#    改成 @loader_path/../../../../../../..（7 层：从 MacOS 往上到
#    「装 Python.framework 的那个目录」）。相对路径在 .app 里不用改 ——
#    打进去之后的层级结构跟构建时一模一样。
prepare_python() {
  local ROOT="$WORK/py"
  local FW="$ROOT/root/Python.framework"
  local DLIB="$FW/Versions/Current/Python"
  local EXE="$FW/Versions/Current/Resources/Python.app/Contents/MacOS/Python"
  local URL="https://www.python.org/ftp/python/3.12.10/python-3.12.10-macos11.pkg"

  mkdir -p "$ROOT/root"
  info "下载 python.org 的 3.12.10（macOS 11 起，45 MB）…"
  # ⚠️ --retry-all-errors —— 少了它，HTTP/2 那种瞬断不会重试，
  #    直接退到系统 python3，打出来的 app 就只有 macOS 27 能跑。
  curl -fsSL --http1.1 --retry 5 --retry-all-errors --retry-delay 3 \
    -o "$ROOT/py.pkg" "$URL" \
    || { warn "下载失败 —— 退回系统 python3"; return 1; }
  pkgutil --expand-full "$ROOT/py.pkg" "$ROOT/expanded" >/dev/null 2>&1 \
    || { warn "解包失败 —— 退回系统 python3"; return 1; }
  ditto "$ROOT/expanded/Python_Framework.pkg/Payload" "$FW" || return 1

  # 改成可搬家的（@rpath）+ 重新签名
  # ⚠️ **必须遍历整个 framework，不能只改一个文件** ——
  #    · `Versions/3.12/bin/python3.12` 是**独立的可执行文件**（不是
  #      指向 Python.app 的符号链接），它也链着 /Library/Frameworks/…；
  #      只改 Python.app 里那个 → 跑 `python3.12` 还是找不到框架。
  #    · `_ssl` / `_hashlib` 这些扩展模块链的是 `…/lib/libssl.3.dylib`
  #      （也是绝对路径）→ 不改就没有 SSL，pip 直接罢工。
  if ! python3 "$REPO_DIR/relocate_python.py" "$FW"; then
    warn "改 install name 失败 —— 退回系统 python3"
    return 1
  fi

  if ! "$FW/Versions/3.12/bin/python3.12" -V >/dev/null 2>&1; then
    warn "搬好的 python 跑不起来 —— 退回系统 python3"
    "$FW/Versions/3.12/bin/python3.12" -V 2>&1 | head -5
    return 1
  fi
  # SSL 必须能用 —— 否则 venv 里 pip 装不了依赖
  if ! "$FW/Versions/3.12/bin/python3.12" -c "import ssl" >/dev/null 2>&1; then
    warn "搬好的 python 没有 SSL —— 退回系统 python3"
    return 1
  fi
  # ⚠️ **还得有 CA 证书包** ——
  #    python.org 的 Python 默认去 `<prefix>/etc/openssl/cert.pem` 找信任根。
  #    装到系统里时是 `Install Certificates.command` 负责放的；
  #    我们是「搬」过来的，没这一步 → pip 报
  #    CERTIFICATE_VERIFY_FAILED: unable to get local issuer certificate。
  # ⚠️ **证书包放在 framework 外面** ——
  #    放进 framework 里会改掉它的 resource seal → 刚签好的签名就废了。
  #    用 SSL_CERT_FILE 指过去就行。
  local CERT
  CERT="$(ls /opt/homebrew/lib/python3.15/site-packages/certifi/cacert.pem 2>/dev/null \
          || echo /etc/ssl/cert.pem)"
  if [ -f "$CERT" ]; then
    cp "$CERT" "$ROOT/cacert.pem"
    export SSL_CERT_FILE="$ROOT/cacert.pem"
    export REQUESTS_CA_BUNDLE="$SSL_CERT_FILE"
    export CURL_CA_BUNDLE="$SSL_CERT_FILE"
    info "✓ CA 证书包就位（$(basename "$CERT")）"
  else
    warn "找不到 CA 证书包 —— pip 装依赖可能失败"
  fi
  local MINOS
  MINOS=$(otool -l "$DLIB" 2>/dev/null | grep -A4 LC_BUILD_VERSION | awk '/minos/{print $2; exit}')
  info "✓ python 3.12.10 就位（部署目标 minos ${MINOS:-?}）"
  export PATH="$FW/Versions/3.12/bin:$PATH"
  return 0
}

say "0/4 准备 Python"
if ! prepare_python; then
  warn "用系统 python3（$("$SHELL" -c 'command -v python3' 2>/dev/null)）—— 打包出来的 app 可能只能在较新的 macOS 上跑"
fi

# ══════════════════════════════════════════════════════════
# 1. 取源码
# ══════════════════════════════════════════════════════════
if [ "$CHECK_ONLY" = "0" ]; then
  if [ -n "$SRC_DIR" ]; then
    say "1/4 取源码：本地目录 ${SRC_DIR}"
    [ -d "$SRC_DIR" ] || die "SRC_DIR 不存在：${SRC_DIR}"
    mkdir -p "$WORK/src"
    # 排除 .git 和 macOS 的 ._ 伴生文件（exFAT 盘上到处都是）
    (cd "$SRC_DIR" && tar --exclude='.git' --exclude='._*' -cf - .) | (cd "$WORK/src" && tar -xf -)
    SRC_SHA="（本地目录，非 git 仓库）"
  else
    say "1/4 取源码：${SRC_REPO} @ ${SRC_REF}"
    # GIT_TERMINAL_PROMPT=0：私有仓库没凭据时**直接失败**，而不是卡在要密码的提示上
    GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 --branch "$SRC_REF" "$SRC_REPO" "$WORK/src" \
      || die "克隆失败（tag ${SRC_REF} 存在吗？仓库是私有的吗？拿不到源码的话，见 README 的「获取源码」，或用 SRC_DIR=/你的源码目录）"
    SRC_SHA="$(git -C "$WORK/src" rev-parse HEAD)"
  fi
  info "commit：${SRC_SHA:0:12}"
  info "代码干净度自查："
  HITS="$(scan_personal "$WORK/src" | head -5)"
  if [ -n "$HITS" ]; then
    printf '%s\n' "$HITS" | sed 's/^/  ❌ /'
    die "源码里有本机路径 —— 不能拿它做发行版"
  fi
  info "✓ 源码里没有本机路径"

  # ════════════════════════════════════════════════════════
  # 2. 构建
  # ════════════════════════════════════════════════════════
  say "2/4 构建 .app（PyInstaller，几分钟）"
  cd "$WORK/src"
  ./setup.sh >"$WORK/setup.log" 2>&1 || {
    tail -20 "$WORK/setup.log"; die "setup.sh 失败（完整日志：${WORK}/setup.log）"
  }
  info "✓ 主程序环境装好了"
  ./build_app.sh >"$WORK/build.log" 2>&1 || {
    tail -30 "$WORK/build.log"; die "build_app.sh 失败（完整日志：${WORK}/build.log）"
  }
  APP="$WORK/src/dist/EPK数据库.app"
  [ -d "$APP" ] || die "没生成 .app"

  # ════════════════════════════════════════════════════════
  # 3. 重新签名 + 打包
  # ════════════════════════════════════════════════════════
  say "3/4 重新签名 + 打包"
  # ⚠️ **这一步是整个脚本里最关键的** ——
  #    build_app.sh 改完 Info.plist 之后没重新签名 →
  #    macOS 认为 app 被篡改（invalid Info.plist）。
  info "签名前：$(spctl -a -vvv "$APP" 2>&1 | head -1)"
  codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || die "codesign 失败"
  info "签名后：$(spctl -a -vvv "$APP" 2>&1 | head -1)"
  # ⚠️ **「rejected」是正常的** —— ad-hoc 签名没有公证票，
  #    macOS 就是会拦一下（README 里教了怎么绕过）。
  #    真正要避免的是「invalid Info.plist」（签名和内容对不上）。
  if spctl -a -vvv "$APP" 2>&1 | grep -q "invalid Info.plist"; then
    die "签名和 Info.plist 还是对不上"
  fi
  info "✓ 签名自检通过"

  # 打包：**app 和两个 install-models 脚本放同一个 zip** ——
  # 这样用户只下一个文件就行，而且 zip 里的可执行位能保住
  # （单独从网页下载 .command 文件会丢可执行位，双击没反应）。
  # ⚠️ ditto 一次只能归档**一个**源，所以用「在暂存目录里归档 .」的办法：
  #    ditto -c -k . out.zip  →  zip 根目录就是暂存目录里的东西。
  STAGE="$WORK/stage"
  mkdir -p "$STAGE"
  ditto "$APP" "$STAGE/EPK数据库.app"
  # ⚠️ **两个都要装** —— 国内和海外的下载源不一样（阶段64）。
  #    文件名带中文，所以 Release 附件用 ASCII 名另传一份（见 release.py）。
  for f in "install-models（非CN地区）.command" "install-models（CN地区）.command"; do
    cp "$REPO_DIR/$f" "$STAGE/$f"
    chmod 755 "$STAGE/$f"
  done
  rm -f "$OUT_ZIP.tmp"
  # ⚠️ **--norsrc --noextattr** —— 不带这两个的话，ditto 会给每个文件都塞一个
  #    `._xxx` 的 AppleDouble 伴生文件（资源叉的产物）。
  #    Finder 双击解压会自己合并掉，但用户用第三方解压工具（快压 / 360 / WinRAR）
  #    就会看到满屏 `._EPK数据库.app` 这种垃圾。
  #
  # ⚠️ **先写 .tmp，自检全过了再改名** —— 否则自检没过时，
  #    仓库里会留下一个坏包（实测踩过：Python 部署目标不对时，
  #    上一版好包被覆盖成坏的，人工也没察觉）。
  ( cd "$STAGE" && ditto -c -k --norsrc --noextattr . "$OUT_ZIP.tmp" )
  REAL_MB=$(python3 -c "
import os,sys
t=0
for r,_d,fs in os.walk(sys.argv[1]):
    for n in fs:
        try: t+=os.path.getsize(os.path.join(r,n))
        except OSError: pass
print(f'{t/1024/1024:.0f}')" "$STAGE/EPK数据库.app")
  info "产物：EPK-database.app.zip（$(du -k "$OUT_ZIP.tmp" | cut -f1) KB，app 真实 ${REAL_MB} MB）"
  info "sha256：$(shasum -a 256 "$OUT_ZIP.tmp" | cut -d' ' -f1)"
else
  say "（--check-only）只自检现有的 zip"
  [ -f "$OUT_ZIP" ] || die "没有 ${OUT_ZIP} —— 先跑一次完整构建"
fi

# ══════════════════════════════════════════════════════════
# 4. 自检
# ══════════════════════════════════════════════════════════
say "4/4 自检"
CHECK="$WORK/check"
mkdir -p "$CHECK"
CHECK_ZIP="$OUT_ZIP"
[ -f "$OUT_ZIP.tmp" ] && CHECK_ZIP="$OUT_ZIP.tmp"
tar xzf "$CHECK_ZIP" -C "$CHECK" 2>/dev/null || die "zip 解不开"
EX="$CHECK/EPK数据库.app"
CMD="$CHECK/install-models（非CN地区）.command"
CMD_CN="$CHECK/install-models（CN地区）.command"
[ -d "$EX" ] || die "zip 里没有 EPK数据库.app"

# 4.1 个人路径
BAD="$(scan_personal "$EX" | head -5)"
if [ -n "$BAD" ]; then
  printf '%s\n' "$BAD" | sed 's/^/  ❌ /'
  die "发行版里有本机路径 —— 不能发"
fi
# 二进制里也查一遍（编译后的 .pyc 和冻结代码同样会带进去）
# ⚠️ **用同一个扫描器查，不要另写一条 grep** ——
#    两条规则的「安全名单」必须一致，否则一条放过、另一条拦，
#    自检就会时灵时不灵。
if ! python3 "$REPO_DIR/scan-personal.py" --binary \
      "$EX/Contents/MacOS/EPK数据库" >/dev/null 2>&1; then
  die "二进制里有本机路径"
fi
info "✓ 没有本机路径（文本 + 二进制都查了）"

# 4.2 签名
# ⚠️ **必须带 --strict --deep** ——
#    光 `codesign -v` 只验「签名本身在不在」，不验「封印里的文件有没有被改过」。
#    签名坏掉的 app 装到机器上，「用别的 app 打开」这类功能会被 macOS
#    **直接拒掉**（-1743「未获得授权将 Apple 事件发送给…」），
#    而且那个错报的是「没权限」，**不是**「签名无效」—— 极难查。
codesign -v --strict --deep "$EX" 2>/dev/null || die "codesign -v --strict --deep 没过"
info "✓ 签名自检通过"

# 4.2b **打包进去的 Python 要求多新的 macOS** ——
#   这是个很隐蔽的坑：Homebrew 的 Python 跟着当前 macOS 编，
#   在 macOS 27 上编出来的 minos 是 27.0 → 这个 app 只有 macOS 27 能跑，
#   但它自己写着「支持 macOS 11」。
FW_BIN="$EX/Contents/Frameworks/Python.framework/Versions/Current/Python"
if [ -f "$FW_BIN" ]; then
  MINOS=$(otool -l "$FW_BIN" 2>/dev/null | grep -A4 LC_BUILD_VERSION | awk '/minos/{print $2; exit}')
  MAJOR="${MINOS%%.*}"
  info "打包进去的 Python 部署目标：minos ${MINOS}"
  if [ -n "$MAJOR" ] && [ "$MAJOR" -gt 13 ]; then
    die "打包进去的 Python 要 macOS ${MINOS} —— 这个 app 在旧 macOS 上跑不起来"
  fi
  info "✓ 在 macOS 11 以上都能跑"
else
  info "○ app 里没有 Python.framework（单文件模式？）"
fi

# 4.3 执行位
NOTEXEC=""
for f in "$EX/Contents/MacOS/EPK数据库" "$CMD" "$CMD_CN"; do
  [ -x "$f" ] || NOTEXEC="${NOTEXEC} ${f}"
done
if [ -n "$NOTEXEC" ]; then die "这些文件不可执行：${NOTEXEC}"; fi
info "✓ 可执行位都在"

# 4.3b **_vendor/ 一定要在包里** ——
#   `_vendor/clip/__init__.py` 是 ultralytics 要的 clip 兼容层，
#   vision_pipeline.ensure_clip_shim() 每次从**源码目录**读它再拷进 vision venv。
#   漏了的话打包版里「看画面 → 检测空镜」整批失败，报「装不上 clip 兼容层」。
#   （真坏过一版：--add-data 加了，但源码没拷进 $BUILD_SRC。）
#   PyInstaller 把数据文件放在 Contents/Resources/，
#   再在 Contents/Frameworks/ 里建同名符号链接（sys._MEIPASS 指那儿）。
if [ ! -f "$EX/Contents/Resources/_vendor/clip/__init__.py" ]; then
  die "app 里没有 _vendor/clip/__init__.py —— 打包版「检测空镜」会整批失败"
fi
info "✓ clip 兼容层（_vendor/）在包里"

# 4.4 全新机器启动一次（假 HOME）
if [ "$DO_LAUNCH" = "1" ]; then
  FAKE_HOME="$WORK/fakehome"
  mkdir -p "$FAKE_HOME"
  HOME="$FAKE_HOME" "$EX/Contents/MacOS/EPK数据库" >"$WORK/launch.log" 2>&1 &
  APP_PID=$!
  # ⚠️ **disown 一下** —— 不然最后 kill 它的时候，
  #    bash 会打印一行 "Terminated: 15"（job control 的死亡通知），很难看。
  disown "$APP_PID" 2>/dev/null || true
  PORT=""
  for _ in $(seq 1 90); do
    # ⚠️ **按 PID 找端口，不能 grep 进程名** ——
    #    冻结后的进程名是中文「EPK数据库」，grep "EPK" 匹配不到；
    #    而且本机可能已经有别人的服务在 8848，认错端口会验到别人头上。
    # ⚠️ **lsof 的 `-p` 和 `-i` 默认是「并集」** ——
    #    `lsof -p PID -iTCP` = 「PID 的文件」 ∪ 「所有网络文件」，
    #    结果里混进别人的进程 → 拿到的是别人的端口（实测取到 figma 的 44950，
    #    页面返回 403，还以为 app 坏了）。必须加 `-a` 求交集。
    # ⚠️ **末尾的 `|| true` 不能省** ——
    #    `set -o pipefail` 下，app 还没绑端口时 grep 找不到东西 → 退出 1
    #    → 整条管道返回 1 → `set -e` 当场把脚本毙了（还什么错都不报）。
    PORT=$(lsof -nP -a -p "$APP_PID" -iTCP -sTCP:LISTEN 2>/dev/null \
           | grep -oE '127\.0\.0\.1:[0-9]+' | head -1 | cut -d: -f2 || true)
    if [ -z "$PORT" ]; then
      # 兜底：**app 自己会在日志里报端口**（"页面：http://127.0.0.1:8848"）。
      # 冷启动慢的时候 lsof 可能还没看到 socket，日志更早就有。
      # ⚠️ 用 URL 里的端口，别去匹配中文「端口：」—— 那个依赖 locale。
      PORT=$(grep -oE 'http://127\.0\.0\.1:[0-9]+' "$WORK/launch.log" 2>/dev/null \
             | tail -1 | grep -oE '[0-9]+' | tail -1 || true)
    fi
    if [ -n "$PORT" ]; then break; fi
    # 进程没了就别等了
    if ! kill -0 "$APP_PID" 2>/dev/null; then
      tail -20 "$WORK/launch.log"
      die "app 进程中途退出了"
    fi
    sleep 1
  done
  if [ -z "$PORT" ]; then
    kill "$APP_PID" 2>/dev/null || true
    tail -20 "$WORK/launch.log"
    die "全新机器上起不来"
  fi
  CODE=$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w "%{http_code}" \
         "http://127.0.0.1:${PORT}/" 2>/dev/null || echo 000)
  VER=$(curl --noproxy '*' -sS --max-time 10 "http://127.0.0.1:${PORT}/api/version" 2>/dev/null || echo "")
  kill "$APP_PID" 2>/dev/null || true
  # ⚠️ **只杀自己起的这个进程树** ——
  #    8848 上可能有用户自己在用的服务，绝不能连锅端。
  pkill -P "$APP_PID" 2>/dev/null || true
  sleep 1
  [ "$CODE" = "200" ] || die "首页返回 ${CODE}（不是 200）"
  # ⚠️ **还得确认这是「我们的」app** —— 200 不一定是它回的
  #    （万一端口认错了，一个别的服务也可能回 200）。
  case "$VER" in
    *EPK数据库*) : ;;
    *) die "端口 ${PORT} 上回的不是 EPK数据库：${VER}" ;;
  esac
  info "✓ 全新机器上能起来：首页 200，${VER}"
else
  info "○ 跳过了「全新机器启动一次」"
fi

# ⚠️ **自检全过了才把 .tmp 改成正式名字** ——
#    前面任何一步 die 掉，仓库里的旧包都原封不动。
if [ -f "$OUT_ZIP.tmp" ]; then
  mv -f "$OUT_ZIP.tmp" "$OUT_ZIP"
fi

say "✅ 好了：EPK数据库.app.zip"
info "上传它：仓库根 + Release 附件（各一份）"
