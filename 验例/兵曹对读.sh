#!/usr/bin/env bash
# 仅校原字、卷界和索引。进率、余尺、大小积均由道码复算。
set -eu
cd "$(dirname "$0")/.."
for book in 文本底稿/{五曹算經,夏侯陽算經,孙子算经}.md; do
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$book")
    else actual=$(shasum -a 256 "$book"); fi
    grep -Fxq "$actual" 底稿.sha256 || { echo "兵曹对读  $book 指纹有异" >&2; exit 1; }
done
awk '
function fail(s){print "兵曹对读  " s > "/dev/stderr";bad=1}
function answer(b,lo,hi,   i,t,a,x) {
    for(i=lo;i<hi;i++)t=t src[b,i]
    if(t!~/^今有/ || split(t,x,"術曰")!=2 || !length(x[2]) ||
       split(x[1],a,"答曰")!=2 || !length(a[2]))fail("问、答或术 " lo)
    return a[2]
}
FILENAME=="文本底稿/五曹算經.md" {
    src["五",FNR]=$0
    if(FNR>149 && FNR<201 && /^今有/)first[++n]=FNR
    next
}
FILENAME=="文本底稿/夏侯陽算經.md" {src["夏",FNR]=$0;next}
FILENAME=="文本底稿/孙子算经.md" {src["孙",FNR]=$0;next}
FILENAME=="验例/兵曹十二问.md" {
    if($0!~/^\| [0-9]+ \|/)next
    ++rows
    if(split($0,a,/ *\| */)!=6 || a[2]!=rows || sub(/^\[[^]]+\]/,"",a[3])!=1 ||
       a[3]!="(../文本底稿/五曹算經.md#L" first[rows] ")" ||
       a[5]!="[第" rows "行](../道码/验用/兵曹.应#L" rows ")")fail("索引 " rows)
    next
}
FILENAME=="道码/验用/兵曹.应"{key[FNR]=$0;nk=FNR;next}
FILENAME=="道码/验用/布绢省算.应"{old[$1]=$2}
END {
    if(src["五",148]!="五曹算經卷二" || src["五",149]!="兵曹" || src["五",201]!="五曹算經卷二" ||
       n!=12 || rows!=12 || nk!=13 || key[13]!="rc0")fail("卷界或行数")
    first[13]=201
    for(i=1;i<=12;i++) {
        raw=answer("五",first[i],first[i+1])
        if(i==7) {
            if(raw!="二千二百七十五疋竒三文" || key[i]!="二千二百七十五疋竒三丈")
                fail("给绢原字与按尺还丈须并存")
        } else if(raw!=key[i])fail("原答 " first[i])
    }
    if(index(src["五",172],"(案原本訛作以絹二丈尺八寸乘之今改正)")!=length("之")+1)fail("校语")
    if(src["五",168]!~/以五十尺除之/ || src["五",173]!~/以四十尺除之/ ||
       src["夏",97]!~/四丈為一匹五丈為一端/ || src["孙",71]!~/五十引為一端/)fail("端匹原字")
    if(answer("夏",601,604)!=old["布積尺"] || answer("夏",610,613)!=old["絹積尺"])fail("积尺两问")
    if(bad)exit 1
    print "兵曹对读  十二问原答  十一问合字  给绢原作三文，按尺得三丈  三书端匹另核"
}
' 文本底稿/{五曹算經,夏侯陽算經,孙子算经}.md 验例/兵曹十二问.md 道码/验用/{兵曹,布绢省算}.应
