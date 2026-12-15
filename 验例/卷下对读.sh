#!/usr/bin/env bash
# 从底稿分问，逐条找登记的道码卷和应答行。只查字与位置，绝不在此算题。
set -eu
cd "$(dirname "$0")/.."
awk '
function fail(s) {print "卷下对读  " s > "/dev/stderr"; bad=1}
function closeq(    d,a,n,t) {
    if(!start) return
    n=split(text,d,"術曰")
    if(n!=2 || d[2]=="") fail(start " 请查术首")
    if(split(d[1],a,"答曰")!=2 || !length(a[1]) || !length(a[2])) fail(start " 请查答首")
    t=a[2]
    if(start==537 && sub(/一百三十\)\(五文在/,"一百三十五文在",t)!=1) fail("跨行夹注请复核")
    source[++total]=start
    ans[start]=t
}
function linkpath(s) {
    sub(/^ *\[[^]]*\]\(\.\.\//,"",s)
    sub(/\) *$/,"",s)
    return s
}
function field(s){sub(/^ */,"",s);sub(/ *$/,"",s);return s}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if(FNR==504 && $0=="夏侯陽算經卷下") present=1
    if(FNR==505 && $0=="說諸分") title=1
    if(FNR>=506) {
        if(/^今有/) {closeq();start=FNR;text=""}
        text=text $0
    }
    next
}
FILENAME=="验例/夏侯阳卷下.md" {
    if(FNR==1) closeq()
    if($0 !~ /^\| [0-9]+ \|/) next
    if(split($0,a,/\|/)!=7 || field(a[2])!=++rows) fail("表格次序 " rows)
    lo=source[rows]
    if(linkpath(a[3])!="文本底稿/夏侯陽算經.md#L" lo) fail("问首行 " lo)
    file=linkpath(a[4])
    if(sub(/\.dao$/,"",file)!=1) fail("非验卷 " file)
    p=linkpath(a[5])
    if(split(p,b,"#L")!=2 || b[1]!=file ".应" || b[2]!~/^[1-9][0-9]*$/) fail("答辞定位 " p)
    if(field(a[5])!="[第" b[2] "行](../" p ")") fail("答辞行号 " p)
    if(used[p]++) fail("一答两用 " p)
    mode=field(a[6])
    if(lo==546 || lo==681) {
        if(mode!="待校" || file!="道码/验用/脚价异数") fail("异数未单列 " lo)
    } else if(file ~ /^道码\/验\//) {
        if(mode!="入表") fail("入表标记 " lo)
    } else if(mode!="另验") fail("另验标记 " lo)
    count[mode]++
    wanted[p]=lo
    next
}
{
    p=FILENAME "#L" FNR
    if(!(p in wanted)) next
    lo=wanted[p]
    if(FILENAME=="道码/验用/说诸分.应") {
        if($1!=lo || NF!=2) fail("补题号 " lo)
        answer=$2
    } else if(FILENAME=="道码/验用/脚价逐位.应") answer=$0
    else if(FILENAME=="道码/验用/布绢省算.应") answer=$2
    else if(FILENAME=="道码/验用/脚价异数.应") {
        if((lo==546 && $1!="绢题依答") || (lo==681 && $1!="米题依答")) fail("异数取错行 " lo)
        answer=$3
    } else if(FILENAME ~ /^道码\/验\// && $1 ~ /^夏[0-9][0-9]$/) answer=$3
    else fail("验卷未识 " p)
    if(answer!=ans[lo]) fail(lo " 原答与 " p " 有异")
    ++found
}
END {
    if(!present || !title || total!=44 || rows!=total || found!=rows) fail("原问 " total " 登记 " rows " 找到 " found)
    if(count["入表"]!=13 || count["另验"]!=29 || count["待校"]!=2) fail("入表、另验、待校数不合")
    if(bad) exit 1
    print "夏侯阳卷下  44 问逐一定位  入表 13 问  另验 29 问  异数待校 2 问"
}
' 文本底稿/夏侯陽算經.md 验例/夏侯阳卷下.md \
    道码/验/损益术.应 道码/验/定脚价术.应 道码/验/进退位术.应 \
    道码/验用/说诸分.应 道码/验用/布绢省算.应 道码/验用/脚价逐位.应 道码/验用/脚价异数.应
