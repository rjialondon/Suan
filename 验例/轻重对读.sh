#!/usr/bin/env bash
# 只核题首、权制、原答及几处前后相承的字。数由道码卷另算。
set -eu
cd "$(dirname "$0")/.."
awk '
function fail(s){print "轻重对读  " s > "/dev/stderr"; bad=1}
function span(i,j,    t){for(;i<=j;i++) t=t src[i];return t}
function readq(i,j,k,    d,a) {
    if (src[i] !~ /^今有/ || split(span(i,j),d,"術曰")!=2 || d[2]=="") fail("问与术 " i)
    if (split(d[1],a,"答曰")!=2 || !length(a[2])) fail("答首 " i)
    q[k]=a[1]
    if(a[2]!=answer[k]) fail("原答 " i)
    rule[k]=d[2]
}
FNR==NR {src[FNR]=$0;next}
{answer[FNR]=$0;n=FNR}
END {
    if(n!=8 || answer[8]!="rc0" || src[462]!="稱輕重") fail("篇题或行数")
    if(span(102,104)!="金曹云稱之所起起於黍十黍為一絫十絫為一銖二十四銖為一兩十六兩為一斤三十斤為一鈞四鈞為一石") fail("权制")
    readq(463,470,1);readq(471,478,2);readq(479,481,3);readq(482,485,4)
    readq(486,489,5);readq(490,492,6);readq(493,500,7)
    if(index(q[4],"今有" answer[3])!=1 || index(q[6],"今有" answer[5])!=1 ||
        index(q[5],"今有鋼鐵" answer[6])!=1) fail("铁题前后相接")
    if(q[2]!="今有丁一千八百六十五人人納絲一斤一十三兩一十七銖問絲幾何" ||
        q[7]!="今有官銀三千四百六十二斤一十四兩一銖充賞賜兵一千八百六十五人問人得幾何" ||
        !index(rule[2],"一百三十二萬九千七百四十五銖") ||
        !index(rule[7],"一百三十二萬九千七百四十五銖")) fail("丝银同数")
    if(bad)exit 1
    print "轻重对读  权制、七问答辞、铁题相承与丝银同数"
}
' 文本底稿/夏侯陽算經.md 道码/验用/称轻重.应
