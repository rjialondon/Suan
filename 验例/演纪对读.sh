#!/usr/bin/env bash
# 只比字。四位及以上的逐位长数可跨行。始终加文字前缀比较，绝不用宿主数值近似比较末几位。
set -eu
base=$(cd "$(dirname "$0")" && pwd)
cd "$base"
LC_ALL=C awk '
function err(why) {
    print "演纪对读 " FILENAME " 第 " FNR " 行 " why > "/dev/stderr"
    bad=1
    exit 1
}
function digits(s,group,   a,n,i) {
    gsub(/　/,"",s)
    gsub(/○/,"0",s); gsub(/一/,"1",s); gsub(/二/,"2",s); gsub(/三/,"3",s)
    gsub(/四/,"4",s); gsub(/五/,"5",s); gsub(/六/,"6",s); gsub(/七/,"7",s)
    gsub(/八/,"8",s); gsub(/九/,"9",s)
    n=split(s,a,/[^0-9]+/)
    for (i=1;i<=n;i++) if (length(a[i])>=4) {
        order[++positions]=group
        source[positions]="数" a[i]
    }
}
FILENAME==ARGV[1] {
    if (FNR>=361 && FNR<=383) {
        if (FNR==361 && !sub(/^答曰/,"")) err("未见答首")
        book[FNR]=$0
    }
    if (FNR>=420 && FNR<=437) second=second $0
    if (FNR>=438 && FNR<=476) third=third $0
    next
}
FILENAME==ARGV[2] {
    if (FNR==1) {
        if ($0!="底稿行\t原辞\t照字记数\t核法") err("列名有异")
        next
    }
    if (split($0,t,"\t")!=4 || ("行" t[1])!=("行" (360+FNR-1)) ||
        t[2]!=book[t[1]] || t[3]!~/^[0-9]+$/ || t[4]=="") err("原辞、行号或栏数有异")
    row[++rows]=t[2] " 数" t[3]
    next
}
FILENAME==ARGV[3] {
    items=FNR
    last=$0
    if (FNR<=rows && (NF!=4 || ($1 " 数" $2)!=row[FNR])) err("应答与照录不合")
    if (FNR<=rows && ($1 " 数" $2)==($3 " 数" $4)) same++
    if (FNR==rows && ($1 " 数" $2)==($3 " 数" $4)) err("末答差异须单列")
    next
}
FILENAME==ARGV[4] {
    if (FNR==1) {
        if ($0!="所在\t术位\t逐位原数\t依式预验") err("列名有异")
        digits(second,"又法"); digits(third,"三法")
        next
    }
    ++k
    if (split($0,t,"\t")!=4 || t[1]!=order[k] || t[2]=="" ||
        ("数" t[3])!=source[k] || t[4]!~/^[0-9]+$/) err("逐位数与底稿位置不合")
    want[k]=t[1] " " t[2] " 数" t[4]
    if (("数" t[3])!=("数" t[4])) diff[t[1]]++
    next
}
FILENAME==ARGV[5] && FNR<=k {
    if (NF!=3 || ($1 " " $2 " 数" $3)!=want[FNR]) err("长数应答与预验不合")
    next
}
END {
    if (bad) exit 1
    if (items!=rows+10 || last!="rc0") {
        print "演纪对读 " ARGV[3] " 二十三事应答缺行或收尾有异" > "/dev/stderr"
        exit 1
    }
    if (rows!=23 || same!=22 || positions!=44 || k!=positions || FNR!=k+2 || $0!="rc0" ||
        diff["又法"]!=6 || diff["三法"]!=0) err("二十三事或逐位数的登记数量有异")
    print "演纪对读  原答 23 项  逐位数 44 处  末答和又法六处另存"
}
' ../文本底稿/数书九章.md 待校/演纪.tsv ../道码/验用/演纪二十三事.应 待校/演纪长数.tsv ../道码/验用/演纪长数.应
