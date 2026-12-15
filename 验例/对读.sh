#!/usr/bin/env bash
# 只对文字与行号，不用香炉，不参与计算。无参数时对读全部题表。
set -eu
base=$(cd "$(dirname "$0")" && pwd)
if [ "$#" -eq 0 ]; then set -- "$base"/*.tsv; fi
awk -F '\t' '
function fail(why) {
    printf "%s 第 %d 行 %s %s\n", FILENAME, FNR, $1, why > "/dev/stderr"
    bad=1
}
function excerpt(span,    r,k,s) {
    if (span !~ /^[0-9]+-[0-9]+$/) return ""
    split(span,r,"-")
    if (r[1]+0<1 || r[1]+0>r[2]+0 || r[2]+0>last) return ""
    for(k=r[1]+0;k<=r[2]+0;k++) s=s book[k]
    return s
}
NR==FNR {book[FNR]=$0; last=FNR; next}
FNR==1 {
    for (key in col) delete col[key]
    width=NF
    for(i=1;i<=NF;i++) {
        if ($i in col) fail("列名重复")
        col[$i]=i
    }
    ask=col["九章原问"] ? col["九章原问"] : col["原问"]
    ans=col["九章原答"] ? col["九章原答"] : col["原答"]
    where=col["九章问答行"]
    note=col["注中所求"]
    lines=col["九章术注行"]
    hui=col["并验·徽周"]
    mi=col["并验·密周"]
    attached=col["随答夹注"]
    ha=col["并验·徽辞"]
    ma=col["并验·密辞"]
    if (FILENAME ~ /圆堢壔术\.tsv$/ && (!ha || !ma)) fail("缺圆堢壔注答")
    if (FILENAME ~ /圆亭术\.tsv$/ && (!ha || !ma)) fail("缺圆亭注答")
    if (FILENAME ~ /圆锥术\.tsv$/ && (!ha || !ma)) fail("缺圆锥注答")
    if (FILENAME ~ /开立圆术\.tsv$/ && !attached) fail("缺立圆的随答夹注")
    if (FILENAME ~ /城垣术\.tsv$/ && !attached) fail("缺城垣的随答夹注")
    if (FILENAME ~ /开圆术\.tsv$/ && (!hui || !mi)) fail("缺开圆的徽周或密周")
    if ($1!="题号" || !ans || (!(ask && where) && !(note && lines))) fail("请核题表列名")
    next
}
{
    if (NF!=width || !$1 || !$ans) {fail("缺栏或缺答"); next}
    if (ask && where) {
        text=excerpt($where)
        if (ha || ma) {
            joined=text
            gsub(/[()]/,"",joined)
            between["堢02"]="臣淳風等謹按依密率積"
            between["亭02"]="也按密率爲積"
            between["锥02"]="依密率爲積"
            if (!ha || !ma || !$ha || !$ma || !($1 in between) || joined!=($ask "荅曰" $ans "於徽術當積" $ha between[$1] $ma)) {
                fail("九章 " $where " 商功徽积或密积不合"); next
            }
        }
        if (attached) {
            # 立圆首问问中亦有夹注。这里只取答辞后的整段，不判断注中数值。
            joined=text
            gsub(/[()]/,"",joined)
            count=split(joined,parts,"荅曰")
            extra=($attached=="无" ? "" : $attached)
            if (count!=2 || !$attached || parts[2]!=($ans extra)) {
                fail("九章 " $where " 随答夹注不合"); next
            }
        }
        if (hui && mi) {
            joined=text
            gsub(/[()]/,"",joined)
            lead=($1=="开圆01" ? "此依密率爲周" : "依密率爲周")
            if (!$hui || !$mi || joined!=($ask "荅曰" $ans "於徽術當周" $hui "臣淳風等謹按" lead $mi)) {
                fail("九章 " $where " 开圆注答不合"); next
            }
        }
        # 圆田、环田问中及方田答后的括注另读。只去成对的单层圆括注。
        gsub(/\([^()]*\)/,"",text)
        if (!$ask || (text!=($ask "荅曰" $ans) && text!=($ask "答曰" $ans))) {
            fail("九章 " $where " 原问或原答不合"); next
        }
        questions++
    } else if (note && lines) {
        text=excerpt($lines)
        # 割圆两积在夹注中。相邻两行的括号去掉后，积辞与所求须前后相接。
        gsub(/[()]/,"",text)
        if (!$note || !index(text,"得羃" $ans "卽" $note "也")) {
            fail("九章 " $lines " 注积或所求不合"); next
        }
        notes++
    }
}
END {
    if (bad || !(questions+notes)) exit 1
    printf "九章对读  正文 %d 问  注积 %d 笔\n",questions,notes
}
' "$base/../文本底稿/九章算术.md" "$@"
