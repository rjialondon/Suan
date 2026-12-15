#!/usr/bin/env bash
# 只对字。按语也须归回原处。旁按怎样补数，见七库足钱.md。
set -eu
base=$(cd "$(dirname "$0")" && pwd)
cd "$base"
LC_ALL=C awk '
function err(why) {
    print "七库对读 " FILENAME " 第 " FNR " 行 " why > "/dev/stderr"
    bad=1
    exit 1
}
FILENAME==ARGV[1] {
    if (FNR>=145 && FNR<=149) {
        gsub(/　/,""); book[FNR]=$0
    }
    next
}
FILENAME==ARGV[2] {
    if (FNR==1) {
        if ($0!="库期\t底稿行\t答辞\t旁按\t按语试读文") err("标题有异")
        next
    }
    if (split($0,t,"\t")!=5 || !(t[2] in book) || seen[t[1]]++) {
        err("请查行号、列数或重复的库期"); next
    }
    if ((t[4]=="无")!=(t[5]=="-")) err("旁按与试读未相配")
    raw[t[2]]=raw[t[2]] t[3] (t[4]=="无" ? "" : t[4])
    names[++n]=t[1]
    phrase[n]=t[3]
    annotation[n]=t[5]
    if (t[4]!="无") notes++
    next
}
FNR<=n {
    if (NF!=8 || $1!=names[FNR] || $2!=phrase[FNR] || ("文" $6)!=("文" annotation[FNR]))
        err("验卷的库期、答辞或按语试读与待校表不合")
    next
}
END {
    if (bad) exit 1
    for (i=145; i<=149; ++i) {
        if (!(i in book) || raw[i]!=book[i]) {
            print "七库对读 待校/七库.tsv 答辞与旁按拼不回底稿第 " i " 行" > "/dev/stderr"
            exit 1
        }
    }
    if (n!=21 || notes!=13 || FNR!=n+2 || $0!="rc0") err("请查账目、旁按或应答行数")
    print "七库对读  21 笔答辞  13 条旁按  另列待校"
}
' ../文本底稿/数书九章.md 待校/七库.tsv ../道码/验用/七库旧会.应
