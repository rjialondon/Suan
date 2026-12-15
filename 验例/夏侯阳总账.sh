#!/usr/bin/env bash
# 三卷各核原答。再从底稿重找所有「今有」，按问首对回三份索引和各门题表。
set -eu
cd "$(dirname "$0")/.."
for f in 验例/卷{上,中,下}对读.sh; do bash "$f"; done
awk -F '\t' '
function fail(s){print "夏侯阳总账  " s > "/dev/stderr";bad=1}
FILENAME=="文本底稿/夏侯陽算經.md" {
    if(/^今有/) start[++num]=FNR
    next
}
FILENAME~/[.]tsv$/ {
    if($2=="夏侯陽算經"){
        split($3,p,"-")
        if(p[1] in tab || $1 in id)fail("题表重复 " $1)
        tab[p[1]]=$1
        id[$1]=p[1]
    }
    next
}
/^\| [0-9]+ \|/ {
    if(split($0,a,/ *\| */)!=7 || sub(/^.*#L/,"",a[3])!=1 || sub(/\)$/,"",a[3])!=1)fail("题头 " $0)
    at=start[++rows]
    if(a[3]!=at)fail("问次 " rows)
    if((at in tab)!=(a[6]=="入表"))fail("归处 " at)
    if((at==546 || at==681)!=(a[6]=="待校"))fail("待校 " at)
    ++groups[a[6]]
}
END {
    for(i=1;i<=23;++i)if(!(sprintf("夏%02d",i) in id))fail("题号 " i)
    for(i in tab)++total
    if(num!=82 || rows!=num || total!=23 || groups["入表"]!=23 || groups["另验"]!=57 || groups["待校"]!=2)fail("三卷合数")
    if(bad)exit 1
    print "夏侯阳三卷  82 道今有  入表 23 问  另验 57 问  待校 2 问"
}
' 文本底稿/夏侯陽算經.md 验例/*.tsv 验例/夏侯阳卷{上,中,下}.md
