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
    if ($1!=sprintf((n<=20?"今%02d":"粟%02d"),n)) fail("卷二换物次序有异")
    if (n!=22 && (n<12 || n>14)) {
        rr[++nr]=sprintf("粟率%02d",n)
        ri[nr]=$1
        spanOf[nr]=index($9,"-") ? $9 : $9 "-" $9
    } else if (n!=22 && ($2!=ask["今11"] || $9!=spanOf[nr])) fail("菽荅麻麥应同条")
    q[n]="九章 · " $8 "</dt><dd>" $10 "<br>" $11 "</dd>"
    legend[n]="术 · " $9 "</dt><dd>" lineart($9) "</dd>"
    label[n]=$1 "</span><strong>" $2 " 求 " $3 "</strong>"
    value[n]=pairstr($4,$5) " 升 <i>→</i> " pairstr($6,$7) " 升"
    next
}
FILENAME=="验例/粟米之法.tsv" {
    if (FNR==1) next
    key=ri[++rateRows]
    wanted=want[key]
    if (key=="今11") wanted=wanted want["今12"] want["今13"] want["今14"]
    if (NF!=11 || $1!=rr[rateRows] || $2!=spanOf[rateRows] || $7!=ask[key] || $8!=wanted)
        fail("题下两物与换物原问不合 " $1)
    next
}
FILENAME=="道码/验/粟米之法.dao" {
    if ($0~/^[[:space:]]*召[[:space:]]+验一条[[:space:]]/) {
        width=split($0,f," ")
        key=ri[++rateCalls]
        if (width!=5 || unquote(f[3])!=rr[rateCalls] || unquote(f[4])!=ask[key] || unquote(f[5])!=want[key])
            fail("验卷两物与换物原问不合 " key)
    }
    if ($0~/^[[:space:]]*召[[:space:]]+两率[[:space:]]+有物[[:space:]]+"/) {
        width=split($0,f," ")
        if (width!=6 || unquote(f[4])!=want[id[11+(++shared)]]) fail("同条异名有异")
    }
    next
}
FILENAME=="道码/验/今有术.dao" {
    if ($0!~/^[[:space:]]*召[[:space:]]+验一题[[:space:]]/) next
    width=split($0,f," ")
    key=unquote(f[3])
    call++
    if (width!=15 || key!=id[call] || unquote(f[4])!=ask[key] || unquote(f[5])!=want[key] ||
        f[10] " " f[11]!=ratio[ask[key]] || f[12] " " f[13]!=ratio[want[key]])
        fail("请核 " key " 的验卷物名与两率")
    next
}
FILENAME=="道码/术/九章/粟米列率.dao" {
    sub(/^    /,"")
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
FILENAME=="验例/粟米问次.md" {
    if (match($0,/^[|] [0-9]+ [|] /)) {
        title=$0
        sub(/^[|] [0-9]+ [|] \[/,"",title)
        sub(/\].*/,"",title)
        names[++cnt]=title
    }
    if ($0 ~ /^[|] \[粟4[0-4]\]/) silk[40+rows++]=$0
    next
}
FILENAME ~ /^验例\/(经率术|其率术|反其率术)\.tsv$/ {
    if (FNR==1) next
    ++n
    expected=n<=37?"经率术":(n<=43?"其率术":"反其率术")
    span=(n<=33?"634-640":(n<=37?"657-661":(n<=43?"702-709":"728-742")))
    law=(n<=33?"639-640":(n<=37?"660-661":(n<=43?"707-709":"734-736")))
    if (NF!=11 || $1!="粟" n || $3!=span || FILENAME!="验例/" expected ".tsv" || !names[n])
        fail("三术题号、术注或题名不合 " $1)
    id[n]=$1
    q[n]="九章 · " $2 "</dt><dd>" $4 "<br>" $5 "</dd>"
    legend[n]="术 · " law "</dt><dd>" lineart(law) "</dd>"
    label[n]=$1 "</span><strong>" names[n] "</strong>"
    if (n<=37) value[n]=pairstr($6,$7) " 钱"
    else {
        if ($7!=1 || split($8,p,/\//)!=3) fail("两份量须整，价与量须齐全 " $1)
        unit=(n==38?"箇":(n==45?"翭":(n==46?"枚":"铢")))
        value[n]=$6 " " unit " <i>＋</i> " p[2] " " unit
        if (n>=40 && n<=44) {
            split("一石 一钧 一斤 一两 一钱",units," ")
            wantunit=units[n-39] (n==44?"多少铢":"多少钱")
            priceunit=(n==44?" 铢":" 钱")
            row="| [" $1 "](" expected ".tsv) | " wantunit " | " $6 " | " p[2] " | " p[1] priceunit "、" p[3] priceunit " |"
            if (silk[n]!=row) fail("一笔丝的五问表不合 " $1)
        }
    }
    notes[n]=$9 "。" $10 "。<br>还制　" $11 "。"
    next
}
FILENAME=="底稿.sha256" {
    path=$0
    sub(/^[0-9a-f]+  /,"",path)
    title=path
    sub(/^文本底稿\//,"",title)
    sub(/\.md$/,"",title)
    if (path in catalog) fail("底稿清单重列 " path)
    catalog[path]="<a href=\"" path "\">" title "</a>"
    books++
    next
}
FILENAME=="开卷.html" {
    if (index($0,"<section id=\"books\">")) inbooks=1
    if (inbooks) {
        nav=nav $0
        if (index($0,"</nav>")) {
            directory++
            inbooks=0
            sub(/<\/nav>.*/,"",nav)
            for (path in catalog)
                if (!index(nav,catalog[path])) fail("开卷页底稿缺名或路径不合 " path)
            if (gsub(/<a href=/,"&",nav)!=books || books!=17 || !index(nav,"<h2>底稿十七份</h2>"))
                fail("开卷页题头与底稿清单应逐一相合")
        }
    }
    if (index($0,"<details id=\"p")) {
        card++
        if (!index($0,"<details id=\"p" card "\"")) fail("开卷序号不合")
    }
    if (index($0,"<summary>")) {
        if (card!=++labels || !index($0,label[card] "<span class=\"value\">" value[card] "</span></summary>")) fail("题名或入答数串不合 " id[card])
    }
    if (index($0,"<dt>九章 · ")) {
        if (card!=++asked || !index($0,q[card])) fail("问答不合 " id[card])
    }
    if (index($0,"<dt>术 · ")) {
        if (card!=++arts || !index($0,legend[card])) fail("题下术文不合 " id[card])
    }
    if (card>31 && index($0,"<dt>读法</dt>")) {
        if (card!=31+(++readings) || !index($0,"<dd class=\"notes\">" notes[card] "</dd>")) fail("三制与题表不合 " id[card])
    }
}
END {
    if (nr!=27 || rateRows!=nr || rateCalls!=nr || shared!=3) fail("粟米之法须对上二十七条及同条三物")
    if (directory!=1) fail("开卷页应有一处底稿目录")
    if (m!=20 || placed!=m || r!=20 || n!=46 || cnt!=n || call!=31 || card!=n || labels!=n || asked!=n || arts!=n || readings!=15 || rows!=5)
        fail("须对上二十物、四十六问、换率验卷和开卷页")
    if (bad) exit 1
    print "粟米连读  " r " 物  " n " 问"
}
' 文本底稿/九章算术.md 率/粟米.tsv 验例/今有术.tsv 验例/粟米之法.tsv 道码/验/粟米之法.dao 道码/验/今有术.dao 道码/术/九章/粟米列率.dao \
    验例/粟米问次.md 验例/经率术.tsv 验例/其率术.tsv 验例/反其率术.tsv 底稿.sha256 开卷.html
