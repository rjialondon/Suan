#!/usr/bin/env bash
# 只对文字与行号，不用香炉，不参与计算。无参数时对读全部题表。
set -eu
base=$(cd "$(dirname "$0")" && pwd)
all=0
if [ "$#" -eq 0 ]; then all=1; set -- "$base"/*.tsv; fi
awk -F '\t' -v all="$all" -v indexfile="$base/均输问次.md" '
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
# 每题两段注文。以底稿逐字核原注，再逐字核算辞。只许可两对已列明的异文。
function checkgrain(t,   kind,terms,n,li,lh,both,prefix,middle,first) {
    if ($1=="委01") kind="粟"
    else if ($1=="委02") kind="菽"
    else if ($1=="委03") kind="米"
    else {fail("委粟题号未载");return}
    n=split($ans,terms,"爲" kind)
    if (n!=2 || terms[1]=="" || terms[2]=="") {fail("委粟本答须有积和斛");return}
    li=$(col["底稿徽积辞"])
    lh=$(col["底稿徽斛辞"])
    prefix=(kind=="菽"?"依":"於") "徽術當"
    middle="臣淳風等謹按依密率"
    first=$ask "荅曰" terms[1] prefix "積" li (kind=="菽"?"也":"")
    first=first middle (kind=="米"?"當":"爲") "積" $(col["并验·密积辞"])
    both=first "爲" kind terms[2] prefix kind lh middle "爲" kind $(col["并验·密斛辞"])
    gsub(/[()]/,"",t)
    if (t!=both) fail("委粟原问、原答或徽密四项注答不合")
    if (kind=="菽") {
        if (lh!="一百三十七斛一萬二千七百一十七分斛之十千七百七十一" ||
            $(col["并验·徽斛辞"])!="一百三十七斛一萬二千七百一十七分斛之七千七百七十一") fail("委菽异数已变，须重校")
    } else if (lh!=$(col["并验·徽斛辞"])) fail("徽术斛辞不合")
    if (kind=="米") {
        if (li!="三十二尺四百七十一分尺之四百五十七" ||
            $(col["并验·徽积辞"])!="三十三尺四百七十一分尺之四百五十七") fail("委米异数已变，须重校")
    } else if (li!=$(col["并验·徽积辞"])) fail("徽术积辞不合")
}
# 单表可独验。全表按商功、均输的原答所在行逐一销号。
function mark(span,   r,k,n,v) {
    split(span,r,"-")
    v=volume[r[1]+0]
    if (v<1 || v>9 || v!=volume[r[2]+0]) fail("原问须落在正文同一卷")
    counted[v]++
    if (r[1]+0>=1711 && r[1]+0<=2187) {
        for (k=r[1]+0;k<=r[2]+0;k++) if (book[k] ~ /^荅曰/) {
            if (k in name6) fail("重复收录均输第 " k " 行")
            name6[k]=FILENAME
            sub(/^.*\//,"",name6[k])
            name6[k]="[" $1 "](" name6[k] ")"
            start6[k]=r[1]+0
            n++
        }
        if (n!=1) fail("均输问答段应恰含一条荅曰")
        return
    }
    if (r[2]+0<1341 || r[1]+0>1692) return
    for (k=r[1]+0;k<=r[2]+0;k++) if (book[k] ~ /^荅曰/) {
        if (seen[k]++) fail("重复收录商功第 " k " 行")
        n++
    }
    if (n!=1) fail("商功问答段应恰含一条荅曰")
}
function volumeerror(why) {
    print "卷五全表对读 " why > "/dev/stderr"
    bad=1
}
function checkvolume(   k,starts,answers) {
    for (k=1341;k<=1692;k++) {
        if (book[k] ~ /^今有/) starts++
        if (book[k] !~ /^荅曰/) continue
        answers++
        if (k==1552) {
            if (seen[k] || book[k]!="荅曰一萬六千五百尺") volumeerror("刍童首题须另校")
        } else if (!seen[k]) volumeerror("缺商功第 " k " 行")
    }
    if (starts!=28 || answers!=35) volumeerror("商功起题或答辞数变，须重新点题")
}
# 卷六须逐问有题表。依底稿定顺序，核对链接和答首。
function check6(   k,m,a,line,row,n,entry,href) {
    for(k=1711;k<=2187;k++) {
        if (book[k] ~ /^今有/) q6[++m]=k
        if (book[k] ~ /^荅曰/) a6[++a]=k
    }
    while ((getline line < indexfile)>0) {
        if (line !~ /^[|] [0-9]+ [|]/) continue
        split(line,row,/[|]/)
        k=a6[++n]
        if (!(k in name6)) {
            print "卷六全表对读 缺均输第 " n " 问，答首 " k > "/dev/stderr"
            bad=1
            continue
        }
        entry=name6[k]
        href="](../文本底稿/九章算术.md#L" q6[n] ") "
        if (row[2]!=" " n " " || !index(row[3],href) || row[4]!=" " k " " ||
            row[5]!=" " entry " " || start6[k]!=q6[n]) {
            print "卷六全表对读 请核第 " n " 问，答首 " k "，应列 " entry > "/dev/stderr"
            bad=1
        }
    }
    close(indexfile)
    if (n!=28 || a!=28 || m!=28) {
        print "卷六全表对读 目录、起题与答辞须各二十八条" > "/dev/stderr"
        bad=1
    }
}
NR==FNR {
    if ($0 ~ /^## 分卷[0-9][0-9][0-9]/) {
        current=$0
        sub(/^## 分卷/,"",current)
        current=substr(current,1,3)+0
    }
    volume[FNR]=current
    book[FNR]=$0
    last=FNR
    next
}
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
    grain=(FILENAME ~ /委粟术\.tsv$/ || ("底稿徽积辞" in col))
    if (grain && !(col["底稿徽积辞"] && col["底稿徽斛辞"] && col["并验·徽积辞"] && col["并验·徽斛辞"] && col["并验·密积辞"] && col["并验·密斛辞"])) fail("缺委粟注答")
    if (FILENAME ~ /圆堢壔术\.tsv$/ && (!ha || !ma)) fail("缺圆堢壔注答")
    if (FILENAME ~ /圆亭术\.tsv$/ && (!ha || !ma)) fail("缺圆亭注答")
    if (FILENAME ~ /圆锥术\.tsv$/ && (!ha || !ma)) fail("缺圆锥注答")
    if (FILENAME ~ /开立圆术\.tsv$/ && !attached) fail("缺立圆的随答夹注")
    if (FILENAME ~ /城垣术\.tsv$/ && !attached) fail("缺城垣的随答夹注")
    if (FILENAME ~ /圆囷术\.tsv$/ && (!hui || !mi)) fail("缺圆囷徽周或密周")
    if (FILENAME ~ /开圆术\.tsv$/ && (!hui || !mi)) fail("缺开圆的徽周或密周")
    if ($1!="题号" || !ans || (!(ask && where) && !(note && lines))) fail("请核题表列名")
    next
}
{
    if (NF!=width || !$1 || !$ans) {fail("缺栏或缺答"); next}
    if (ask && where) {
        text=excerpt($where)
        if (grain) checkgrain(text)
        if ($1=="笼01" || FILENAME ~ /负笼术\.tsv$/) {
            extra=excerpt($lines)
            gsub(/[()]/,"",extra)
            if (!lines || !col["并验·注答"] || !$(col["并验·注答"]) ||
                !index(extra,"今負籠重六斗往還行一百步問返幾何荅曰" $(col["并验·注答"]) "術曰置重行率加十里以里法通之")) {
                fail("负笼六斗注答不合"); next
            }
        }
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
            lead="臣淳風等謹按" ($1=="开圆01" ? "此依密率爲周" : "依密率爲周")
            if ($1=="囷01") {
                if (sub(/圓囷廩也亦云圓囤也/,"",joined)!=1) fail("圆囷问中夹注不合")
                lead="臣淳風等謹依密率爲周"
            }
            if (!$hui || !$mi || joined!=($ask "荅曰" $ans "於徽術當周" $hui lead $mi)) {
                fail("九章 " $where " 徽周或密周注答不合"); next
            }
        }
        # 圆田、环田问中及方田答后的括注另读。只去成对的单层圆括注。
        gsub(/\([^()]*\)/,"",text)
        if (!$ask || (text!=($ask "荅曰" $ans) && text!=($ask "答曰" $ans))) {
            fail("九章 " $where " 原问或原答不合"); next
        }
        if (all) mark($where)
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
    if (all) {checkvolume();check6()}
    if (bad || !(questions+notes)) exit 1
    printf "九章对读  正文 %d 问  注积 %d 笔\n",questions,notes
    if (all) {
        printf "正文分卷"
        for (v=1;v<=9;v++) printf "  卷%d=%d",v,counted[v]
        printf "\n"
    }
}
' "$base/../文本底稿/九章算术.md" "$@"
