#!/usr/bin/env bash
# 只对字与行号。给有异的口径留位置，也保留能交叉核算的相邻字句。
set -eu
cd "$(dirname "$0")"
awk -F '\t' '
NR==FNR {book[FNR]=$0; next}
FNR==1 {
    n=split("480 482 484 486 486 486 486 490 501 503 503 505 507 511 515 518 519 523 525 528 530 531",lines," ")
    if ($0!="行\t底稿片段\t核法") bad=1
    next
}
{
    i++
    if (NF!=3 || ("行" $1)!=("行" lines[i]) || !$2 || !$3 || !index(book[$1],$2) || seen[$1,$2]++) {
        print "推星对读 " FILENAME " 第 " FNR " 行与底稿位置或原字不合" > "/dev/stderr"
        bad=1
    }
}
END {
    if (bad || !n || i!=n) exit 1
    print "推星按语与算草  对读 " n " 处原字"
}' ../文本底稿/数书九章.md 待校/推星.tsv
