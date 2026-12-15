#!/usr/bin/env bash
# 只核行文和既收题表。换算、辨率、约分与还辞均由道码做。
set -eu
cd "$(dirname "$0")/.."
awk '
function fail(msg) {
    print FILENAME " 第 " FNR " 行 " msg > "/dev/stderr"
    bad=1
}
BEGIN {split("今01 今20 粟26 今07 今09",order," ")}
FILENAME=="文本底稿/孙子算经.md" {
    if (FNR>=110 && FNR<=115) raw[++n]=$0
    next
}
FILENAME=="文本底稿/九章算术.md" {
    if (FNR==489 && index($0,"術曰以粟求糳米十二之二十五而一")==1) bridge=1
    next
}
FILENAME=="道码/验用/孙子粮率.应" {
    if (FNR<=6) {
        if (NF!=7 || $1!=109+FNR || $2!=raw[FNR]) fail("未合孙子第 " (109+FNR) " 行原句")
        ++matched
    } else if (FNR<=11) {
        if ($1!="试") fail("自拟例须标试")
    } else if (FNR!=12 || $0!="rc0") fail("须六条、五例及退出码")
    names=FNR
    next
}
FILENAME=="验例/今有术.tsv" {
    split($0,t,"\t")
    ref[t[1]]=t[1] " " t[4] "/" t[5] " " t[6] "/" t[7] " " t[11]
    if (t[1]=="粟26") back=t[4] "/" t[5]
    next
}
FILENAME=="道码/验用/粮率互核.应" {
    if (FNR<=5) {
        if ($0!=ref[order[FNR]]) fail("请核题号、入量、得量及答辞 " order[FNR])
        ++asked
    }
    if (FNR==6 && $0!="粟26倒求 " back) fail("倒求未还原入量")
    rows=FNR
}
END {
    if (!bridge || n!=6 || matched!=6 || names!=12 || asked!=5 || rows!=9) fail("请核孙子六条、九章第 489 行与五问")
    if (bad) exit 1
    print "粮率对读  孙子 6 条  九章 5 问，另核粟26倒求"
}
' 文本底稿/孙子算经.md 文本底稿/九章算术.md 道码/验用/孙子粮率.应 验例/今有术.tsv 道码/验用/粮率互核.应
