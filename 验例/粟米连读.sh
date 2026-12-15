#!/usr/bin/env bash
# 只对照文、名、位与已有数串。数词释读由人核定，折升换率由道码复验。
set -eu
cd "$(dirname "$0")/.."
awk -F '\t' '
function fail(msg) {
    print FILENAME " 第 " FNR " 行 " msg > "/dev/stderr"
    bad=1
}
function pairstr(a,b) { return b=="1"?a:a "/" b }
function unquote(s) { gsub(/^"|"$/,"",s); return s }
function lineart(span,   k,a,n,s) {
    n=split(span,a,/-/)
    if (n==1) a[2]=a[1]
    for (k=a[1]+0;k<=a[2];k++) s=s book[k]
    sub(/\(.*/,"",s)
    return s
}
FILENAME=="文本底稿/九章算术.md" {book[FNR]=$0;next}
FILENAME=="率/粟米.tsv" {
    if (FNR==1) next
    if (NF!=5 || $1=="" || ($1 in ratio) || $4<457 || $4>465 ||
        $5!=book[$4] || !index($5,$1) || $2!~/^[1-9][0-9]*$/ || $3!~/^[1-9][0-9]*$/)
        fail("物名、子母、底稿原行或行号不合")
    seq[++r]=$1
    ratio[$1]=$2 " " $3
    next
}
FILENAME=="验例/今有术.tsv" {
    if (FNR==1) next
    if (NF!=17 || ($1 in ask) || !($2 in ratio) || !($3 in ratio) ||
        !index($10,"欲爲" $3) || !index($10,$2) || index($11,"爲" $3)!=1)
        fail("请核 " $1 " 的所有与所求")
    id[++n]=$1
    ask[$1]=$2
    want[$1]=$3
    q[n]="九章 · " $8 "</dt><dd>" $10 "<br>" $11 "</dd>"
    legend[n]="术 · " $9 "</dt><dd>" lineart($9) "</dd>"
    label[n]=$1 "</span><strong>" $2 " 求 " $3 "</strong>"
    value[n]=pairstr($4,$5) " 升 <i>→</i> " pairstr($6,$7) " 升"
    next
}
FILENAME=="道码/验/今有术.dao" {
    if ($0!~/^[[:space:]]*召[[:space:]]+验一题[[:space:]]/) next
    width=split($0,f," ")
    key=unquote(f[3])
    call++
    if (width!=14 || key!=id[call] || unquote(f[4])!=want[key] ||
        f[9] " " f[10]!=ratio[ask[key]] || f[11] " " f[12]!=ratio[want[key]])
        fail("请核 " key " 的验卷物名与两率")
    next
}
FILENAME=="道码/验用/粟米通率.dao" {
    if (index($0,"小畜 \"诸物\" ")==1) {
        width=split($0,f," ")
        for (k=3;k<=width;k++) {
            placed++
            if (order[placed]!=f[k]) fail("通率位次不合 " placed)
        }
        next
    }
    if ($0!~/^小畜 "物/) next
    width=split($0,f," ")
    name=unquote(f[3])
    order[++m]=f[2]
    gsub(/"/,"",order[m])
    if (width!=5 || name!=seq[m] || f[4] " " f[5]!=ratio[name] || seen[order[m]]++)
        fail("通率列与率表不合 " name)
    next
}
FILENAME=="开卷.html" {
    if (index($0,"<details id=\"p")) {
        card++
        if (!index($0,"<details id=\"p" card "\"")) fail("开卷序号不合")
    }
    if (index($0,"<summary>")) {
        if (card!=++labels || !index($0,label[card]) || !index($0,value[card])) fail("题名或入答数串不合 " id[card])
    }
    if (index($0,"<dt>九章 · ")) {
        if (card!=++asked || !index($0,q[card])) fail("问答不合 " id[card])
    }
    if (index($0,"<dt>术 · ")) {
        if (card!=++arts || !index($0,legend[card])) fail("题下术文不合 " id[card])
    }
}
END {
    if (m!=20 || placed!=m || r!=20 || n!=31 || call!=n || card!=n || labels!=n || asked!=n || arts!=n)
        fail("须对上二十物、三十一问、验卷和开卷页")
    if (bad) exit 1
    print "粟米连读  " r " 物  " n " 问"
}
' 文本底稿/九章算术.md 率/粟米.tsv 验例/今有术.tsv 道码/验/今有术.dao 道码/验用/粟米通率.dao 开卷.html
