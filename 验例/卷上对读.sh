#!/usr/bin/env bash
# 只查问首、书答和答辞落点。仓曹方窖的两处截取各留一行，均不得充作原答。
set -eu
cd "$(dirname "$0")/.."
for book in 文本底稿/{夏侯陽算經,五曹算經,孙子算经,九章算术}.md; do
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$book")
    else actual=$(shasum -a 256 "$book"); fi
    grep -Fxq "$actual" 底稿.sha256 || { echo "卷上对读  $book 指纹有异" >&2; exit 1; }
done
awk '
function fail(s){print "卷上对读  " s > "/dev/stderr";bad=1}
function take(b,lo,hi,   t,a,i,k) {
    for(i=lo;i<=hi;i++)t=t src[b,i]
    ++countq[b]
    k=b SUBSEP countq[b]
    if(!index(t,"術曰") || split(substr(t,1,index(t,"術曰")-1),a,"答曰")!=2 || !length(a[2]))fail("答或术 " b lo)
    ans[k]=a[2]
    if(first[k]!=lo)fail("问首 " b lo)
}
function readq(b) {
    src[b,FNR]=$0
    if(/^(今有|又有)/)first[b,++qn[b]]=FNR
}
FILENAME=="文本底稿/夏侯陽算經.md" {if(FNR>=63 && FNR<=278)readq("夏");next}
FILENAME=="文本底稿/五曹算經.md" {if(FNR>=265 && FNR<=331)readq("五");next}
FILENAME=="文本底稿/孙子算经.md" {if(FNR>=311 && FNR<=329)readq("孙");next}
FILENAME=="验例/夏侯阳卷上.md" {
    if(FNR==1) {
        take("夏",135,138);take("夏",139,142);take("夏",143,146);take("夏",147,151);take("夏",152,162);take("夏",163,172)
        take("夏",236,248);take("夏",261,270);take("夏",271,275)
        take("五",268,270);take("五",271,274);take("五",275,278);take("五",279,281);take("五",282,286);take("五",287,290)
        take("五",291,306);take("五",307,311);take("五",312,316);take("五",317,321);take("五",322,326);take("五",327,331)
        take("孙",311,317);take("孙",318,323);take("孙",324,329)
    }
    if($0!~/^\| [0-9]+ \|/)next
    ++rows
    if(split($0,a,/ *\| */)!=7 || a[2]!=rows)fail("次序 " rows)
    lo=first["夏",rows]
    if(sub(/^\[[^]]+\]/,"",a[3])!=1 || a[3]!="(../文本底稿/夏侯陽算經.md#L" lo ")")fail("问首 " lo)
    title=(rows<=6?"校斛术":"积步变米")
    f="道码/" (rows<=6?"验/":"验用/") title
    if(a[4]!="[" title "](../" f ".dao)" || a[6]!=(rows<=6?"入表":"另验"))fail("验卷或归处 " lo)
    line=(rows<=6?rows:rows-6)
    p=f ".应#L" line
    if(a[5]!="[第" line "行](../" p ")")fail("答辞位置 " lo)
    wanted[p]=rows
    next
}
{
    if(done[FILENAME])fail("尾行之后仍有字 " FILENAME)
    if($0=="rc0"){done[FILENAME]=1;files++;next}
    p=FILENAME "#L" FNR
    if(p in wanted) {
        if(wanted[p]<=6 && ($1!=sprintf("夏%02d",FNR+17) || NF!=3))fail("题号 " p)
        if((wanted[p]<=6?$3:$0)!=ans["夏",wanted[p]])fail("夏侯阳 " p)
        x++
    } else if(FILENAME=="道码/验用/仓曹.应") {
        if(FNR==6 || FNR==7) {
            if(ans["五",6]!="四百八十一斛四斗竒七寸八分")fail("仓曹方窖原答")
            if($0!=(FNR==6?"方窖取斛 四百八十一斛竒七寸八分":"方窖取斗 四百八十一斛四斗竒一寸三分二氂"))fail("方窖异读 " p)
            alt++
        } else {
            if($0!=ans["五",(FNR>7?FNR-1:FNR)])fail("仓曹 " p)
            w++
        }
    } else if(FILENAME=="道码/验用/孙子三窖.应"){
        if($0!=ans["孙",FNR])fail("孙子 " p)
        z++
    } else fail("多出答辞 " p)
}
END {
    if(qn["夏"]!=9 || qn["五"]!=12 || qn["孙"]!=3 || files!=4 || rows!=9 || x!=9 || w!=11 || alt!=2 || z!=3)fail("卷界、题数或尾行")
    if(bad)exit 1
    print "夏侯阳卷上  9 问逐一定位  入表 6 问  另验 3 问"
    print "斛法旁读  仓曹 11 问合答，方窖 1 问留两读  孙子三窖 3 问合答"
}
' 文本底稿/{夏侯陽算經,五曹算經,孙子算经}.md 验例/夏侯阳卷上.md 道码/验/校斛术.应 \
    道码/验用/{积步变米,仓曹,孙子三窖}.应
