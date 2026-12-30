#!/usr/bin/env bash
# 依底稿答首反查题表和道码应答。只点问次与位置，不算书题。
set -eu
cd "$(dirname "$0")/.."
mode=核
case "$#:${1-}" in
    0:) ;;
    1:--列) mode=列 ;;
    *) echo '用法：bash 验例/九章总账.sh [--列]' >&2; exit 2 ;;
esac
for table in 验例/*.tsv; do
    name=${table#验例/}
    name=${name%.tsv}
    for path in "道码/验/$name.dao" "道码/验/$name.应" "道码/术/${name%%·*}.dao"; do
        [ -s "$path" ] || { echo "九章总账  缺 $path" >&2; exit 1; }
    done
done
for path in 道码/自验/衰分术 道码/自验/刍童术 道码/验用/句股异数; do
    [ -s "$path.dao" ] && [ -s "$path.应" ] || { echo "九章总账  待校缺件 $path" >&2; exit 1; }
done
work=$(mktemp -d "${TMPDIR:-/tmp}/suan-ledger.XXXXXXXX")
trap 'rm -f -- "$work/列" "$work/存"; rmdir "$work"' EXIT
trap 'exit 2' HUP INT TERM
awk -F '\t' '
function fail(s) { print "九章总账  " s > "/dev/stderr"; bad=1 }
function doubt(line,first,tag,why,path) {
    openat[line]=first
    key[line]=tag
    note[line]=why
    which[line]=path
}
function connect(line,    a,k,h,start) {
    if (split($cell,a,/-/)!=2) { fail("问答行缺首尾 " $1); return }
    start=a[1]+0
    for (k=start;k<=a[2]+0;k++) if (k in chapter) {
        if (h) fail("一条跨两问 " $1)
        h=k
    }
    if (!h || start>=h || vol[start]!=chapter[h] || vol[a[2]+0]!=chapter[h]) {
        fail("未对上本卷答首 " $1 " " $cell); return
    }
    if (h in key) { fail("答首有重或占用待校处 " h); return }
    if (book[start]!~/^(今有|又|有)/ && !(start in again)) fail("问首异常 " start)
    if (chapter[h]==5 && !(start in again) && book[start]!~/^今有/) fail("商功起题不合 " $1)
    first[h]=start
    key[h]=$1
    art[h]=file
    tsvline[h]=FNR
    if (!($1 in expected) || where[$1]!=file || at[$1]!=FNR-1) fail("应答未对应题表 " $1)
    else if (!answer || !$answer || !index(" " expected[$1] " "," " $answer " ")) fail("应答缺原答 " $1)
    assigned[$1]=1
}
function booklink(line,words) { return "[" words "](../文本底稿/九章算术.md#L" line ")" }
function row(k,v,    label,s,kind,target,f,tag,code,entry) {
    s=first[k]
    if (k in openat) s=openat[k]
    if (!s) { fail("缺答第 " k " 行"); return }
    if (s<=last) fail("前后问次相交 " s)
    last=k
    if (s in again) {
        extra[v]++
        subq[v]++
        label=seq[v] " 续" subq[v]
    } else {
        subq[v]=0
        label=++seq[v]
    }
    tag=key[k]
    if (k in openat) {
        wait[v]++
        code="[复核](../道码/" which[k] ".dao)"
        entry="[待校 · " tag "](" note[k] ".md" (k>=3000?"#两道须校的答辞":"") ")"
    } else {
        ok[v]++
        f=art[k]
        code="[" f "](../道码/验/" f ".dao)"
        entry="[" tag "](" f ".tsv#L" tsvline[k] ") · [应](../道码/验/" f ".应#L" at[tag] ")"
    }
    kind=book[s]
    sub(/\(.*/,"",kind)
    if (!length(kind) || index(kind,"|")) fail("问首摘字失效 " s)
    body[v]=body[v] "| " label " | " booklink(s,kind) " | " booklink(k,k) " | " code " | " entry " |\n"
}
BEGIN {
    split("方田 粟米 衰分 少廣 商功 均輸 盈不足 方程 句股",name," ")
    split("一 二 三 四 五 六 七 八 九",num," ")
    split("三十八 四十六 二十 二十四 二十八 二十八 二十 十八 二十四",written," ")
    split("38 46 20 24 28 28 20 18 24",count," ")
    split("1365 1373 1389 1404 1407 1561 1583",more," ")
    for (i in more) again[more[i]]=1
    doubt(827,823,"衰05","三乡出徭","自验/衰分术")
    doubt(1552,1550,"童01","刍童一万之差","自验/刍童术")
    doubt(3021,3019,"句股04","句股问次","验用/句股异数")
    doubt(3052,3050,"句股07","句股问次","验用/句股异数")
}
NR==FNR {
    book[FNR]=$0
    lastline=FNR
    if (/^## 分卷[0-9][0-9][0-9]/) {
        d=$0
        sub(/^## 分卷/,"",d)
        c=substr(d,1,3)+0
    }
    vol[FNR]=c
    if (c<1 || c>9) next
    # 卷末订讹复述前题。卷五第 1702 行不是新答，另核其位置。
    if (c==5 && FNR>=1694) next
    if (/^[荅答]曰/ || (FNR==2230 && $0=="苔曰九人")) chapter[FNR]=c
    next
}
FNR==1 {
    file=FILENAME
    sub(/^.*\//,"",file)
    sub(/\.(tsv|应)$/,"",file)
}
FILENAME~/\.应$/ {
    if ($0=="rc0") next
    split($0,fields," ")
    id=fields[1]
    if (id in expected) fail("应答题号重 " id)
    expected[id]=$0
    where[id]=file
    at[id]=FNR
    next
}
FNR==1 {
    cell=0
    abroad=0
    answer=0
    worked=0
    annotation=0
    for (j=1;j<=NF;j++) {
        if ($j=="九章问答行") cell=j
        if ($j=="原书") abroad=j
        if ($j=="九章原答" || $j=="原答") answer=j
        if ($j=="依草答") worked=j
        if ($j=="注中所求" || ($j=="题下所求" && file=="粟米之法")) annotation=j
    }
    if (!cell && !abroad && (!annotation || (file!="割圆术" && file!="校斛术·圆斛" && file!="丸中立方术" && file!="方周率术" && file!="合盖术" && file!="粟米之法" && file!="宛田术·见幂" && file!="齐旧四量术" && file!="以少从多术" && file!="方亭术·三品棋" && file!="鼈臑术·赤黑棋" && file!="刍甍术·分棋" && file!="刍童术·分棋"))) fail("不识题表 " FILENAME)
    next
}
abroad {
    # 衍11 的底稿与依草答只差度、分一字。两栏都校，不入九章问次。
    words=$answer
    if ($1=="衍11") {
        if (file!="缀术推星术" || !worked || sub(/常度三度九十度初行率/,"常度三度九十分初行率",words)!=1 ||
            words!=$worked) fail("推星依草答错位 " $1)
    } else if (worked) fail("意外的依草答 " $1)
    if (cell || !answer || where[$1]!=file || at[$1]!=FNR-1 ||
        !index(" " expected[$1] " "," " words " ")) fail("另书应答错位 " $1)
    assigned[$1]=1
    next
}
cell { connect();next }
{
    if (where[$1]!=file || at[$1]!=FNR-1) fail("注数错位 " $1)
    if (file=="鼈臑术·赤黑棋") {
        if ($1!="棋分" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("赤黑棋注答有异")
        assigned[$1]=1
        splitNote++
        next
    }
    if (file=="刍童术·分棋") {
        if ($1!="童棋" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("刍童分棋注答有异")
        assigned[$1]=1
        tongNote++
        next
    }
    if (file=="刍甍术·分棋") {
        if ($1!="甍棋" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("刍甍分棋注答有异")
        assigned[$1]=1
        roofNote++
        next
    }
    if (file=="方亭术·三品棋") {
        if ($1!="亭棋" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("方亭三品棋注答有异")
        assigned[$1]=1
        pavilionNote++
        next
    }
    if (file=="以少从多术") {
        if (($1!="车配" && $1!="卒配") || !answer || $answer!="除之適盡" || !index(" " expected[$1] " "," " $answer " ")) fail("以少从多末余注答有异")
        assigned[$1]=1
        transfer[$1]++
        next
    }
    if (file=="齐旧四量术") {
        if ($1!="齐量" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("齐旧四量注答有异")
        assigned[$1]=1
        qiNote++
        next
    }
    if (file=="粟米之法") {
        if ($1!~/^粟率[0-9][0-9]$/ || $1=="粟率22" || !answer ||
            expected[$1]!=($1 " " $5 "/" $6 " " $answer)) fail("粟米乘除错位")
        assigned[$1]=1
        riceNote++
        next
    }
    if (file=="宛田术·见幂") {
        if ($1!="宛锥" || where[$1]!=file || at[$1]!=FNR-1 || !answer || !$answer ||
            !index(" " expected[$1] " "," " $answer " ")) fail("宛田方锥注答有异")
        assigned[$1]=1
        coneFace++
        next
    }
    if (file=="合盖术") {
        if ($1!="合盖" || where[$1]!=file || at[$1]!=FNR-1 || !answer || !$answer ||
            !index(" " expected[$1] " "," " $answer " ")) fail("合盖占大方注答有异")
        assigned[$1]=1
        gaiNote++
        next
    }
    if (file=="方周率术") {
        if ($1!="方周" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("方周率注答有异")
        assigned[$1]=1
        squareNote++
        next
    }
    if (file=="丸中立方术") {
        if ($1!="丸方" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("丸中立方注答有异")
        assigned[$1]=1
        cubeNote++
        next
    }
    if (file=="校斛术·圆斛") {
        if ($1!="斛圆" || !answer || !index(" " expected[$1] " "," " $answer " ")) fail("铜斛注答有异")
        assigned[$1]=1
        vessels++
        next
    }
    assigned[$1]=1
    notes++
}
END {
    for (i in expected) if (!(i in assigned)) fail("应答未入表 " i)
    if (splitNote!=1) fail("赤黑棋另列一笔")
    if (tongNote!=1) fail("刍童分棋另列一笔")
    if (roofNote!=1) fail("刍甍分棋另列一笔")
    if (pavilionNote!=1) fail("方亭三品棋另列一笔")
    if (transfer["车配"]!=1 || transfer["卒配"]!=1) fail("均输移余另列两笔")
    if (qiNote!=1) fail("齐旧四量另列一笔")
    if (riceNote!=27) fail("卷二粟米乘除另列二十七条")
    if (coneFace!=1) fail("宛田注见幂另列一笔")
    if (gaiNote!=1) fail("合八内棋另列一笔")
    if (squareNote!=1) fail("方周率二尺另列一笔")
    if (cubeNote!=1) fail("丸中立方另列一笔")
    if (vessels!=1) fail("铜斛两读另列一笔")
    if (notes!=2) fail("割圆另列两笔")
    if (book[1694]!~/^九章算術卷五訂訛/ || book[1696]!=book[1384] ||
        book[1700]!=book[1400] || book[1702]!~/^荅曰/) fail("卷五订讹须复核")
    for (k in openat) if (!(k in chapter) || key[k] in expected) fail("待校答首或归属有变 " k)
    for (k=1;k<=lastline;k++) if (k in chapter) row(k,chapter[k])
    print "| 卷 | 目录 | 接问 | 题表相合 | 待校 |"
    print "|---|---:|---:|---:|---:|"
    for (v=1;v<=9;v++) {
        title[v]="卷" num[v] " " name[v]
        if (index(book[64+v],name[v] "第" num[v] "(凡" written[v] "問")!=1 ||
            seq[v]!=count[v] || extra[v]+0!=(v==5?7:0)) fail("目录与问次不合 " title[v])
        total+=seq[v]; follow+=extra[v]; checked+=ok[v]; pending+=wait[v]
        print "| [" title[v] "](#卷" num[v] "-" name[v] ") | " seq[v] " | " extra[v]+0 " | " ok[v] " | " wait[v]+0 " |"
    }
    if (pending!=4 || total+follow!=checked+pending) fail("总数不合")
    print "| **合计** | **" total "** | **" follow "** | **" checked "** | **" pending "** |"
    for (v=1;v<=9;v++) {
        print "\n## " title[v] "\n"
        print "| 次 | 问首摘字 | 答首行 | 复算卷 | 题表与应答 |"
        print "|---|---|---:|---|---|"
        printf "%s",body[v]
    }
    if (bad) exit 1
    print "九章总账  目录 " total " 问  接问 " follow " 条  入表 " checked " 条  待校 " pending " 条" > "/dev/stderr"
}
' 文本底稿/九章算术.md 道码/验/*.应 验例/*.tsv >"$work/列"
if [ "$mode" = 列 ]; then cat "$work/列"; exit 0; fi
sed '1,/^<!-- 逐问 -->$/d' 验例/九章总账.md >"$work/存"
diff -u "$work/存" "$work/列"
