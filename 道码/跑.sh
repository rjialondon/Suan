#!/usr/bin/env bash
# 只找器、跑卷、比字。算术写在术篇中，应答来自题表。
set -eu
die() { printf '%s\n' "$*" >&2; exit 2; }
base=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/suan.XXXXXXXX") || exit 2
trap 'rm -rf -- "$work"' EXIT
trap 'exit 2' HUP INT TERM

# 默认读取相邻望天目录的原包，不下载，不在望天或算目录解包。
from_wangtian() {
    case "$(uname -s)-$(uname -m)" in
        Darwin-arm64) plat=macos-arm64; digest=f77b684e2fa6140f1bcd0bb189c970de727c11365967c8b5b5dac4f851fee5fe ;;
        Linux-arm64|Linux-aarch64) plat=linux-arm64; digest=421d534ce059aa5f17f04d92d875a9e09a398294dccc05f9aa882e9a6db3fcee ;;
        Linux-x86_64|Linux-amd64) plat=linux-x86_64; digest=fb542ea7ebc37164a9ff81fc7961e9d27533d08bd9c70080c88fc6723b266cb8 ;;
        *) die '这一版没有对应平台的香炉包，可用 XL 指定已有的香炉。' ;;
    esac
    pkg="${WANGTIAN_ROOT:-$base/../../望天}/香炉成品/香炉-$plat.tgz"
    [ -f "$pkg" ] || die "缺望天原包 $pkg，请参阅 道码/README.md 或用 XL 指定香炉。"
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$pkg")
    elif command -v shasum >/dev/null; then actual=$(shasum -a 256 "$pkg")
    else die '需要 sha256sum 或 shasum 核对原包。'; fi
    [ "${actual%% *}" = "$digest" ] || die '香炉包校验不合，未解包。请核对文档中的望天版本。'
    tar -xzf "$pkg" -C "$work" || die '香炉包未能解开。'
    lu="$work/香炉-$plat/香炉"
}
if [ -n "${XL:-}" ]; then
    lu=$XL
    case "$lu" in
        /*) ;;
        */*) lu="$PWD/$lu" ;;
        *) lu=$(command -v "$lu") || die "未找到 $XL" ;;
    esac
else
    from_wangtian
fi
[ -f "$lu" ] && [ -x "$lu" ] || die "香炉不可执行 $lu"
cd "$base"
if [ "$#" -eq 0 ]; then
    for path in 术/*.dao; do
        [ -f "$path" ] || die '未找到术篇。'
        name=${path#术/}
        set -- "$@" "${name%.dao}"
    done
fi

passed=0
failed=0
check() {
    local group=$1 name=$2 src expected rc count
    src="$group/$name.dao"
    expected="$group/$name.应"
    [ -f "$src" ] && [ -f "$expected" ] || die "缺验卷或应答 $group/$name"
    [ "$(tail -n 1 "$expected")" = rc0 ] || die "应答须以 rc0 收尾 $expected"
    count=$(awk 'END {print NR-1}' "$expected")
    [ "$count" -gt 0 ] || die "空验卷 $expected"
    if [ "$group" = 验 ]; then
        [ -f "../验例/$name.tsv" ] || die "缺题表 $name"
        # 按题号与答案栏核原答，只拼字，不计算也不生成 .应。
        awk -F '\t' '
          NR == 1 {
            for (i=1;i<=NF;i++) {
              if ($i ~ /^答.*子$/) num=i
              if ($i ~ /^答.*母$/) den=i
            }
            if (!num || !den || $1!="题号") exit 1
            next
          }
          { if (!$1 || seen[$1]++) exit 1
            print $1 " " $num "/" $den }
          END { print "rc0" }
        ' "../验例/$name.tsv" >"$work/书答" || die "$name 题表列名或题号异常"
        cmp -s "$expected" "$work/书答" || die "$name 题表与应答不合，请核对题号、子母及题数。"
    fi
    rc=0
    "$lu" "$src" >"$work/实得" 2>&1 || rc=$?
    printf 'rc%s\n' "$rc" >>"$work/实得"
    if [ "$rc" -eq 0 ] && cmp -s "$expected" "$work/实得"; then
        printf '过  %s  %s 题\n' "$src" "$count"
        passed=$((passed + 1))
    else
        printf '异  %s\n' "$src" >&2
        diff -u "$expected" "$work/实得" >&2 || :
        failed=$((failed + 1))
    fi
}
for name in "$@"; do
    case "$name" in ''|*/*|.|..) die '请给术名，例如 今有术。' ;; esac
    [ -f "术/$name.dao" ] || die "缺术篇 $name"
    check 验 "$name"
    if [ -e "自验/$name.dao" ] || [ -e "自验/$name.应" ]; then check 自验 "$name"; fi
done
printf '共 %s 卷，过 %s，异 %s\n' "$((passed + failed))" "$passed" "$failed"
[ "$failed" -eq 0 ]
