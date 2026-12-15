#!/usr/bin/env bash
# 只合行复字。九九首项有两问，含算草的两段另核。术解中以此段为记，留存校注原字。
set -eu
cd "$(dirname "$0")"
awk '
function fail(msg) {print "筹算 " msg > "/dev/stderr"; bad=1}
BEGIN {split("126 133 143 145 147 149 151 153 155 157 158 160 162 164 166 168 170 172 174 175 177 179 181 183 185 187 189 190 192 194 195 197 199 201 202 204 206 207 209 210 211 213 215 217 218 219 221 222 223 224 226 227 228 230 231 234",from," ")}
NR==FNR {book[FNR]=$0;next}
FNR<=55 {
    first=from[FNR]
    stop=from[FNR+1]
    if (FNR==1) stop=127
    if (FNR==2) stop=135
    text=""
    for (i=first;i<stop;++i) text=text book[i]
    if (!text || $0!=text) fail("核第 " first " 行起，九九应答第 " FNR " 行不合")
    next
}
FNR==56 && $0=="rc0" {next}
{fail("九九应答多行或尾句有异")}
END {
    if (FNR!=56 || book[234]!~/^以九乘一十二/) fail("末条或行数不合")
    if (book[97]!~/^凡算之法先識其位一從十横百立千僵/ ||
        book[103]!~/乘得在中央除得在上方/ ||
        (book[107] book[108] book[109])!~/頭位.*退二位.*以法為母實餘為子/) fail("卷上位法字句有异")
    if (bad) exit 1
    print "孙子筹算对读  九九 45 项、分条小计 8 项、总成 1 项"
}
' ../文本底稿/孙子算经.md ../道码/验用/筹算九九.应
awk '
NR==FNR {book[NR]=$0;next}
/^> / {
    n++
    i=n+96
    if (n>13) i=n+112
    if ($0!="> " book[i]) {print "筹算原草 核孙子第 " i " 行" > "/dev/stderr";bad=1}
}
END {if(n!=30 || bad)exit 1}
' ../文本底稿/孙子算经.md 筹算原草.md
