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
        # 核对三制是否立在术篇中，只认头注，不接受后文出现同名词。
        awk '
          BEGIN {split("原制 算制 还制", names, " ")}
          NR>=10 && NR<=12 {
            prefix="# " names[NR-9] "："
            if (index($0,prefix)!=1) exit 1
            $0=substr($0,length(prefix)+1)
            if ($0 !~ /[^[:space:]]/ || $0 ~ /待校/) exit 1
          }
          END {if (NR<12) exit 1}
        ' "术/$name.dao" || die "$name 须在样后依次写原制、算制、还制。"

        # 只拼接题表已有的各栏。折升、计算和还制均由道码完成。
        awk -F '\t' '
          NR==1 {
            width=NF
            for (i=1;i<=NF;i++) {
              if (col[$i]) exit 1
              col[$i]=i
              # 同题另有注答或中间量时，按题表列序逐字比对。
              if (index($i,"并验·")==1) {
                label[i]=substr($i,length("并验·")+1)
                if (label[i]=="") exit 1
              }
              if ($i ~ /^答.*子$/) num=i
              if ($i ~ /^答.*母$/) den=i
            }
            a=col["原制"]; b=col["算制"]; c=col["还制"]
            book=col["原答"] ? col["原答"] : col["九章原答"]
            other=col["对读原答"] ? col["对读原答"] : col["孙子原答"]
            inNum=col["入升子"]; inDen=col["入升母"]
            if ($1!="题号" || !num || !den || !a || !b || !c || !book) exit 1
            if ((inNum==0)!=(inDen==0)) exit 1
            next
          }
          {
            if (NF!=width || !$1 || seen[$1]++) exit 1
            if ($a !~ /[^[:space:]]/ || $b !~ /[^[:space:]]/ || $c !~ /[^[:space:]]/) exit 1
            if ($a $b $c ~ /待校/ || $book=="") exit 1
            line=$1 " " $num "/" $den
            if (inNum) line=line " 入" $inNum "/" $inDen "升"
            line=line " " $book
            if (other && $other!="") line=line " " $other
            for (i=1;i<=width;i++) if (i in label) {
              if ($i !~ /[^[:space:]]/ || $i ~ /待校/) exit 1
              line=line " " label[i] "=" $i
            }
            print line
          }
          END { print "rc0" }
        ' "../验例/$name.tsv" >"$work/书答" || die "$name 请查题表列名、题号和三制。待校项须单列。"
        cmp -s "$expected" "$work/书答" || die "$name 题表与应答不合，请核对题号、子母、入量和原答。"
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
