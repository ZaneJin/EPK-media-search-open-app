#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
#  EPK数据库 —— 安装「看画面 / 搜台词 / 搜人物」需要的机器学习环境和模型
# ══════════════════════════════════════════════════════════════
#
#  双击这个文件就能跑。
#
#  装完有什么变化：
#    · 多了三套独立的 Python 环境（vision_env / ai_env / face_env）
#    · 多了模型权重（SigLIP / YOLOE / Whisper / silero-vad / 人脸模型）
#  都在你自己的**内置盘**上：
#    ~/Library/Application Support/MiniMedia/
#  不用改任何配置 —— 程序默认就找那里。装完**重启一次 app** 就生效。
#
#  ⚠️ 装这些要下好几个 GB，而且要装 Python 3.12：
#     · 磁盘：留 10 GB 足够
#     · 时间：看网速，30 分钟 ~ 2 小时都正常
#     · Python 3.12：没有的话先 `brew install python@3.12`
#       （语音转写用的 MLX 没有 3.13+ 的轮子，必须 3.12）
#
#  ⚠️ 双击没反应？多半是下载下来丢了「可执行」权限。
#     打开「终端」，粘这一行：
#         bash ~/Downloads/安装模型.command
# ══════════════════════════════════════════════════════════════
set -uo pipefail

SRC_REPO="https://github.com/ZaneJin/EPK-media-search-open"
SRC_REF="v1.0.0"
SUPPORT="$HOME/Library/Application Support/MiniMedia"
SETUP_DIR="$SUPPORT/setup"
MODELS="$SUPPORT/models"

say()  { printf '\n\033[1m%s\033[0m\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '\033[33m  ⚠️  %s\033[0m\n' "$*"; }
die()  { printf '\033[31m❌ %s\033[0m\n' "$*" >&2; exit 1; }

say "EPK数据库 —— 安装机器学习环境和模型"
printf '  这一步会下载好几个 GB，慢慢来，别中途关窗口。\n\n'

# ── 0. 平台检查 ──────────────────────────────────────────
[ "$(uname -s)" = "Darwin" ] || die "这个脚本只给 macOS 用"

# ── 1. Python 3.12 ───────────────────────────────────────
say "1/3 检查 Python 3.12"
find_py312() {
  for c in python3.12 /opt/homebrew/bin/python3.12 /usr/local/bin/python3.12; do
    command -v "$c" >/dev/null 2>&1 && { echo "$c"; return 0; }
  done
  for d in "$HOME/.pyenv/versions"/*/bin/python3.12 \
           /opt/homebrew/opt/python@3.12/bin/python3.12 \
           /usr/local/opt/python@3.12/bin/python3.12; do
    [ -x "$d" ] && { echo "$d"; return 0; }
  done
  return 1
}
PY312="$(find_py312 || true)"
if [ -z "$PY312" ]; then
  warn "没找到 Python 3.12 —— 语音转写（搜台词）装不了。"
  warn "装法：终端里跑  brew install python@3.12"
  warn "装完再双击本文件一次。"
  exit 1
fi
info "用 ${PY312}（$("$PY312" -V 2>&1)）"

# ── 2. 取 setup.sh ───────────────────────────────────────
say "2/3 取安装脚本"
mkdir -p "$SETUP_DIR"
rm -rf "$SETUP_DIR"/EPK-media-search-open-* 2>/dev/null || true
TARBALL="$SETUP_DIR/src.tar.gz"
if command -v curl >/dev/null 2>&1; then
  curl -fsSL --retry 3 -o "$TARBALL" \
    "https://codeload.github.com/ZaneJin/EPK-media-search-open/tar.gz/refs/tags/$SRC_REF" \
    || die "下载失败（连不上 GitHub？）"
else
  die "系统里没有 curl"
fi
info "下载好了（$(du -h "$TARBALL" | cut -f1)）"
tar xzf "$TARBALL" -C "$SETUP_DIR" || die "解压失败"
SRC_DIR="$(find "$SETUP_DIR" -maxdepth 1 -type d -name 'EPK-media-search-open-*' | head -1)"
[ -n "$SRC_DIR" ] || die "解压出来找不到源码目录"
[ -f "$SRC_DIR/setup.sh" ] || die "源码里没有 setup.sh"
info "源码在 $SRC_DIR"

# ── 3. 装 ────────────────────────────────────────────────
say "3/3 装环境和模型"
cd "$SRC_DIR" || die "进不去源码目录"
chmod +x setup.sh 2>/dev/null || true
./setup.sh --ml --models
RC=$?
[ $RC -eq 0 ] || die "装的时候出错了（上面是它打印的内容）"

# ── 收尾 ─────────────────────────────────────────────────
say "✅ 装好了"
info "环境和模型在：$SUPPORT"
info "模型在：       $MODELS"
info ""
info "现在把 EPK数据库.app 退出重开一次，"
info "「看画面」「搜台词」「搜人物」就能用了。"
info ""
info "（界面 →「设置」→「模型目录」能看到它们在哪。）"
printf '\n'
read -r -p "  按回车关掉这个窗口…" _
