#!/usr/bin/env bash
# 对字、对出处。分数、答辞、图中每一管的格数都由道码计算。
set -eu
cd "$(dirname "$0")/.."
awk '
function fail(msg) {
    print FILENAME " 第 " FNR " 行 " msg > "/dev/stderr"
    bad=1
}
BEGIN {
    split("488 495 498 500 503 507 511 516 521 527 533 540",at," ")
    split("盈01 重04 重05",order," ")
    act["孙04"]="術曰置粟二千三百七十四斛以一斛三升乘之即得"
    act["孙05"]="術曰置三十六萬九千九百八十斛七斗以三升乘之得一年之耗又以九乘之即九年之耗"
    act["孙06"]="術曰置餘米一斗五升以六乘之得九斗以二除之得四斗五升以四乘之得一斛八斗以三除之即得"
    act["夏01"]="術曰置米數以七因八除得數返求米以八因七除"
    act["夏02"]="術曰置米數以九因八除之若求元數八因九除之"
    act["夏03"]="術曰先置米數九因退之即得又術但從下内減一亦得"
}
FILENAME=="文本底稿/孙子算经.md" {
    if(FNR>=116 && FNR<=125) raw=raw $0
    if(FNR>=515 && FNR<=548) lines["孙子算经",FNR]=$0
    next
}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if(FNR>=573 && FNR<=676) lines["夏侯陽算經",FNR]=$0
    next
}
FILENAME=="文本底稿/五經算術.md" {
    if(FNR>=488 && FNR<=651) pipe[FNR]=$0
    next
}
FILENAME=="验例/损益术.tsv" {
    if(FNR==1) next
    split($0,t,"\t")
    id=t[1]
    split(t[4],span,"-")
    s=""
    for(i=span[1]; i<=span[2]; i++) s=s lines[t[2],i]
    if(!(id in act) || seen[id]++ || act[id]!=s) fail("请查六问的术草 " id)
    if(id=="孙05") { one=t[9]; nine=t[7] "/" t[8] }
    ++asked
    next
}
FILENAME=="验例/减分术.tsv" {
    split($0,t,"\t")
    if(t[1]=="减01") absolute=t[3] "/" t[4]
    next
}
FILENAME=="验例/盈金术.tsv" || FILENAME=="验例/重今有术.tsv" {
    split($0,t,"\t")
    val[t[1]]=t[6] "/" t[7]
    if(t[1]=="盈01") detail="应取" t[8] "斤 盈金" t[9] "斤"
    if(t[1]=="重04") first=t[8]
    next
}
FILENAME=="道码/验用/十四减.应" {
    if(FNR<=14) {
        if(NF!=3) fail("须有原句、所减和所余")
        phrase=phrase $1
        if(FNR==14 && (raw=="" || raw!=phrase)) fail("十四减须逐句相连，复出孙子第 116–125 行")
    } else if(FNR==15) {
        if($1!="减01" || $2!=absolute) fail("请核减01")
    } else if($0!="rc0") fail("请核十四句与减01的行数")
    rows=FNR
    next
}
FILENAME=="道码/验用/九年仓耗.应" {
    if(FNR<=9 && (NF!=4 || $1!=FNR)) fail("请核年次与三列升数")
    if(FNR==1 && ($2!=one || $3!=one || $4!="0/1")) fail("首年须同耗")
    if(FNR==9 && $2!=nine) fail("按年九倍一列须还孙05的九年之耗")
    if(FNR==10 && $0!="rc0") fail("请核九年退出码")
    years=FNR
    next
}
FILENAME=="道码/验用/损益过关.应" {
    if(FNR<=3 && ($1!=order[FNR] || $2!=val[$1])) fail("请核盈01、重04、重05")
    if(FNR==1 && $3 " " $4!=detail) fail("请核盈金")
    if(FNR==2 && $3!="倒求" first) fail("请核首转")
    if(FNR==4 && $0!="rc0") fail("请核过关退出码")
    gates=FNR
    next
}
FILENAME=="道码/验用/十二管.应" {
    if(FNR<=12) {
        l=at[FNR]
        s=pipe[l] pipe[l+1]
        sub(/^為黃鍾之實以法除之得/,"",s)
        sub(/^損者二乘三除/,"",s)
        sub(/置.*/,"",s)
        if(NF!=3 || $1!=s) fail("管名、上下生或寸辞不合第 " l " 行")
    } else if(FNR==13) {
        if(NF!=6 || $1!="中呂上生執始" || !index(pipe[576],$1)) fail("请核執始来处")
        s=pipe[651]
        sub(/律.*/,"",s)
        if($4!=s) fail("请核執始整实")
    } else if($0!="rc0") fail("请核十二管行数")
    pipes=FNR
}
END {
    if(!index(pipe[494] pipe[495],"上生者三分益一下生者三分損一益者四乘三除損者二乘三除")) fail("请核五經算術 494–495 行")
    if(!index(pipe[573] pipe[574] pipe[575] pipe[576],"黃鍾下生林鍾林鍾上生太蔟太蔟下生南呂南呂上生姑洗姑洗下生應鍾應鍾上生蕤賓蕤賓上生大呂大呂下生夷則夷則上生夾鍾夾鍾下生無射無射上生中呂中呂上生執始")) fail("请核另列的相生次序 573–576 行")
    if(asked!=6 || rows!=16 || years!=10 || gates!=4 || pipes!=14) fail("请核损益所收各行")
    if(bad) exit 1
    print "损益对读  两书术草 6 问  十四减  九年首末  九章 4 问  十二管及執始整实"
}
' 文本底稿/孙子算经.md 文本底稿/夏侯陽算經.md 文本底稿/五經算術.md \
  验例/损益术.tsv 验例/减分术.tsv 验例/盈金术.tsv 验例/重今有术.tsv \
  道码/验用/十四减.应 道码/验用/九年仓耗.应 道码/验用/损益过关.应 道码/验用/十二管.应
