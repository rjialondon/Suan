#!/usr/bin/env bash
# 对读不求积。行号只用于定位原题，数字、单位由人据原卷通读，道码另行复算。
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../.."
awk -F '\t' -v expected='道码/验用/启蒙因加.应' '
function check(ok, why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR == FNR { book[FNR]=$0; next }
FNR == 1 {
    check(NF==10 && $1=="题号" && $10=="还制原答", "题表头有异")
    check(book[13]=="明縱橫訣" && index(book[14],"一縱十橫") && index(book[14],"五在上方"), "卷上明纵横诀有异")
    check(book[58]=="術曰列物數在上各以價錢從上因之即得合前問", "纵横因术文有异")
    check(book[87]=="術曰列物數於上各以價錢依法從下身外加之即得合問", "身外加术文有异")
    next
}
{
    n++
    check(NF==10 && $1==sprintf("启%02d",n) && $2 && $8 && $9, "题次或单位有缺")
    start=(n<=8 ? 42+2*(n-1) : 65+2*(n-9))
    check($3==start && index(book[start],"今有")==1 && book[start+1]=="答曰" $10, "原题行或答辞有异")
    check((getline answer < expected)==1 && answer==$1 " " $4 " " $5 " " $6 " " $7 " " $10, "通数与应卷不合")
}
END {
    if (failed) exit 1
    check(n==19 && (getline answer < expected)==0, "两门应合十九问")
    check((getline island < "道码/验用/启蒙两望.应")==1 && book[27]=="答曰" island, "海岛答有异")
    for (i=2;i<=4;i++) check((getline pole < "道码/验用/启蒙两望.应")==1, "缺望竿应答")
    check(book[33]=="答曰" pole, "望竿答有异")
    for (i=1;i<=5;i++) check((getline pepper < "道码/验用/启蒙留两.应")==1, "缺胡椒应答")
    check(book[98]=="答曰" pepper, "胡椒答有异")
    check(index(book[417],"平除長爲小長　長除平爲小平") && index(book[418],"小長平相減餘小較") && index(book[419],"小長平相乘得一步爲小積"),"明乘除段的小长平有异")
    print "启蒙对读。卷上前两门十九问，另核卷首两望、留头乘胡椒答辞。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/因与加.tsv

# 只对照通数、账面单位和原答。乘除和换率全由道码验卷做。
awk -F '\t' '
function check(ok, why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR == FNR { book[FNR]=$0; next }
FILENAME==ARGV[2] { if (FNR>1) front[$1]=$4 FS $5 FS $6 FS $7; next }
FILENAME==ARGV[3] {
    if (FNR==1) { check(NF==11 && $11=="还制原答", "留头题表头有异"); next }
    n=19+(++mul)
    start=94+3*(n-20)
    check(NF==11 && $1=="启" n && $2 && $9 && $10, "留头题次或原制有缺")
    check($3==start && index(book[start],"今有")==1 && book[start+1]=="答曰" $11 &&
          index(book[start+2],"術曰")==1, "留头原题、术文或答辞有异")
    file="道码/验用/" (n<=26?"留头称物":n<=30?"留头换粮":"留头九整") ".应"
    check((getline line < file)==1 && line==$1 " " $4 " " $5 " " $6 " " $7 " " $8 " " $11, "留头通数有异")
    if (n==26 || n==30 || n==39) check((getline line < file)==0, "留头应卷多行")
    next
}
FILENAME==ARGV[4] {
    if (FNR==1) { check(NF==12 && $12=="还制原答", "身外减题表头有异"); next }
    n=39+(++subn)
    start=160+2*(n-40)
    check(NF==12 && $1=="启" n && $2 && $11 && $4==sprintf("启%02d",n-31), "身外题次或前题有异")
    check($3==start && index(book[start],"今有")==1 && book[start+1]=="答曰" $12, "身外原题或答辞有异")
    check(front[$4]==$10 FS $6 FS $7 FS $5, "前后两门的量、率、细分、实未能相照")
    rev="道码/验用/身外还原.应"
    check((getline line < rev)==1 && line==$1 " " $4 " " $5 " " $6 " " $7 " " $8 " " $9 " " $10 " " $12, "还原通数有异")
}
END {
    if (failed) exit 1
    check(mul==20 && subn==11 && (getline line < rev)==0, "留头乘二十问、身外减十一问有缺或多出")
    check(index(book[182],"術曰列錢物於上爲實各以價錢爲法從上身外減之")==1, "身外减术文有异")
    check(book[195]=="十釐謂之一分　十分謂之一畝　百畝謂之一頃", "亩下十分、顷下百亩有异")
    back="道码/验用/留头还源.应"
    for (i=0;i<2;i++) {
        check((getline line < back)==1 && split(line,parts," ")==7 && parts[1]=="启" (59+i) &&
              parts[2]=="启" (20+i) && book[235+i*3]=="答曰" parts[7], "豆蜜还源有异")
    }
    check((getline line < back)==0, "豆蜜应卷多行")
    print "启蒙对读。留头乘二十问，身外减十一问与前题相照。另以筹除比九归两答。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/因与加.tsv 验例/启蒙/留头乘.tsv 验例/启蒙/身外减.tsv

# 九归只认题表所列通数。另核书题、答辞及与前门相照的题号。
awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR==FNR { book[FNR]=$0; next }
FNR==1 {
    check(NF==13 && $1=="题号" && $13=="还制原答","九归表头有异")
    check(index(book[199],"九歸除法")==1 && index(book[210],"## 卷上　九歸除法門二十九問")==1,"九归门题有异")
    check(index(book[207],"逢八進一十") && index(book[208],"逢九進成十"),"八归与九归末句须分别留字")
    check(index(book[233],"術曰列錢數爲實以價錢爲法")==1,"首八题术文有异")
    next
}
{
    n=50+(++count)
    start=(n<59 ? 217+2*(n-51) : 234+3*(n-59))
    other=(n<59 ? n-50 : n<69 ? n-39 : n-40)
    prev=(n==69 || n==75 ? "另题" : sprintf("启%02d",other))
    check(NF==13 && $1=="启" n && $2 && $3==start && $4==prev && $12,"九归题次、前题或通量有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $13,"九归原问或答辞有异")
    if (n>=59) check(index(book[start+2],"術曰")==1,"九归术文缺行")
    vol="道码/验用/九归" (n<59?"首八":n<66?"称物":n<71?"换粮":"末九") ".应"
    check((getline line < vol)==1 && line==$1 " " $5 " " $6 " " $7 " " $8 " " $9 " " $10 " " $11 " " $13,"九归商余或通量有异")
    if (n==58 || n==65 || n==70 || n==79) check((getline line < vol)==0,"九归应卷多行")
}
END {
    if (failed) exit 1
    check(count==29,"九归未足二十九问")
    print "启蒙对读。九归除法二十九问，逐笔核通数、商、余、细分、末余与答辞。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/九归除.tsv

# 两题一往返。题表每行保留积筹、商、未改法的余与还制所用的量。
awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR==FNR { book[FNR]=$0; next }
FNR==1 {
    check(NF==12 && $1=="题号" && $12=="还制原答","异乘表头有异")
    check(index(book[298],"## 卷上　異乘同除門八問")==1,"异乘门题有异")
    next
}
{
    n=79+(++count)
    start=300+3*(n-80)
    check(NF==12 && $1=="启" n && $2 && $3==start && $11,"异乘行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $12 && index(book[start+2],"術曰")==1,"异乘问答或术文有异")
    if (n==84 || n==86) check(index(book[start],n==84?"匹法三十二尺":"匹法二十四尺"),"匹法须从本题")
    if (n==85 || n==87) check(index(book[start],"匹法同前"),"匹法所承有异")
    if (n>=86) check(index(book[start+2],"六百三十七萬九千三百七十一爲實") && $7=="63793710","织锦两实须以尺还原")
    if (n%2==0) {
        quantity=$4; divisor=$5; rate=$6; intermediate=$7; result=$10
    } else {
        check($4==result && $5==rate && $6==divisor,"反题须接前果并互换两率")
        if (n!=85) check($7==intermediate && $8==quantity,"同等往返实或商有异")
        else check($7=="82800" && $8=="4600","绢长从尺通分有异")
    }
    vol="道码/验用/异乘" (n<84?"米丝":"绢锦") ".应"
    check((getline line < vol)==1 && line==$1 " " $4 " " $5 " " $6 " " $7 " " $8 " " $9 " " $10 " " $12,"异乘通量、商余或还辞有异")
    if (n==83 || n==87) check((getline line < vol)==0,"异乘应卷多行")
}
END {
    if (failed) exit 1
    check(count==8,"异乘未足八问")
    print "启蒙对读。异乘同除八问，四对往返，核匹法、两处尺实及八答。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/异乘同除.tsv

# 第三问另载又术。末答原夹注是分数，去括号后仍须连同余分逐字合。
awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR==FNR { book[FNR]=$0; next }
FNR==1 {
    check(NF==10 && $1=="题号" && $10=="还制原答","库务表头有异")
    check(index(book[325],"## 卷上　庫務解稅門十一問")==1,"库务门题有异")
    check(index(book[336],"又術曰列銀一兩")==1,"本利适等另有一术")
    check(index(book[337],"九百九十六貫六百五十六文"),"启91须查六百")
    next
}
{
    n=87+(++count)
    start=327+3*(n-88)+(n>90)
    check(NF==10 && $1=="启" n && $2 && $3==start && $9,"库务行次有异")
    answer=book[start+1]
    if (n==98) { gsub(/（/,"",answer); gsub(/）/,"",answer) }
    check(index(book[start],"今有")==1 && answer=="答曰" $10 && index(book[start+2],"術曰")==1,"库务题答、术句或夹注有异")
    vol="道码/验用/库务" (n<93?"本利":n<97?"粮珠":"递取") ".应"
    check((getline line < vol)==1 && line==$1 " " $4 " " $5 " " $6 " " $7 " " $8 " " $10,"库务所给、旁数、答量或还辞有异")
    if (n==92 || n==96 || n==98) check((getline line < vol)==0,"库务应卷多行")
}
END {
    if (failed) exit 1
    check(count==11,"库务未足十一问")
    print "启蒙对读。库务解税十一问，核本利又术、成率、贴钱、两次递取与末答余分。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/库务解税.tsv

# 两处又术跨行。末问军粮以夹注随军名逐个核，不可只取三个人数。
awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
NR==FNR { book[FNR]=$0; next }
FNR==1 {
    check(NF==9 && $1=="题号" && $9=="还制原答","折变表头有异")
    check(index(book[362],"## 卷上　折變互差門十五問")==1,"折变门题有异")
    check(index(book[370],"又術曰列欠錢數")==1 && index(book[374],"又術列欠錢爲實身外減一")==1,"折变又术有异")
    check(index(book[386],"八百三十五貫八百四十文"),"脚钱实有异")
    check(index(book[401],"一百斗三升九合二勺九抄六撮"),"糙细实须到撮")
    check(index(book[410],"三千三百三十九") && index(book[410],"倍左中") && index(book[410],"三因左下"),"三军停比或互乘有异")
    next
}
{
    n=98+(++count)
    start=364+3*(n-99)+(n>100)+(n>101)
    check(NF==9 && $1=="启" n && $2 && $3==start && $8,"折变行次有异")
    answer=book[start+1]
    if (n==109 || n==113) { gsub(/（/,"",answer); gsub(/）/,"",answer) }
    check(index(book[start],"今有")==1 && answer=="答曰" $9 && index(book[start+2],"術曰")==1,"折变题答、术句或夹注有异")
    if (n==104 || n==112) check(index(book[start],n==104?"匹法三十二尺":"匹法三十八尺"),"匹法须从本题")
    vol="道码/验用/折变" (n<102?"钱帛":n<106?"并价":n<110?"金粟":n==110?"糙细":"军船") ".应"
    check((getline line < vol)==1 && line==$1 " " $4 " " $5 " " $6 " " $7 " " $9,"折变实、法、首答量或还辞有异")
    if (n==101 || n==105 || n==109 || n==110 || n==113) check((getline line < vol)==0,"折变应卷多行")
}
END {
    if (failed) exit 1
    check(count==15,"折变未足十五问")
    print "启蒙对读。折变互差十五问，核两条又术、两处匹法、抄撮和各军粮。卷上八门共一百一十三问。"
}' 文本底稿/算学启蒙·卷上.md 验例/启蒙/折变互差.tsv

# 第十五问沿用原先读锁套时的八角田录文，不复制一条新底稿。
awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FILENAME==ARGV[2] { old[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $6=="还制原答","田亩表头有异")
    check(index(book[5],"## 卷中　田畝形段門十六問")==1,"田亩门题有异")
    check(index(book[49],"算学启蒙.md#L39") && index(old[39],"今有方五斜七八角田")==1,"旧录八角田有异")
    check(index(book[53],"古法曰")==1 && index(book[54],"徽術曰")==1 && index(book[55],"密率曰")==1,"环田三率未全")
    check(index(book[54],"一百五十七分步之一百二十四") && index(book[55],"二十二分步之十一"),"环田原法、余步有异")
    next
}
{
    n=113+(++count)
    start=n==128?39:n==129?51:7+3*(n-114)
    check(NF==6 && $1=="启" n && $2 && $3==start && $5,"田亩行次有异")
    question=n==128?old[start]:book[start]
    answer=n==128?old[start+1]:book[start+1]
    rule=n==128?old[start+2]:book[start+2]
    check(index(question,"今有")==1 && answer=="答曰" $6 && (n==129 || index(rule,"術曰")==1),"田亩问答或术句有异")
    vol="道码/验用/田亩" (n<119?"方直":n<124?"周径":n<126?"扣池":n<129?"斜角":"三率") ".应"
    check((getline line < vol)==1 && line==$1 " " $4 " " $6,"田亩实积或还辞有异")
    if (n==118 || n==123 || n==125 || n==128 || n==129) check((getline line < vol)==0,"田亩应卷多行")
}
END {
    if (failed) exit 1
    check(count==16,"田亩不足十六问")
    print "启蒙对读。卷中田亩形段十六问，八角田承旧录，环田三答含原法与余步。"
}' 文本底稿/算学启蒙·卷中.md 文本底稿/算学启蒙.md 验例/启蒙/田亩形段.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==8 && $1=="题号" && $8=="还制原答","仓囤表头有异")
    check(index(book[59],"## 卷中　倉囤積粟門九問")==1,"仓囤门题有异")
    check(index(book[63],"斛法二尺五寸") && index(book[63],"不可爲定法也"),"首问斛法、夹注有异")
    check(index(book[85],"今有粟一百四碩六斗九升")==1 && index(book[87],"術曰列米以斛法二尺五寸")==1,"末问粟米、斛法有异")
    next
}
{
    n=129+(++count)
    start=61+3*(n-130)
    check(NF==8 && $1=="启" n && $2 && $3==start && $7,"仓囤行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $8 && index(book[start+2],"術曰")==1,"仓囤问答或术句有异")
    check(n==138 ? $6=="0" : $6=="-","开方余积有异")
    if (n==135) capacity=$4
    if (n==138) check($4==capacity,"两囤之积有异")
    vol="道码/验用/仓囤" (n<135?"方聚":n<138?"变形":"还周") ".应"
    want=$1 " " $4 " " $5 (n==138?" " $6:"") " " $8
    check((getline line < vol)==1 && line==want,"仓囤积寸、所求或还辞有异")
    if (n==134 || n==137 || n==138) check((getline line < vol)==0,"仓囤应卷多行")
}
END {
    if (failed) exit 1
    check(count==9,"仓囤不足九问")
    print "启蒙对读。卷中仓囤积粟九问，首末斛法及圆囤两问还原。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/仓囤积粟.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==8 && $1=="题号" && $8=="还制原答","双据表头有异")
    check(index(book[91],"## 卷中　雙據互換門六問")==1,"双据门题有异")
    check(index(book[104],"四百斤約之") && index(book[107],"前問織錦三術返復還原"),"双据夹注有异")
    next
}
{
    n=138+(++count)
    start=93+3*(n-139)
    check(NF==8 && $1=="启" n && $2 && $3==start && $7,"双据行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $8 && index(book[start+2],"術曰")==1,"双据问答或术句有异")
    check(n==144 ? $6=="742/5" : $6=="-","米斗有异")
    vol="道码/验用/双据" (n<142?"织锦":n<144?"盐船":"酒黍") ".应"
    want=$1 " " $4 " " $5 (n==144?" " $6:"") " " $8
    check((getline line < vol)==1 && line==want,"双据实法、米斗或还辞有异")
    if (n==141 || n==143 || n==144) check((getline line < vol)==0,"双据应卷多行")
}
END {
    if (failed) exit 1
    check(count==6,"双据不足六问")
    print "启蒙对读。卷中双据互换六问，核实法、答辞与末问中间米斗。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/双据互换.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $6=="还制原答","求差表头有异")
    check(index(book[114],"## 卷中　求差分和門九問")==1,"求差门题有异")
    check(index(book[119],"又術曰倍一百")==1 && index(book[135],"錠率各五十兩"),"鸡兔又术或锭率有异")
    check(index(book[143],"得一升即衰相去也") && index(book[143],"加差五"),"竹节疑句或差数有异")
    split("鸡兔 鸡兔 鸡兔 瓶帛 瓶帛 追马 金银 灯油 竹节",volumes," ")
    next
}
{
    n=144+(++count)
    start=116+3*(count-1)+(count>1)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="求差" volumes[count],"求差行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"求差问答或术句有异")
    vol="道码/验用/" $5 ".应"
    check((getline line < vol)==1 && line==$1 " " $6,"求差还辞有异")
    if (n==147 || n>=149) check((getline line < vol)==0,"求差应卷多行")
}
END {
    if (failed) exit 1
    check(count==9,"求差不足九问")
    print "启蒙对读。求差分和九问，核鸡兔又术、锭率、竹节疑句与九答。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/求差分和.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $6=="还制原答","均配表头有异")
    check(index(book[147],"## 卷中　差分均配門十問")==1,"均配门题有异")
    check(index(book[152],"匹法二十六尺") && index(book[154],"通尺內子得一千四百二十八丈"),"织罗尺丈原字有异")
    check(index(book[173],"求錦者")==1 && index(book[173],"一萬五千三百七十二爲法"),"求锦之法有异")
    check(index(book[176],"二十八萬九千七百六十爲抛差"),"抛差数有异")
    check(index(book[179],"十億八千七百萬八千爲實") && index(book[180],"草曰")==1 && index(book[180],"十億八千七百萬八千爲實"),"三乡术草有异")
    split("息罗 息罗 米钱 米钱 米钱 折丝 折丝 西锦 税户 三乡",volumes," ")
    next
}
{
    n=153+(++count)
    start=149+3*(count-1)+(count>8)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="均配" volumes[count],"均配行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"均配问答或术句有异")
    vol="道码/验用/" $5 ".应"
    check((getline line < vol)==1 && line==$1 " " $6,"均配还辞有异")
    if (volumes[count]!=volumes[count+1]) check((getline line < vol)==0,"均配应卷多行")
}
END {
    if (failed) exit 1
    check(count==10,"均配不足十问")
    print "启蒙对读。差分均配十问，核尺丈异字、求锦、抛差、三乡术草与十答。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/差分均配.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $6=="还制原答","修筑表头有异")
    check(index(book[184],"## 卷中　商功修築門十三問")==1,"修筑门题有异")
    check(index(book[194],"三百六十步") && index(book[194],"五尺因之") && index(book[197],"古法三百步") && index(book[197],"步尺法六因之"),"墙垣二制有异")
    check(index(book[198],"除出土功七分之二") && index(book[200],"五之七而一") && index(book[200],"二千九百九十爲法"),"河功有异")
    check(index(book[221],"古法曰")==1 && index(book[222],"徽術曰")==1 && index(book[222],"九百四十二爲法") && index(book[223],"密術曰")==1 && index(book[223],"二百六十四爲法"),"量锥三法有异")
    check(index(book[224],"厚三步半") && index(book[226],"四萬八千八十尺") && index(book[226],"一十四尺爲法"),"圆城净周或法有异")
    split("穿地 城墙 城墙 城墙 河堤 河堤 堢壔 堢壔 亭台 亭台 亭台 圆锥 圆城",volumes," ")
    next
}
{
    n=163+(++count)
    start=186+3*(count-1)+2*(count==13)
    head=(count==5 || count==6 ? "今要" : (count==13 ? "今欲" : "今有"))
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="修筑" volumes[count],"修筑行次有异")
    check(index(book[start],head)==1 && book[start+1]=="答曰" $6 && index(book[start+2],(count==12 ? "古法曰" : "術曰"))==1,"修筑问答或术句有异")
    vol="道码/验用/" $5 ".应"
    check((getline line < vol)==1 && line==$1 " " $6,"修筑还辞有异")
    if (volumes[count]!=volumes[count+1]) check((getline line < vol)==0,"修筑应卷多行")
}
END {
    if (failed) exit 1
    check(count==13,"修筑不足十三问")
    print "启蒙对读。商功修筑十三问，核里步二制、河功、量锥三率、圆城扣门与十三答。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/商功修筑.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $6=="还制原答","反率表头有异")
    check(index(book[230],"## 卷中　貴賤反率門八問")==1,"反率门题有异")
    check(index(book[234],"以錢爲實物爲法") && index(book[234],"以物爲實錢爲法") && index(book[234],"餘實則化爲錢"),"其率与反率夹注有异")
    check(index(book[237],"二百七十八之得貴物數") && index(book[237],"五百七十九之得賤物數"),"核桃连文有异")
    check(index(book[240],"四萬六千八十乘之") && index(book[243],"一萬一千五百二十乘之") && index(book[246],"五千七百六十乘之"),"石钧秤率有异")
    check(index(book[249],"三百八十四乘之") && index(book[252],"二十四乘之") && index(book[255],"一萬九千六十四五之"),"斤两铢率有异")
    split("香核 香核 漆丝 漆丝 椒桂 椒桂 木蜡 木蜡",volumes," ")
    next
}
{
    n=176+(++count)
    start=232+3*(count-1)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="贵贱" volumes[count],"反率行次有异")
    check(index(book[start],"今有錢")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"反率问答或术句有异")
    vol="道码/验用/" $5 ".应"
    check((getline line < vol)==1 && line==$1 " " $6,"反率还辞有异")
    if (volumes[count]!=volumes[count+1]) check((getline line < vol)==0,"反率应卷多行")
}
END {
    if (failed) exit 1
    check(count==8,"反率不足八问")
    print "启蒙对读。贵贱反率八问，核夹注、六等、两处连文与八答。"
}' 文本底稿/算学启蒙·卷中.md 验例/启蒙/贵贱反率.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $2=="三册页位" && $6=="还制原答","齐同表头有异")
    check(index(book[5],"## 卷下　之分齊同門九問")==1,"齐同门题有异")
    check(index(book[9],"餘不盡之數不可棄之棄之則不合其源") && index(book[9],"不患乘除之爲難而患通分之爲難") && index(book[9],"八分中買三分"),"约分夹注有异")
    check(index(book[12],"二百八十三位併之") && index(book[12],"八百六十二爲實") && index(book[12],"三百三十六爲法"),"合丝算草有异")
    check(index(book[15],"以小減多餘八") && index(book[18],"以小減多餘一"),"减钱或课绢有异")
    check(index(book[21],"二百八十六爲平實") && index(book[21],"減右上七減右中一") && index(book[24],"五十三寄位") && index(book[24],"一千四百二十八爲法"),"平米或分银有异")
    check(index(book[27],"各九約之") && index(book[30],"各半之") && index(book[33],"五千一百六十七萬三千二百"),"田积或丝价有异")
    split("约合 约合 减课 减课 平米 分银 乘田 丝价 丝价",volumes," ")
    next
}
{
    n=184+(++count)
    start=7+3*(count-1)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="齐同" volumes[count],"齐同行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"齐同问答或术句有异")
    vol="道码/验用/" $5 ".应"
    check((getline line < vol)==1 && line==$1 " " $6,"齐同还辞有异")
    if (volumes[count]!=volumes[count+1]) check((getline line < vol)==0,"齐同应卷多行")
}
END {
    if (failed) exit 1
    check(count==9,"齐同不足九问")
    print "启蒙对读。之分齐同九问，核约分夹注、合丝连文、平米损益、银实法、丝价相还与九答。"
}' 文本底稿/算学启蒙·卷下.md 验例/启蒙/之分齐同.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book["抽录",FNR]=$0; next }
FILENAME==ARGV[2] { book["卷下",FNR]=$0; next }
FNR==1 {
    check(NF==7 && $1=="题号" && $3=="节录" && $7=="还制原答","堆积表头有异")
    check(index(book["抽录",5],"## 堆積還源門 十四問")==1 && index(book["卷下",37],"## 卷下　堆積還源門十四問")==1,"堆积门题有异")
    check(index(book["卷下",43],"減上下厚八分") && index(book["卷下",43],"七百九十寸二分七厘二毫") && index(book["卷下",43],"身外加六爲兩（金自方一寸重一斤）"),"金毬两厚、虚积或斤率有异")
    check(index(book["卷下",49],"減一餘以十二乘之") && index(book["卷下",52],"減一餘以十六乘之"),"二箭减一有异")
    check(index(book["卷下",55],"二爲從方三爲從廉") && index(book["卷下",58],"半箇爲從方一箇半爲從廉") && index(book["卷下",61],"十六乘之九而一"),"还源立列有异")
    next
}
{
    i=++count
    src=(i<=6 || i==14)?"抽录":"卷下"
    start=(i==14)?33:((i<=6)?7+4*(i-1):41+3*(i-7))
    vol=(src=="抽录")?"堆积七往":((i==7)?"堆积金毬":"堆积反求")
    check(NF==7 && $1==("启" (193+i)) && $2 && $3==src && $4==start && $5 && $6==vol,"堆积行次或卷名有异")
    check(index(book[src,start],"今有")==1 && book[src,start+1]=="答曰" $7 && index(book[src,start+2],"術曰")==1,"堆积问答或术句有异")
    out="道码/验用/" vol ".应"
    check((getline line < out)==1 && line==$1 " " $7,"堆积还辞有异")
    if (i==7 || i==13 || i==14) check((getline line < out)==0,"堆积应卷多行")
}
END {
    if (failed) exit 1
    check(count==14,"堆积不足十四问")
    print "启蒙对读。堆积还源十四问，分核两份节录、金毬两厚、二箭减一、四角半数与十四答。"
}' 文本底稿/算学启蒙.md 文本底稿/算学启蒙·卷下.md 验例/启蒙/堆积还源.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $2=="三册页位" && $6=="还制原答","盈不足表头有异")
    check(index(book[63],"## 卷下　盈不足術門九問")==1,"盈不足门题有异")
    check(index(book[70],"問兩不足者同此術") && index(book[73],"問不足適足者同此術也"),"两盈、适足夹注有异")
    check(index(book[76],"法爲絲兩價身外加六") && index(book[77],"不足四貫七百七人出八貫") && index(book[79],"人數互乘各得六十三"),"丝两价或马分组有异")
    check(index(book[80],"糲米六升折粟一斗") && index(book[82],"四碩四斗四升爲實") && index(book[83],"逢花而飲三斗四升") && index(book[85],"令之三斗倍之減二斗四升餘二斗六升"),"米率或酒夹注疑字有异")
    check(index(book[88],"第三日所長") && index(book[91],"一千四百四併之得二千七百") && index(book[91],"共得八百八十五文"),"松竹分日或鹅鸭两设有异")
    split("钱物 钱物 钱物 丝价 钱物 米禽 游春 松竹 米禽",volumes," ")
    next
}
{
    n=207+(++count)
    start=65+3*(count-1)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="盈术" volumes[count],"盈不足行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"盈不足问答或术句有异")
    vol="道码/验用/" $5 ".应"
    if (!seen[vol]++) {
        while ((getline line < vol)>0) if (index(line,"启")==1) lines[vol,++rows[vol]]=line
        close(vol)
    }
    check(lines[vol,++used[vol]]==$1 " " $6,"盈不足还辞有异")
}
END {
    if (failed) exit 1
    check(count==9,"盈不足不足九问")
    for (vol in seen) check(used[vol]==rows[vol],"盈不足应卷多出题答")
    print "启蒙对读。盈不足术门九问，核两盈与适足夹注、丝斤、马价分组、米率、酒注疑字、松竹日分、鹅鸭总钱与九答。"
}' 文本底稿/算学启蒙·卷下.md 验例/启蒙/盈不足.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $2=="三册页位" && $6=="还制原答","方程正负表头有异")
    check(index(book[93],"## 卷下　方程正負門九問")==1,"方程正负门题有异")
    check(index(book[97],"絹一百八十尺錢一十二貫六十文") && index(book[100],"羊二十五錢四萬"),"尺价、畜价末行有异")
    check(index(book[103],"乃七兔六雞直錢二千六兔九雞亦直錢二千") && index(book[106],"四雞一兔重八十四兩"),"鸡兔布算有异")
    check(index(book[109],"餘丙一百六十八絲二千一百八十四") && index(book[109],"一十三斤（乃一分之率也）四之卽丙絲"),"持丝末行或分率有异")
    check(index(book[112],"餘黃錦一百一十九尺錢七千八百文") && index(book[113],"以買七羅適足") && index(book[115],"餘絹一百錢七萬"),"三锦或卖买有异")
    check(index(book[118],"股弦和四十箇左下得三千二百四十步") && index(book[118],"上位減股弦和卽句下位減句弦和卽股") && index(book[121],"以前分母四十九") && index(book[121],"左中餘四百六左下二萬五千五百七十八") && index(book[121],"立天元一爲弦"),"两和布算或还边有异")
    split("三价 三价 鸡兔 鸡兔 持丝 锦绫 锦绫 直田 直田",volumes," ")
    next
}
{
    n=216+(++count)
    start=95+3*(count-1)
    check(NF==6 && $1=="启" n && $2 && $3==start && $4 && $5=="方负" volumes[count],"方程正负行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"方程正负问答或术句有异")
    vol="道码/验用/" $5 ".应"
    if (!seen[vol]++) {
        while ((getline line < vol)>0) if (index(line,"启")==1) lines[vol,++rows[vol]]=line
        close(vol)
    }
    check(lines[vol,++used[vol]]==$1 " " $6,"方程正负还辞有异")
}
END {
    if (failed) exit 1
    check(count==9,"方程正负不足九问")
    for (vol in seen) check(used[vol]==rows[vol],"方程正负应卷多出题答")
    print "启蒙对读。方程正负门九问，核三价、鸡兔、持丝分率、三锦、卖买、两和开周、立弦及九答。"
}' 文本底稿/算学启蒙·卷下.md 验例/启蒙/方程正负.tsv

awk -F '\t' '
function check(ok,why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME==ARGV[1] { book[FNR]=$0; next }
FNR==1 {
    check(NF==6 && $1=="题号" && $2=="三册页位" && $6=="还制原答","开方释锁表头有异")
    check(index(book[123],"## 卷下　開方釋鎖門三十四問")==1,"开方释锁门题有异")
    check(index(book[127],"廉法常超一位") && index(book[127],"方法得一百二十四") && index(book[130],"方法一退廉法再退隅法三退") && index(book[130],"一千五百九十六"),"平方立方布商有异")
    check(index(book[133],"開之得九百七十五") && index(book[136],"四千五百八十八萬二千七百一十二") && index(book[139],"三乘方開之得一百六十三") && index(book[139],"開三乘方而一得五"),"子母分开有异")
    check(index(book[142],"四之三而一") && index(book[143],"強半步") && index(book[145],"通分內子得一千八百七十五") && index(book[145],"分母四再自乘得六十四"),"径周或强半通母有异")
    check(index(book[148],"立天元一爲平") && index(book[148],"較冪二百五十六") && index(book[148],"今以天元演之") && index(book[151],"立天元一爲較") && index(book[154],"立天元一爲平加入云數") && index(book[157],"立天元一爲和"),"直田四式或古法夹注有异")
    check(index(book[160],"亦爲圓徑") && index(book[163],"平方翻法") && index(book[166],"平十六箇"),"方圆与长平互乘有异")
    check(index(book[167],"長平較取十三分之十") && index(book[169],"較六百一十六箇") && index(book[169],"一百九長內減一百二十二平"),"第十五问的题、注、合行须三处并存")
    rods="道码/验用/释锁辨较.应"
    check((getline rate < rods)==1 && rate=="[2, 11, 7, 13, 5, 8]","第十五问手点筹形还率有异")
    close(rods)
    check(index(book[172],"分母相乘得九十六") && index(book[172],"今從省八約之") && index(book[175],"四段圓積內減寄左") && index(book[178],"一百九十六段"),"省八及田池倍积有异")
    check(index(book[181],"小平乘之爲小積與小積一算相消") && index(book[181],"小平二分五釐") && index(book[184],"得小長四步以除直積"),"两商相乘或商位有异")
    check(index(book[187],"爲弦冪") && index(book[190],"自之爲大方冪") && index(book[193],"爲積冪") && index(book[196],"爲四段直積") && index(book[199],"中方面自乘"),"方幂、直积或立元有异")
    check(index(book[200],"古徽密率") && index(book[201],"古徑四十二步密徑四十九步徽徑五十六步") && index(book[202],"二千八百段徽積") && index(book[202],"以五十六乘之"),"三圆题序、答序或通积有异")
    check(index(book[205],"四箇外周開方數自乘爲十六箇外周") && index(book[208],"三段方臺積") && index(book[211],"三十六段圓臺積"),"周根或两台段数有异")
    check(index(book[214],"三乘方開之得六尺") && index(book[217],"四乘方開之得三尺"),"两锥开方次数有异")
    check(index(book[220],"十六段立圓積") && index(book[221],"立圓從古法平圓從密率") && index(book[223],"二百八萬一千六百三十二"),"三事、四事或圆率有异")
    check(index(book[224],"二百分尺之三十七") && index(book[224],"古圓周與立方面適等") && index(book[226],"三千六百段徽圓積") && index(book[226],"三千六百段古圓積") && book[228]=="新編筭學啓蒙卷終","末问五件、两圆或卷终有异")
    split("布商 布商 分面 分面 分面 圆田 圆田 直田 直田 直田 直田 方圆 方圆 分取 分取 分取 方圆 方圆 两商 两商 三方 三方 较和 较和 三方 三径 周根 两台 两台 两锥 两锥 五事 五事 五事",volumes," ")
    split("26右至左 26左至27右 27右至左 27左至28右 28右至左 28左 28左至29右 29右至左 29左至30右 30右至左 30左至31右 31右至左 31左至32右 32右至左 33右至左 33左至34右 34左至35右 35右至36右 36右至左 36左至37右 37右至左 37左至38左 38左至39右 39右至左 39左至40左 40左至41左 41左至42右 42右至左 43右至左 43左至44右 44右至左 44左至45左 45左至47右 47右至48左",pages," ")
    split("平方布商 立方布商 平方分步 立方分尺 三乘方分尺 圆田求径 强半求周 和求平 和求较 较求平 较求和 方面径等 径多于方 长平并 多一平依草 少二长 圆田方池 方田圆池 两商并 两商减 两方并 两方余 较乘和 根加和 三方等较 三率合田 周根合积 方台 圆台 方锥 圆锥 三件 四件 五件",ways," ")
    next
}
{
    n=225+(++count)
    start=125+3*(count-1)
    check(NF==6 && $1=="启" n && $2==pages[count] && $3==start && $4==ways[count] && $5=="释锁" volumes[count],"开方释锁行次有异")
    check(index(book[start],"今有")==1 && book[start+1]=="答曰" $6 && index(book[start+2],"術曰")==1,"开方释锁问答或术句有异")
    vol="道码/验用/" $5 ".应"
    if (!seen[vol]++) {
        while ((getline line < vol)>0) if (index(line,"启")==1) lines[vol,++rows[vol]]=line
        close(vol)
    }
    check(lines[vol,++used[vol]]==$1 " " $6,"开方释锁还辞有异")
}
END {
    if (failed) exit 1
    check(count==34,"开方释锁须三十四问")
    for (vol in seen) check(used[vol]==rows[vol],"开方释锁应卷多出题答")
    print "启蒙对读。开方释锁门三十四问，核布商三行、分开子母、三乘方、强半、直田四式、分取题注异文、田池、两商、方幂、三径、周根、两台两锥和末题五件。"
}' 文本底稿/算学启蒙·卷下.md 验例/启蒙/开方释锁.tsv

# 合看三卷。留头还源另将启59、60与启20、21相照，复用不另计题数。
awk -F '\t' '
function check(ok, why) {
    if (!ok) { print FILENAME " " FNR " " why > "/dev/stderr"; failed=1; exit 1 }
}
FILENAME ~ /\.tsv$/ {
    if (FNR==1) {
        check($1=="题号","缺题号栏")
        book=$2
        sub(/册页位$/,"",book)
        prev=0
        next
    }
    id=$1
    sub(/^启/,"",id)
    id+=0
    check(id>=1 && id<=259 && $1==sprintf("启%02d",id),"题号有异 " $1)
    check(!seen[id]++,"重收 " $1)
    check(!prev || id==prev+1,"门内题号不连 " $1)
    check(book==(id<=113 ? "一" : id<=184 ? "二" : "三"),"册次有异 " $1)
    prev=id
    next
}
/^启[0-9]+ / {
    split($0,a," ")
    id=a[1]
    sub(/^启/,"",id)
    id+=0
    check(id in seen,"应卷题号无题 " a[1])
    if (FILENAME ~ /\/留头还源\.应$/ && ((id==59 && a[2]=="启20") || (id==60 && a[2]=="启21"))) next
    check(!answered[id]++,"重收应答 " a[1])
}
END {
    if (failed) exit 1
    for (i=1;i<=259;i++) {
        check(i in seen,"题表缺 " i)
        check(i in answered,"应卷缺 " i)
    }
    print "启蒙合目。上 113 问，中 71 问，下 75 问，共 259 问，题表、应卷逐号相合。"
}' 验例/启蒙/*.tsv 道码/验用/*.应
