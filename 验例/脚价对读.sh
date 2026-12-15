#!/usr/bin/env bash
# 原行、题表、分题应答三处对字，计算只在道码里做。
set -eu
cd "$(dirname "$0")/.."
awk '
function fail(msg) {
    print FILENAME " 第 " FNR " 行 " msg > "/dev/stderr"
    bad=1
}
function span(i,j,    word) {
    for(;i<=j;i++) word=word book[i]
    return word
}
function answer(i,j,   a,n) {
    n=split(span(i,j),a,"答曰")
    if(n!=2 || !length(a[1]) || !length(a[2])) fail("查原问答首 " i)
    return a[2]
}
function must(lo,hi,text) {
    if(!index(span(lo,hi),text)) fail("请核底稿 " lo "–" hi " 行的「" text "」")
}
BEGIN {
    split("夏04正 夏04水腳 夏04積疊 夏05腳 折布為絹",labels," ")
    clue["夏04"]="置一百五十文加水腳一十八文又加積疊一文得一百六十九文為法"
    clue["夏05"]="列腳錢一百八十文并入價錢三百六十文得五百四十文為法"
    clue["夏06"]="又置一百三十文加腳一十三文得一百四十三文為法"
    clue["夏07"]="以一貫文加一十七文七分為一貫一十七文七分為法除之得正錢數"
    clue["夏08"]="置錢數下置一貫文又加腳十文為法除之得正數卻減都錢餘即腳錢"
    clue["夏09"]="術曰先置原錢折半六除是正錢數將正錢二因即得腳又術但置錢數身外減二得正倍之得腳"
    clue["夏10"]="術曰先置米數以一斗三合除之得正米以三因之得腳米"
}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if (FNR>=95 && FNR<=684) book[FNR]=$0
    next
}
FILENAME=="验例/定脚价术.tsv" {
    if(FNR==1) next
    split($0,t,"\t")
    id=t[1]
    if(!(id in clue) || names[id]++) fail("查定脚价七题 " id)
    split(t[4],p,"-")
    must(p[1],p[2],clue[id])
    split(t[3],p,"-")
    if(answer(p[1],p[2])!=t[6]) fail("原答有异 " id)
    ++seen
    next
}
FILENAME=="道码/验用/脚价逐位.应" {
    if(FNR<=5) {
        if(NF!=6 || $1!=labels[FNR]) fail("请核逐笔算草列数或次序")
        if(FNR<=3 && !index(answer(400,407),$6)) fail("请核租布尾数")
        if(FNR==4 && !index(answer(425,428),$6)) fail("请核布脚尾数")
        if(FNR==5 && !index(answer(435,438),$6)) fail("请核折绢尾数")
    } else if(FNR==6 && $0!=answer(435,438)) fail("请核折布为绢")
    else if(FNR==7 && $0!=answer(562,563)) fail("请核丈尺寸之脚")
    else if(FNR==8 && $0!=answer(566,567)) fail("请核丈尺寸之价")
    else if(FNR==9 && $0!="rc0") fail("逐位须止于退出码")
    detail=FNR
    next
}
FILENAME=="道码/验用/脚价异数.应" {
    if(FNR==2 && ($1!="绢题依答" || $3!=answer(546,550))) fail("绢题须保留原答")
    if(FNR==5 && ($1!="米题依答" || $3!=answer(681,683))) fail("米题须保留原答")
    if(FNR==7 && $0!="rc0") fail("异数须止于退出码")
    diff=FNR
}
END {
    if(seen!=7 || detail!=9 || diff!=7 || book[399]!="定腳價") fail("核七问、题名与另卷行数")
    must(97,98,"四丈為一匹五丈為一端")
    must(99,101,"十勺為一合十合為一升十升為一斗十斗為一斛")
    must(445,446,"每斗腳一十三文竝於身内抽充時估斗别一百三十文")
    must(450,450,"置米數以每石一百三十文乘之為實")
    must(435,437,"其絹匹價三貫八百七十文其布端價二貫六百文")
    must(441,442,"進位四因之得一十一萬九千七百六十")
    must(546,548,"今有絹一千二百二十五匹三丈七尺五寸欲送州每匹一十五文充腳竝於身内抽給其絹時估每匹一貫一百文")
    must(551,552,"乘得一千六百七十八貫五百三十一文二分五氂")
    must(553,555,"不盡四百五十六文二分五氂進位四因之得一萬八千二百五十")
    must(557,558,"得二萬二千八百八十九文六氂二毫半")
    must(559,560,"不盡五百八十九文六氂二毫半進位四因之得二萬三千五百六十二文半")
    must(562,562,"今有絹一匹當腳一十五文")
    must(566,566,"今有絹一匹直一貫一百文")
    must(681,682,"今有米三千四百五十六斛每斗身内抽二升充腳")
    must(684,684,"術曰先置米數去二得正米以二因退位得腳米")
    if(bad) exit 1
    print "脚价对读  正文 7 问  折布与丈尺寸 3 问另验  绢、米 2 问异数待校"
}
' 文本底稿/夏侯陽算經.md 验例/定脚价术.tsv 道码/验用/脚价逐位.应 道码/验用/脚价异数.应
