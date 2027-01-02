"""Preview a local merge without changing refs, the working tree or the index."""
import os
import subprocess
import sys


def git(*args):
    return subprocess.check_output(["git", *args])


def changed(base, tip):
    # Include both sides of a rename when identifying overlapping paths.
    return set(git("diff", "--no-renames", "--name-only", "-z", base, tip).split(b"\0")) - {b""}


def main(ref):
    other = git("rev-parse", "--verify", "--end-of-options", ref + "^{commit}").strip().decode()
    ours = git("rev-parse", "HEAD").strip().decode()
    base = git("merge-base", ours, other).strip().decode()
    incoming = changed(base, other)
    overlap = incoming & changed(base, ours)
    print(f"HEAD {ours[:12]} · {ref} {other[:12]} · 共同祖先 {base[:12]}")
    print(f"上游变动 {len(incoming)} 个路径，双方都修改了 {len(overlap)} 个")
    for path in sorted(overlap):
        print("  " + os.fsdecode(path))
    if other == base:
        print("当前提交已经包含这份上游代码。")
        return 0
    result = subprocess.run(
        ["git", "merge-tree", "--write-tree", "--name-only", "--no-messages", ours, other],
        stdout=subprocess.PIPE,
    )
    if result.returncode == 1:
        print("模拟合并发现冲突")
        for path in result.stdout.splitlines()[1:]:
            print("  " + os.fsdecode(path))
    elif result.returncode == 0:
        print("Git 可以自动合并。请继续检查播放器接口、构建配置和资源许可。")
    else:
        print("模拟合并失败，请检查 Git 版本和仓库历史。", file=sys.stderr)
        return 2
    return result.returncode


if __name__ == "__main__":
    if len(sys.argv) > 2:
        print("Usage: python3 tools/check_upstream.py [upstream/main]", file=sys.stderr)
        sys.exit(2)
    try:
        sys.exit(main(sys.argv[1] if len(sys.argv) == 2 else "upstream/main"))
    except (OSError, subprocess.CalledProcessError):
        print("无法读取提交，请确认上游引用存在且本地有共同历史。", file=sys.stderr)
        sys.exit(2)
