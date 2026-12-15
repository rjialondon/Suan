#!/usr/bin/env bash
# 只核书、题首与字。分丝、计钱和余数全由道码运行。
set -eu
cd "$(dirname "$0")/.."
for book in 文本底稿/{五曹算經,夏侯陽算經,孙子算经}.md; do
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$book")
    else actual=$(shasum -a 256 "$book"); fi
    grep -Fxq "$actual" 底稿.sha256 || { echo "金曹对读  $book 指纹有异" >&2; exit 1; }
done
awk '
function fail(s){print "金曹对读  " s > "/dev/stderr";bad=1}
function take(b,lo,hi,   t,x,a,i) {
    for(i=lo;i<=hi;i++)t=t src[b,i]
    if(t!~/^今有/ || split(t,x,"術曰")!=2 || !length(x[2]) || split(x[1],a,"答曰")!=2 || !length(a[2]))fail("问答或算草 " b lo)
    return a[2]
}
FILENAME=="文本底稿/五曹算經.md" {
    src["五",FNR]=$0
    if(FNR>=337 && /^今有/)start[++countq]=FNR
    next
}
FILENAME=="文本底稿/夏侯陽算經.md" {src["夏",FNR]=$0;next}
FILENAME=="文本底稿/孙子算经.md" {src["孙",FNR]=$0;next}
FILENAME=="验例/金曹十问.md" {
    if($0!~/^\| [0-9]+ \|/)next
    ++rows
    if(split($0,a,/ *\| */)!=6 || a[2]!=rows || sub(/^\[[^]]+\]/,"",a[3])!=1 ||
        a[3]!="(../文本底稿/五曹算經.md#L" start[rows] ")" ||
        a[5]!="[第" rows "行](../道码/验用/金曹.应#L" rows ")")fail("索引 " rows)
    next
}
FILENAME=="道码/验用/金曹.应" {gold[FNR]=$0;gn=FNR;next}
FILENAME=="道码/验用/金曹互读.应" {alt[FNR]=$0;an=FNR;next}
FILENAME=="道码/验用/称轻重.应" {if(FNR==1)silk=$0;next}
FILENAME=="道码/验用/说诸分.应" {old[$1]=$2}
END {
    if(src["五",337]!="金曹" || src["五",392]!="五曹算經卷五" || countq!=10 || rows!=10 ||
        gn!=11 || gold[11]!="rc0" || an!=5 || alt[5]!="rc0")fail("卷界、十问或互读行")
    start[11]=392
    for(i=1;i<=10;i++)if(take("五",start[i],start[i+1]-1)!=gold[i])fail("原答 " start[i])
    wt=src["孙",74] src["孙",75]
    other=src["夏",102] src["夏",103] src["夏",104]
    if(sub(/^金曹云/,"",other)!=1 || sub(/於/,"于",other)!=1 ||
        gsub(/斤/,"觔",other)!=2 || wt!=other)fail("孙子与夏侯阳的权制")
    if(silk!=gold[1] || silk!=take("夏",463,470))fail("五百六十五户")
    cloth=gold[5]
    if(sub(/疋$/,"匹",cloth)!=1 || cloth!=old[523] || cloth!=take("夏",523,525))fail("丝换绢")
    if(alt[1]!=old[512] || alt[1]!=take("夏",512,515))fail("丈尺与寸价")
    if(alt[2]!=old[519] || alt[2]!=take("夏",519,522))fail("五十人分金")
    if(bad)exit 1
    print "金曹对读  原书 10 问  旁核夏侯阳 4 问与孙子权制"
}
' 文本底稿/{五曹算經,夏侯陽算經,孙子算经}.md 验例/金曹十问.md 道码/验用/{金曹,金曹互读,称轻重,说诸分}.应
