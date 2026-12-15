#!/usr/bin/env bash
# 此处只读字与位置。卷中另验题不进五书题表，题中数与草辞一并随底稿校验。
set -eu
cd "$(dirname "$0")/.."
book=文本底稿/夏侯陽算經.md
if command -v sha256sum >/dev/null; then actual=$(sha256sum "$book")
else actual=$(shasum -a 256 "$book"); fi
grep -Fxq "$actual" 底稿.sha256 || { echo '卷中对读  夏侯阳底稿指纹有异' >&2; exit 1; }
awk '
function fail(s){print "卷中对读  " s > "/dev/stderr";bad=1}
function closeq(   a,t) {
    if(!start)return
    if(!index(text,"術曰"))fail("未见术 " start)
    t=substr(text,1,index(text,"術曰")-1)
    if(split(t,a,"答曰")!=2 || !length(a[1]) || !length(a[2]))fail("未见答 " start)
    t=a[2]
    if(start==294 && sub(/\(案二合原本訛作三合今改正\)$/,"",t)!=1)fail("上田夹注")
    source[++total]=start
    ans[start]=t
    kind[start]=chapter
    amount[chapter]++
    start=0
}
BEGIN {
    sec[280]="求地稅";sec[336]="分祿料";sec[364]="計給糧";sec[399]="定腳價";sec[462]="稱輕重"
    name[280]="求地税";name[336]="分禄料";name[364]="计给粮";name[399]="定脚价术";name[462]="称轻重"
    expect[280]=6;expect[336]=2;expect[364]=9;expect[399]=5;expect[462]=7
}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if(FNR==279 && $0=="夏侯陽算經卷中")middle=1
    if(FNR==504 && $0=="夏侯陽算經卷下")following=1
    if(FNR>=280 && FNR<=500) {
        if(FNR in sec){
            closeq()
            chapter=FNR
            if($0!=sec[chapter])fail("节题 " chapter)
            next
        }
        if(/^今有/){closeq();start=FNR;text=""}
        text=text $0
    }
    next
}
FILENAME=="验例/夏侯阳卷中.md" {
    if(FNR==1)closeq()
    if($0!~/^\| [0-9]+ \|/)next
    ++rows
    if(split($0,a,/ *\| */)!=7 || a[2]!=rows)fail("次序 " rows)
    lo=source[rows]
    if(sub(/^\[[^]]+\]/,"",a[3])!=1 || a[3]!="(../文本底稿/夏侯陽算經.md#L" lo ")")fail("问首 " lo)
    part=kind[lo]
    title=name[part]
    line=++at[part]
    if(lo==435){title="脚价逐位";line=6;at[part]--}
    mode=(title=="定脚价术" ? "入表":"另验")
    f="道码/" (mode=="入表"?"验/":"验用/") title
    if(a[4]!="[" title "](../" f ".dao)" || a[6]!=mode)fail("验卷或归处 " lo)
    p=f ".应#L" line
    if(a[5]!="[第" line "行](../" p ")" || (p in wanted))fail("答辞位置 " lo)
    wanted[p]=lo
    count[mode]++
    next
}
{
    p=FILENAME "#L" FNR
    if(!(p in wanted))next
    lo=wanted[p]
    if(FILENAME=="道码/验/定脚价术.应"){
        if($1!=sprintf("夏%02d",FNR+3))fail("题号 " lo)
        answer=$3
    }else answer=$0
    if(answer!=ans[lo])fail(lo " 原答与 " p " 有异")
    found++
}
END {
    for(i in expect)if(amount[i]!=expect[i])fail("节内题数 " sec[i])
    if(!middle || !following || total!=29 || rows!=total || found!=rows || count["入表"]!=4 || count["另验"]!=25)fail("卷界或题数")
    if(bad)exit 1
    print "夏侯阳卷中  29 问逐一定位  入表 4 问  另验 25 问"
}
' "$book" 验例/夏侯阳卷中.md 道码/验用/求地税.应 道码/验用/分禄料.应 \
    道码/验用/计给粮.应 道码/验/定脚价术.应 道码/验用/脚价逐位.应 道码/验用/称轻重.应
