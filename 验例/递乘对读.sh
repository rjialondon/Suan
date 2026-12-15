#!/usr/bin/env bash
# 只核字句和次序。前十一行的第八栏含书答，第九栏另列算得的答辞。
set -eu
cd "$(dirname "$0")"
awk '
function fail(msg) {
    print "孙子递乘 " msg > "/dev/stderr"
    bad=1
}
BEGIN {split("234 235 237 239 241 243 246 249 252 255 259 263",start," ")}
NR==FNR {
    if (FNR==85 && !index($0,"萬萬曰億")) fail("第85行億的进率有异")
    if (FNR>=234 && FNR<263) {
        if ($0~/^以/) {
            k++
            if (start[k]!=FNR) fail("第" k "条起行有异")
        }
        words[k]=words[k] $0
    }
    if (FNR==263 && $0=="孫子算經卷上") endbook=1
    next
}
FNR<=11 {
    i=FNR
    if (NF!=9 || $1!=i || $8!=words[i]) fail("第" i "条原句不合，查第" start[i] "行")
    if (split(words[i],parts,"人分之人得")!=2 || !parts[2]) fail("第" i "条无分辞")
    if (i==3) {
        if (parts[2]!="六十二" || $9!="一百六十二") fail("第三条只许保留已记的一处异数")
    } else if (parts[2]!=$9) fail("第" i "条答辞有异")
    next
}
FNR==12 && $1=="返验" {next}
FNR==13 && $1=="换数" {next}
FNR==14 && $1=="续算" && $2=="19" {next}
FNR==15 && $1=="续算" && $2=="38" {next}
FNR==16 && $0=="rc0" {next}
{fail("应答第" FNR "行失次")}
END {
    if (k!=11 || !endbook || i!=11 || FNR!=16) fail("卷尾或条数不合")
    if (bad) exit 1
    print "孙子递乘对读  11 条原句，10 条答辞相合，第 238 行六十二另列"
}
' ../文本底稿/孙子算经.md ../道码/验用/孙子递乘.应
