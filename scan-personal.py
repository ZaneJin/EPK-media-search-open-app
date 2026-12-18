#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫发行版里有没有「烤进去的个人路径」。

发行版给的是**别人**的机器 —— 里面出现构建者的用户名或磁盘名，
在别人机器上就会指错地方。所以这个脚本是发版前的最后一道闸。

用法：
    scan-personal.py DIR            # 扫整个目录（文本 + 二进制）
    scan-personal.py --binary FILE  # 只扫一个二进制文件

判定规则：
  · /Users/<名字>      → 个人路径（别人机器上会指错地方）
  · /Volumes/<盘名>    → 个人路径（外接盘的名字是个人信息）

**为什么不写死「要拦的是哪个名字」** ——
  写死的话，这个脚本本身就会把那个名字留在公开仓里 ——
  等于把要防的东西直接印在门口。这里改成**按形状判断**：
  「/Users/ 后面跟一个像用户名的词」→ 一律当成个人路径。

⚠️ **例外：上游库的构建用户** ——
   CPython / Pillow / AppKit 这些第三方库里带着它们自己 CI 的构建用户
   （/Users/sysadmin、/Users/runner…）。那不是我们的信息，
   写在 ALLOW 里放过 —— 但**只放过这几个已知的**，
   出现新的照样算。

⚠️ **为什么用 python 而不是 grep** ——
   名字可能带中文（grep -E 的字符类在 C locale 下按字节算，
   中文根本匹配不对），而且「同一条命中里既有安全名字又有个人名字」
   的情况必须**逐个匹配**判断，不能整行排除。
   二进制里也没有行边界，整行排除会漏。

退出码：0 = 干净；1 = 有个人路径（并逐条打印）。
"""
import os
import re
import sys

# 上游第三方库自带的构建用户 —— 不是我们的信息，放过
ALLOW_USERS = {
    "sysadmin", "runner", "ronald", "Barney", "runneradmin",
    "builduser", "ci", "jenkins", "travis", "vagrant", "docker",
}
# 文档里的举例、系统盘、占位符 —— 不是个人信息
ALLOW_USERS_SAFE = {
    "你的名字", "你的用户名", "某某", "someone", "someuser",
    "username", "myuser", "testuser", "USER",
}
ALLOW_VOLUMES = {
    "Macintosh", "某某", "示例盘", "外接盘", "外置盘",
}

# 路径里的一个「段」：
#   · ASCII 词：用户名 / 英文盘名
#   · CJK 串：中文盘名（不含中文标点 —— 「」，（）。 是标点不是名字）
RE_USER = re.compile(r"/Users/([A-Za-z0-9._-]+|[一-鿿]+)")
RE_VOL = re.compile(r"/Volumes/([A-Za-z0-9._-]+|[一-鿿]+)")

# 按文本处理的后缀；其余一律按二进制扫
TEXT_EXT = {".py", ".html", ".sh", ".json", ".md", ".txt", ".cfg",
            ".toml", ".yaml", ".yml", ".ini", ".plist", ".command"}


def hits_in_text(s):
    """返回这一段文本里的个人路径命中列表 [(字面量, 位置)]。"""
    out = []
    for m in RE_USER.finditer(s):
        name = m.group(1)
        if name in ALLOW_USERS or name in ALLOW_USERS_SAFE:
            continue
        out.append(("/Users/" + name, m.start()))
    for m in RE_VOL.finditer(s):
        name = m.group(1)
        if name in ALLOW_VOLUMES:
            continue
        out.append(("/Volumes/" + name, m.start()))
    return out


def scan_bytes(data):
    """二进制里按字节找（UTF-8 / UTF-16LE 都查）。"""
    out = []
    for enc in ("utf-8", "utf-16-le"):
        s = data.decode(enc, errors="ignore")
        for lit, _pos in hits_in_text(s):
            out.append((lit, enc))
    return out


def scan_dir(root):
    out = []
    for r, dirs, files in os.walk(root):
        # 测试目录不算（临时目录名没关系）
        dirs[:] = [d for d in dirs if d != "tests"]
        for n in files:
            p = os.path.join(r, n)
            try:
                with open(p, "rb") as fh:
                    data = fh.read()
            except OSError:
                continue
            if len(data) > 300 * 1024 * 1024:
                continue
            ext = os.path.splitext(n)[1].lower()
            if ext in TEXT_EXT:
                s = data.decode("utf-8", errors="ignore")
                for lit, pos in hits_in_text(s):
                    ctx = s[max(0, pos - 40):pos + 60].replace("\n", " ")
                    out.append((p, lit, ctx))
            else:
                for lit, enc in scan_bytes(data):
                    out.append((p, lit + "  [" + enc + "]", ""))
    return out


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    if sys.argv[1] == "--binary":
        path = sys.argv[2]
        with open(path, "rb") as fh:
            data = fh.read()
        hits = [(path, lit + "  [" + enc + "]", "") for lit, enc in scan_bytes(data)]
    else:
        hits = scan_dir(sys.argv[1])

    if not hits:
        print("✓ 没有个人路径")
        return 0
    print("❌ 有个人路径：")
    seen = set()
    for p, lit, ctx in hits:
        k = (p, lit)
        if k in seen:
            continue
        seen.add(k)
        print("  %s" % p)
        print("     → %s" % lit)
        if ctx:
            print("     %s" % ctx)
    return 1


if __name__ == "__main__":
    sys.exit(main())
