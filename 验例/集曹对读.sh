#!/usr/bin/env bash
# 核卷界、答辞与算草中的字。数值运算留在道码。
set -eu
cd "$(dirname "$0")/.."
for book in 文本底稿/{五曹算經,九章算术,夏侯陽算經}.md; do
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$book")
    else actual=$(shasum -a 256 "$book"); fi
    grep -Fxq "$actual" 底稿.sha256 || { echo "集曹对读  $book 指纹有异" >&2; exit 1; }
done
bash 验例/粟米连读.sh >/dev/null
awk '
function fail(s){print "集曹对读  " s > "/dev/stderr";bad=1}
function answer(lo,hi,   i,t,a,x) {
    for(i=lo;i<hi;i++)t=t book[i]
    if(t!~/^(今有|又有)/ || split(t,x,"術曰")!=2 || !length(x[2]) ||
       split(x[1],a,"答曰")!=2 || !length(a[2]))fail("问、答或术 " lo)
    return a[2]
}
FILENAME=="文本底稿/五曹算經.md" {
    book[FNR]=$0
    if(FNR>206 && FNR<261 && /^(今有|又有)/)first[++n]=FNR
    next
}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if(FNR>=530 && FNR<=532)hen=hen $0
    next
}
FILENAME=="验例/集曹十四问.md" {
    if($0!~/^\| [0-9]+ \|/)next
    ++rows
    if(split($0,a,/ *\| */)!=6 || a[2]!=rows || sub(/^\[[^]]+\]/,"",a[3])!=1 ||
       a[3]!="(../文本底稿/五曹算經.md#L" first[rows] ")" ||
       a[5]!="[第" rows "行](../道码/验用/集曹.应#L" rows ")")fail("索引 " rows)
    next
}
FILENAME=="道码/验用/集曹.应"{key[FNR]=$0;nk=FNR;next}
FILENAME=="道码/验用/集曹另问.应"{extra[FNR]=$0;ne=FNR;next}
FILENAME=="道码/验用/说诸分.应" && $1==530{prior=$2;hits++}
END {
    if(book[205]!="五曹算經卷三" || book[206]!="集曹" || book[261]!="五曹算經卷三" ||
       n!=14 || rows!=n || nk!=15 || key[15]!="rc0" || ne!=9 || extra[9]!="rc0")fail("卷界或行数")
    first[15]=261
    for(i=1;i<=14;i++)if(key[i]!=answer(first[i],first[i+1]))fail("原答 " first[i])
    if(book[226]!="八千除之即得" || key[5]!="三百五十斛")fail("换麦异数须并存")
    if(split(hen,x,"答曰")!=2 || split(x[2],a,"術曰")!=2 || hits!=1 ||
        a[1]!=extra[8] || prior!=extra[8] || extra[8]!="得雞" key[14])fail("雉、鸡答辞")
    if(bad)exit 1
    print "集曹对读  十四问答  九章米率  夏侯阳买鸡  换麦算草另核"
}
' 文本底稿/{五曹算經,夏侯陽算經}.md 验例/集曹十四问.md 道码/验用/{集曹,集曹另问,说诸分}.应
