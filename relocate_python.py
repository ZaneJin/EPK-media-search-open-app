#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 python.org 的 Python.framework 改成「可搬家」的。

为什么要改：
    python.org 的 macOS 安装包（python-3.12.10-macos11.pkg）里的 framework
    所有内部引用都写死了 /Library/Frameworks/Python.framework/…
    —— 那是「装到系统里之后」的位置。搬不到别处。

    而我们**不能**装到系统里：
      · 本机没有免密 sudo
      · 发行版的构建不能去改用户机器

    所以做法是：把每一个 Mach-O 里的绝对路径换成 @rpath 形式，
    再给每个二进制加一条**相对** rpath（指到「装 Python.framework 的那个目录」）。

    相对 rpath 的好处：打进 .app 之后层级结构跟构建时一模一样，
    不用再改第二遍。

顺带解决两个坑：
    · `Versions/3.12/bin/python3.12` 是**独立的可执行文件**，不是符号链接，
      只改 Python.app 里那个 → 跑 python3.12 还是找不到框架。
    · `_ssl` / `_hashlib` / `_tkinter` 这些扩展模块链的是
      `…/lib/libssl.3.dylib`（也是绝对路径）→ 不改就没有 SSL，pip 直接罢工。

用法：relocate_python.py <Python.framework 的路径>
"""
import os
import subprocess
import sys

PREFIX = "/Library/Frameworks/Python.framework/"
NEW_PREFIX = "@rpath/Python.framework/"


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def macho_files(root):
    for dirpath, _dirs, files in os.walk(root):
        for name in files:
            p = os.path.join(dirpath, name)
            if os.path.islink(p) or not os.access(p, os.X_OK):
                continue
            if "Mach-O" not in run(["file", "-b", p]).stdout:
                continue
            yield p


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    fw = os.path.realpath(sys.argv[1])
    if not os.path.isdir(fw):
        print(f"没有这个目录：{fw}")
        return 2
    parent = os.path.dirname(fw)          # 「装 Python.framework 的那个目录」

    changed = []
    for p in macho_files(fw):
        deps = run(["otool", "-L", p]).stdout
        ident = run(["otool", "-D", p]).stdout
        todo = [ln.split()[0] for ln in deps.splitlines()[1:]
                if ln.strip() and ln.split()[0].startswith(PREFIX)]
        ids = [ln.split()[0] for ln in ident.splitlines()[1:]
               if ln.strip() and ln.split()[0].startswith(PREFIX)]

        if not todo and not ids:
            continue

        for dep in todo:
            run(["install_name_tool", "-change", dep,
                 NEW_PREFIX + dep[len(PREFIX):], p])
        for i in ids:
            run(["install_name_tool", "-id",
                 NEW_PREFIX + i[len(PREFIX):], p])

        # 加相对 rpath：@loader_path 指到「装 Python.framework 的那个目录」
        rel = os.path.relpath(parent, os.path.dirname(p))
        run(["install_name_tool", "-add_rpath", "@loader_path/" + rel, p])
        changed.append(p)

    if not changed:
        print("没有需要改的二进制？")
        return 1

    # 签名：先内层后外层
    for p in changed:
        run(["codesign", "-f", "-s", "-", p])
    run(["codesign", "-f", "-s", "-", "--deep", fw])
    run(["codesign", "-f", "-s", "-", "--deep",
         os.path.join(fw, "Versions", "Current", "Resources", "Python.app")])

    print(f"改了 {len(changed)} 个二进制")
    for p in changed:
        print("  ", p.replace(fw + "/", ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
