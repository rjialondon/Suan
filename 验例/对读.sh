#!/usr/bin/env bash
# 只对文字与行号，不用香炉，不参与计算。无参数时对读全部题表。
set -eu
base=$(cd "$(dirname "$0")" && pwd)
all=0
islands=0
if [ "${1:-}" = --海岛 ]; then
    [ "$#" -eq 1 ] || { echo '请单独运行 bash 验例/对读.sh --海岛。' >&2; exit 2; }
    islands=1
    set -- "$base"/{重差术,景差术,重矩术,清渊术,登望术}.tsv
fi
if [ "$#" -eq 0 ]; then all=1; set -- "$base"/*.tsv; fi
awk -F '\t' -v islands="$islands" -v all="$all" -v base="$base" '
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
# 原书、问答和算草按题号互锁。行号只在本书中有效，另书题目不进九章卷数。
BEGIN {
    source["玉图二"]="四元玉鉴 39-39 37-39"
    source["玉图三"]="四元玉鉴 43-43 41-43"
    source["玉图四"]="四元玉鉴 47-47 45-47"
    source["玉假一"]="四元玉鉴 49-51 51-51"
    source["玉假二"]="四元玉鉴 53-53 55-55"
    source["玉假三"]="四元玉鉴 59-59 61-61"
    source["玉假四"]="四元玉鉴 65-65 67-67"
    source["玉直一"]="四元玉鉴 77-77 79-79"
    direct["玉直一"]="一册23左–24右|169 15|句|3|3"
    source["玉直二"]="四元玉鉴 81-81 83-83"
    direct["玉直二"]="一册24右–24左|70 72|股|4|4"
    source["玉直三"]="四元玉鉴 85-85 87-87"
    direct["玉直三"]="一册24左|40 1|弦|5|5"
    source["玉直四"]="四元玉鉴 89-91 91-91"
    direct["玉直四"]="一册24左–25右|10 7|黃方|2|2"
    source["玉直五"]="四元玉鉴 93-95 95-95"
    direct["玉直五"]="一册25右–25左|8460 3|長|9|12"
    source["玉直六"]="四元玉鉴 97-99 99-99"
    direct["玉直六"]="一册25左|1950 7|長|12|25"
    source["玉直七"]="四元玉鉴 101-101 103-103"
    direct["玉直七"]="一册25左–26右|9744 4|長|16|24"
    source["玉直八"]="四元玉鉴 105-105 107-107"
    direct["玉直八"]="一册26右–26左|11655 33 2|平|9|9"
    source["玉直九"]="四元玉鉴 107-109 111-111"
    direct["玉直九"]="一册26左|71 40|長平和|23|23"
    source["玉直十"]="四元玉鉴 113-113 115-115"
    direct["玉直十"]="一册27右|2120 3|直積|40|40"
    source["玉直十一"]="四元玉鉴 117-117 119-119"
    direct["玉直十一"]="一册27右–27左|333 36|弦|15|15"
    source["玉直十二"]="四元玉鉴 121-123 125-125"
    direct["玉直十二"]="一册27左–28右|279630|平|18|18"
    source["玉直十三"]="四元玉鉴 127-127 129-129"
    direct["玉直十三"]="一册28右|46578|平|6|6"
    source["玉直十四"]="四元玉鉴 131-131 133-133"
    direct["玉直十四"]="一册28右–28左|155805|平|5|5"
    source["玉直十五"]="四元玉鉴 135-135 137-137"
    direct["玉直十五"]="一册28左–29右|78414|平|7|7"
    source["玉直十六"]="四元玉鉴 137-139 141-141"
    direct["玉直十六"]="一册29右–29左|3900 7|平|12|12"
    source["玉直十七"]="四元玉鉴 143-145 147-147"
    direct["玉直十七"]="一册29左–30右|147216|開方數|8|2"
    source["玉直十八"]="四元玉鉴 149-151 153-153"
    direct["玉直十八"]="一册30右–30左|177162|開方數|12|3"
    source["玉混一"]="四元玉鉴 157-157 159-159"
    mixed["玉混一"]="一册30左–31右|67 20|斜長|13|13"
    source["玉混二"]="四元玉鉴 159-161 163-163"
    mixed["玉混二"]="一册31右|2775|方面|15|15"
    source["玉混三"]="四元玉鉴 165-165 167-167"
    mixed["玉混三"]="一册31右–31左|140 17|股|24|24"
    source["玉混四"]="四元玉鉴 169-169 171-171"
    mixed["玉混四"]="一册31左–32右|4152 9 4|大闊|16|16"
    source["玉混五"]="四元玉鉴 173-173 175-175"
    mixed["玉混五"]="一册32右|50|圭長|12|25"
    source["玉混六"]="四元玉鉴 177-177 179-179"
    mixed["玉混六"]="一册32左|36 4|半廣|18|9"
    source["玉混七"]="四元玉鉴 181-181 183-183"
    mixed["玉混七"]="一册32左–33右|76 9 2|中股|8|8"
    source["玉混八"]="四元玉鉴 183-185 187-187"
    mixed["玉混八"]="一册33右–33左|106416 5|每面之闊|12|12"
    source["玉混九"]="四元玉鉴 187-189 191-191"
    mixed["玉混九"]="一册33左–34左|15888 2|開方數|16|4"
    source["玉混十"]="四元玉鉴 191-193 195-195"
    mixed["玉混十"]="一册34左|315 25 20|對尖直長|15|15"
    source["玉混十一"]="四元玉鉴 197-197 199-199"
    mixed["玉混十一"]="一册35右|7200|圓徑|12|12"
    source["玉混十二"]="四元玉鉴 201-201 203-203"
    mixed["玉混十二"]="一册35右–35左|132 40|上周|36|36"
    source["玉混十三"]="四元玉鉴 205-207 209-209"
    mixed["玉混十三"]="一册35左–36右|11181 4|先開方數|99|9"
    source["玉混十四"]="四元玉鉴 211-211 213-213"
    mixed["玉混十四"]="一册36右–36左|56 2|面徑|4|4"
    source["玉混十五"]="四元玉鉴 213-215 217-217"
    mixed["玉混十五"]="一册36左–37右|5913 4|矢|18|18"
    source["玉混十六"]="四元玉鉴 219-221 223-223"
    mixed["玉混十六"]="一册37右|3528 6 9|輞徑|6|6"
    source["玉混十七"]="四元玉鉴 225-225 227-227"
    mixed["玉混十七"]="一册37右–37左|121815 3|池方|18|18"
    source["玉混十八"]="四元玉鉴 229-229 231-231"
    mixed["玉混十八"]="一册37左–38右|729 2 1|實徑|15|15"
    source["玉端一"]="四元玉鉴 237-237 239-239"
    cloth["玉端一"]="一册38右–38左|3419 578 8|尺價|52|1|263/4|526/1,13/2"
    source["玉端二"]="四元玉鉴 241-241 243-243"
    cloth["玉端二"]="一册38左–39右|1548 1314|尺價|86|3|54|无"
    source["玉端三"]="四元玉鉴 245-245 247-247"
    cloth["玉端三"]="一册39右|4080 11353|端長|48|1|48|无"
    source["玉端四"]="四元玉鉴 249-251 253-253"
    cloth["玉端四"]="一册39右–39左|3516 1 4|端長|48|1|48|无"
    source["玉端五"]="四元玉鉴 255-257 259-259"
    cloth["玉端五"]="一册39左–40右|1666 441 544|匹長尺價齊率|147|4|12|无"
    source["玉端六"]="四元玉鉴 261-261 263-263"
    cloth["玉端六"]="一册40右–40左|2975 3 47|匹長|38|1|38|无"
    source["玉端七"]="四元玉鉴 265-265 267-267"
    cloth["玉端七"]="一册40左–41右|162560 5 2|共布|256|1|256|无"
    source["玉端八"]="四元玉鉴 269-269 271-271"
    cloth["玉端八"]="一册41右–41左|1176 1 12|匹長開方數|25|1|5|无"
    source["玉端九"]="四元玉鉴 273-275 277-277"
    cloth["玉端九"]="一册41左–42右|30 896 120|綾尺數|14|1|14|16/1,56/1,14/1,64/1"
    source["玉枝一"]="四元玉鉴 237-237 239-239"
    branch["玉枝一"]="一册38右–38左|-3419 578 -8|尺價|263|4|13/2"
    source["玉枝二"]="四元玉鉴 357-357 359-359"
    branch["玉枝二"]="一册53右|-105625 0 2500|弦|13|2|无"
    source["玉枝三"]="四元玉鉴 487-487 489-489"
    branch["玉枝三"]="一册67左–68右|-1562500 0 24649|徽圓徑|1250|157|无"
    source["玉廪一"]="四元玉鉴 281-281 283-283"
    granary["玉廪一"]="一册42右–42左|576 1 3|倉長|15|15|1440"
    source["玉廪二"]="四元玉鉴 285-285 287-287"
    granary["玉廪二"]="一册42左–43右|1824 5|上周|24|24|912"
    source["玉廪三"]="四元玉鉴 289-289 291-291"
    granary["玉廪三"]="一册43右|384 1 12 48|殘深|7|7|960"
    source["玉廪四"]="四元玉鉴 293-295 297-297"
    granary["玉廪四"]="一册43右–43左|3312 1 4 2|倉廣|18|18|8280"
    source["玉廪五"]="四元玉鉴 299-301 303-303"
    granary["玉廪五"]="一册43左–44右|4768 1 4 5 7 3 2|倉半方面|10|5|11920"
    source["玉廪六"]="四元玉鉴 305-307 309-309"
    granary["玉廪六"]="一册44右–46右|5484 5 7 20 3 48|倉深|16|9,16,8,36,12,6|2742"
    source["玉工一"]="四元玉鉴 313-315 317-317"
    craft["玉工一"]="一册46右–47右|4885344 108 42 60 6 6 11 16224 30|城高|16350|24|壕深132又740/10275寸（录文余分依寸异）"
    source["玉工二"]="四元玉鉴 319-321 323-323"
    craft["玉工二"]="一册47右–49右|45417600 10 65 3546 4 6 3 26 35 30 24000000 100 50 25 24 30 50000|下廣|18050|5|池深255又483/2467寸"
    source["玉工三"]="四元玉鉴 325-327 329-329"
    craft["玉工三"]="一册49右–50右|18528 13 6 27|台上廣|21|21|补积10422尺"
    source["玉工四"]="四元玉鉴 331-333 333-333"
    craft["玉工四"]="一册50右–50左|2 96 29 1840|堤高|10|12|堤积53360尺"
    source["玉工五"]="四元玉鉴 335-337 339-339"
    craft["玉工五"]="一册50左–51右|14 2 6 8 7 227 24 5|台之上廣|24|12|台积27240尺"
    source["玉工六"]="四元玉鉴 341-343 345-345"
    craft["玉工六"]="一册51右–51左|19 12 32|開方數|48|12|台积7296尺"
    source["玉工七"]="四元玉鉴 347-351 353-353"
    craft["玉工七"]="一册51左–52左|1803360 7 10 38 28 3 17340 7 4|後開方數|16|2|共徒312人日"
    source["玉隐一"]="四元玉鉴 357-357 359-359"
    fractions["玉隐一"]="一册53右|39 10 26 5|弦|13|13/2|-105625,0,2500|2"
    source["玉隐二"]="四元玉鉴 359-361 363-363"
    fractions["玉隐二"]="一册53右–53左|13 2 26 5|句|39|39/10|-1521,0,100|10"
    source["玉隐三"]="四元玉鉴 363-365 367-367"
    fractions["玉隐三"]="一册53左|13 2 39 10|股|26|26/5|-2704,0,100|5"
    source["玉隐四"]="四元玉鉴 369-369 371-371"
    fractions["玉隐四"]="一册53左–54右|221 12 3 4 1 3 16 17|長|17|17/3|-3757,0,117|3"
    source["玉隐五"]="四元玉鉴 373-373 375-375"
    fractions["玉隐五"]="一册54右–54左|221 2 257 12|平|26|26/3|-1326,257,-12|3"
    source["玉隐六"]="四元玉鉴 377-377 379-379"
    fractions["玉隐六"]="一册54左|221 2 49 12|平|26|26/3|-1326,49,12|3"
    source["玉隐七"]="四元玉鉴 381-381 383-383"
    fractions["玉隐七"]="一册54左–55右|221 2 3 2 3 6|長|26|51/4|-1989,3,12|3"
    source["玉隐八"]="四元玉鉴 385-385 387-387"
    fractions["玉隐八"]="一册55右–55左|221 2 3 8 4 9 107 12|長|26|51/4|-35802,7704,-384|3"
    source["玉隐九"]="四元玉鉴 389-389 391-391"
    fractions["玉隐九"]="一册55左|221 2 1 2 3 4 1328 12|平|26|26/3|-10608,1328,-12|3"
    source["玉隐十"]="四元玉鉴 393-393 395-395"
    fractions["玉隐十"]="一册55左–56右|338 3 1 4 1 5 4 3 18 12|平|26|26/3|-2028,0,27|3"
    source["玉隐十一"]="四元玉鉴 397-397 399-399"
    fractions["玉隐十一"]="一册56右–56左|1381 12 3 2 2 3 6 12|長|26|51/4|-4131,18,24|3"
    source["玉隐十二"]="四元玉鉴 401-401 403-403"
    fractions["玉隐十二"]="一册56左–57右|6409 6 2 1 3 5 55 6|平|26|26/3|-12818,-55,-31,24→-2954,4057,545,24→-1701504,97368,545,1|3"
    source["玉隐十三"]="四元玉鉴 405-405 407-407"
    fractions["玉隐十三"]="一册57右–57左|1692227 144 55 12|平|26|26/3|-1695252,3960,1729,-2640,576→-545300,704392,159553,15792,576→-104208452812800,233700360192,91902528,15792,1|3"
    source["启堆一"]="算学启蒙 7-8 9-9"
    pile["启堆一"]="三册6右|54|1485|2970,2,0"
    source["启堆二"]="算学启蒙 11-12 13-13"
    pile["启堆二"]="三册6右–6左|54|271|3240,12,1"
    source["启堆三"]="算学启蒙 15-16 17-17"
    pile["启堆三"]="三册6左|44|144|2304,16,0"
    source["启堆四"]="算学启蒙 19-20 21-21"
    pile["启堆四"]="三册6左–7右|44|15180|91080,6,0"
    source["启堆五"]="算学启蒙 23-24 25-25"
    pile["启堆五"]="三册7右|44|29370|88110,3,0"
    source["启堆六"]="算学启蒙 27-28 29-29"
    pile["启堆六"]="三册7右–7左|16|2304|36864,16,0"
    source["玉如一"]="四元玉鉴 415-417 419-419"
    mingle["玉如一"]="一册58左–60右|1779479 55264 136543323 13816 1 1 7 9 168 168|金圓周|9|9/1|-5368113,49464,-29682,10051→-5338280,20253,471,10051→-5307505,51348,30624,10051"
    source["玉如二"]="四元玉鉴 421-423 425-425"
    mingle["玉如二"]="一册60右–62左|10589 1 33 1 1|三角底子|15|15/1|2846835,-608439,18865,603→24982344,-2606652,78562,-603→177652224,-13902144,314248,-1809→22206528,-3475536,157124,-1809→952104888,-42575316,549934,-1809→3473536,-644360,17056,603→35279125,-3555625,51685,603→2257864,-568900,20674,603→3473536,-644360,17056,603"
    source["玉测一"]="四元玉鉴 619-621 623-623"
    sight["玉测一"]="一册77左–78右|240 180 600|邑半長|480|240/1|1866240000,15552000,-270000,480,1→1866240000,20736000,-270000,360,1|480,1,360,1"
    source["玉测二"]="四元玉鉴 625-625 627-627"
    sight["玉测二"]="一册78右–78左|15 40|城之半圓徑|360|60/1|360000,66000,2400,0,-1|360,1"
    source["玉测三"]="四元玉鉴 629-629 631-631"
    sight["玉测三"]="一册78左–79右|90 160|城之半方面|240|120/1|-14400,0,1|240,1"
    source["玉测四"]="四元玉鉴 633-635 637-637"
    sight["玉测四"]="一册79右–79左|12 80 60 100|城高|36|36/1|1440,-40|36,1,120,1"
    source["玉测五"]="四元玉鉴 639-641 643-643"
    sight["玉测五"]="一册79左–80右|150 40 56 80 30 50|樓高|28|28/1|-2800,100,0|28,1,31,1"
    source["玉测六"]="四元玉鉴 645-647 649-649"
    sight["玉测六"]="一册80右–80左|432 100 148 648|城方|2500|2500/1|5000,-2|2500,1,18426,5"
    source["玉测七"]="四元玉鉴 651-653 655-655"
    sight["玉测七"]="一册81右|40 160 60 56|岩深|220|220/1|-220,1|220,1"
    source["玉测八"]="四元玉鉴 657-659 661-661"
    sight["玉测八"]="一册81右–81左|300 500 480 360 288 240|門高|10|100/1|500,-5,0|10,1"
    source["玉明一"]="四元玉鉴 535-535 537-537"
    showarea["玉明一"]="一册71右–71左|12 8|較|1|1/1|23,-28,4,1"
    source["玉明二"]="四元玉鉴 537-539 541-541"
    showarea["玉明二"]="一册71左|12 8|句弦較|2|2/1|-72,64,-16,1"
    source["玉明三"]="四元玉鉴 541-543 545-545"
    showarea["玉明三"]="一册71左–72右|12 8|股弦較|1|1/1|9,-28,20,-1"
    source["玉明四"]="四元玉鉴 545-547 549-549"
    showarea["玉明四"]="一册72右|12 8|弦和較|2|2/1|72,-72,16,1"
    source["玉明五"]="四元玉鉴 549-551 553-553"
    showarea["玉明五"]="一册72右–72左|12 8|弦較較|4|4/1|-192,128,-24,1"
    source["玉明六"]="四元玉鉴 553-555 557-557"
    showarea["玉明六"]="一册72左|12 8|句較較|2|2/1|8,8,-8,1"
    source["玉明七"]="四元玉鉴 557-559 561-561"
    showarea["玉明七"]="一册72左–73右|12 8|句股和|7|7/1|553,-100,-4,1"
    source["玉明八"]="四元玉鉴 561-563 565-565"
    showarea["玉明八"]="一册73右|12 8|股弦和|9|9/1|9,-100,20,-1"
    source["玉明九"]="四元玉鉴 565-567 569-569"
    showarea["玉明九"]="一册73左|12 8|弦較和|6|6/1|72,-72,16,-1"
    source["玉明十"]="四元玉鉴 569-571 573-573"
    showarea["玉明十"]="一册73左–74右|12 8|弦和和|12|12/1|-192,-128,24,-1"
    source["玉明十一"]="四元玉鉴 575-575 577-579"
    showarea["玉明十一"]="一册74右–74左|120 42|句|8|8/1|20800,0,-517,0,3→50544,0,-1440,0,1"
    source["玉明十二"]="四元玉鉴 581-581 583-583"
    showarea["玉明十二"]="一册74左|120 60|黃方|6|6/1|-36,0,1"
    source["玉明十三"]="四元玉鉴 585-585 587-587"
    showarea["玉明十三"]="一册74左–75右|168 108|句弦較|18|18/1|-104976,0,-2916,0,10"
    source["玉明十四"]="四元玉鉴 589-589 591-591"
    showarea["玉明十四"]="一册75右|108 18|句|9|9/1|-3779136,0,69984,0,-207,0,-1"
    source["玉明十五"]="四元玉鉴 593-593 595-595"
    showarea["玉明十五"]="一册75右–75左|168 18|弦和和|56|56/1|-3136,0,1"
    source["玉明十六"]="四元玉鉴 597-597 599-599"
    showarea["玉明十六"]="一册75左|108 72|弦和較|6|6/1|-5184,0,144"
    source["玉明十七"]="四元玉鉴 601-601 603-603"
    showarea["玉明十七"]="一册76右|120 288|半黃方|6|3/1|3600,0,-409,0,1"
    source["玉明十八"]="四元玉鉴 605-605 607-607"
    showarea["玉明十八"]="一册76右–76左|120 50|黃方|6|6/1|57600,0,-1636,0,1→1840,-80,0"
    source["玉明十九"]="四元玉鉴 609-609 611-611"
    showarea["玉明十九"]="一册76左–77右|108 648|黃方|6|6/1|-23328,0,648→1080,-72"
    source["玉明二十"]="四元玉鉴 613-613 615-615"
    showarea["玉明二十"]="一册77右–77左|108 3780|弦|15|15/1|-797493650625,0,7522842600,0,-20524995,0,12636"
    source["玉究一"]="四元玉鉴 483-483 485-485"
    circles["玉究一"]="一册67左|15625 314|徽圓周|25|0/1|-15625,0,25|1"
    source["玉究二"]="四元玉鉴 487-487 489-489"
    circles["玉究二"]="一册67左–68右|15625 314|徽圓徑|1250|0/1|-1562500,0,24649|157"
    source["玉究三"]="四元玉鉴 491-491 493-493"
    circles["玉究三"]="一册68右|504 11|密圓周|24|0/1|-576,0,1|1"
    source["玉究四"]="四元玉鉴 493-495 497-497"
    circles["玉究四"]="一册68右–68左|504 11|密圓徑|84|0/1|-7056,0,121|11"
    source["玉究五"]="四元玉鉴 497-499 501-501"
    circles["玉究五"]="一册68左|972 1|古立圓徑|12|0/1|-15552,0,0,9|1"
    source["玉究六"]="四元玉鉴 501-503 505-505"
    circles["玉究六"]="一册69右|972 1|古立圓周|36|0/1|-46656,0,0,1|1"
    source["玉究七"]="四元玉鉴 507-507 509-509"
    circles["玉究七"]="一册69右|145800 157|徽立圓徑|12|0/1|-1728,0,0,1|1"
    source["玉究八"]="四元玉鉴 511-511 513-513"
    circles["玉究八"]="一册69左|145800 157|徽立圓周|36|0/1|-46656,0,0,1|1"
    source["玉究九"]="四元玉鉴 513-515 517-517"
    circles["玉究九"]="一册69左–70右|10206 11|密立圓徑|12|0/1|-326592,0,0,189|1"
    source["玉究十"]="四元玉鉴 517-519 521-521"
    circles["玉究十"]="一册70右|10206 11|密立圓周|36|0/1|-46656,0,0,1|1"
    source["玉究十一"]="四元玉鉴 521-523 523-523"
    circles["玉究十一"]="一册70右–70左|265 1|平方面|179|24/121|-265,0,1|11"
    source["玉究十二"]="四元玉鉴 523-523 525-525"
    circles["玉究十二"]="一册70左|179 11|平冪|265|24/121|-32065,121|1"
    source["玉究十三"]="四元玉鉴 525-527 529-529"
    circles["玉究十三"]="一册70左–71右|574 1|立方面|58|1770/343|-574,0,0,1|7"
    source["玉究十四"]="四元玉鉴 529-531 533-533"
    circles["玉究十四"]="一册71右|58 7|立冪|574|1770/343|196882,-343,0|1"
    source["玉错一"]="四元玉鉴 429-429 431-431"
    cross["玉错一"]="一册62左–63右|15552 1 3|方田面|12|12/1|-20736,0,0,0,1→-1679616,0,0,0,1"
    source["玉错二"]="四元玉鉴 433-435 437-437"
    cross["玉错二"]="一册63右–63左|38808 157 180|圓田周|36|36/1|-21096,-314,25→732384,0,-8686,0,25"
    source["玉错三"]="四元玉鉴 439-441 443-443"
    cross["玉错三"]="一册63左–64右|2190 11 1284|圓田周|36|36/1|145177200,-88,-226065,0,88"
    source["玉错四"]="四元玉鉴 445-447 449-449"
    cross["玉错四"]="一册64右–64左|60 1 48|圓田周|36|36/1|26352,-1128,11"
    source["玉错五"]="四元玉鉴 451-453 455-455"
    cross["玉错五"]="一册64左–65右|922752 157 3|方田面|12|12/1|-289744128,0,0,0,13973"
    source["玉错六"]="四元玉鉴 457-459 461-461"
    cross["玉错六"]="一册65右–65左|8856 1 24|圓田周|36|36/1|-8572608,-580800,93632,-4741,77"
    source["玉错七"]="四元玉鉴 463-465 467-467"
    cross["玉错七"]="一册65左–66右|432 1 5|圓田徑|36|12/1|-6912,576,-480,136,-20,1"
    source["玉错八"]="四元玉鉴 469-471 473-473"
    cross["玉错八"]="一册66右–66左|1698 157 4|開方數|36|3/1|-10188,1884,10488,2072,225,-450,-75"
    source["玉错九"]="四元玉鉴 475-477 479-479"
    cross["玉错九"]="一册66左–67右|2304 1 18 2|開方數|12|2/1|-1152,0,0,-56,30,19,6,1"
    source["孙01"]="孙子算经 571-572 573-577"
    source["孙02"]="孙子算经 126-126 127-132"
    source["孙03"]="孙子算经 133-134 135-142"
    source["孙04"]="孙子算经 513-514 515-515"
    source["孙05"]="孙子算经 516-519 520-521"
    source["孙06"]="孙子算经 545-546 547-548"
    source["夏01"]="夏侯陽算經 570-572 573-574"
    source["夏02"]="夏侯陽算經 575-577 578-579"
    source["夏03"]="夏侯陽算經 672-674 675-676"
    source["夏04"]="夏侯陽算經 400-407 408-424"
    source["夏05"]="夏侯陽算經 425-428 429-434"
    source["夏06"]="夏侯陽算經 445-449 450-453"
    source["夏07"]="夏侯陽算經 454-458 459-461"
    source["夏08"]="夏侯陽算經 580-583 584-585"
    source["夏09"]="夏侯陽算經 625-627 628-630"
    source["夏10"]="夏侯陽算經 667-669 670-671"
    source["夏11"]="夏侯陽算經 631-632 633-633"
    source["夏12"]="夏侯陽算經 634-636 637-637"
    source["夏13"]="夏侯陽算經 651-652 653-653"
    source["夏14"]="夏侯陽算經 654-656 657-658"
    source["夏15"]="夏侯陽算經 659-661 662-663"
    source["夏16"]="夏侯陽算經 685-686 687-688"
    source["夏17"]="夏侯陽算經 689-690 691-691"
    source["夏18"]="夏侯陽算經 135-136 137-138"
    source["夏19"]="夏侯陽算經 139-140 141-142"
    source["夏20"]="夏侯陽算經 143-144 145-146"
    source["夏21"]="夏侯陽算經 147-149 150-151"
    source["夏22"]="夏侯陽算經 152-155 156-162"
    source["夏23"]="夏侯陽算經 163-168 169-172"
    source["衍01"]="数书九章 52-54 60-99"
    source["衍02"]="数书九章 279-279 280-291"
    source["衍03"]="数书九章 257-259 261-277"
    source["衍04"]="数书九章 294-295 296-311"
    source["衍05"]="数书九章 313-315 316-335"
    source["衍06"]="数书九章 216-218 219-255"
    source["衍07"]="数书九章 187-190 191-205"
    source["衍08"]="数书九章 137-138 139-139"
    source["衍09"]="数书九章 353-355 356-358"
    source["衍10"]="数书九章 414-415 416-478"
    source["衍11"]="数书九章 480-483 484-531"
    source["缉01"]="緝古算經 105-143 144-186"
    source["缉02"]="緝古算經 269-289 290-306"
    source["缉03"]="緝古算經 458-465 466-479"
    source["缉04"]="緝古算經 480-486 487-493"
    source["缉05"]="緝古算經 494-500 501-508"
    source["缉06"]="緝古算經 525-533 534-539"
    source["岛01"]="海岛算经 25-30 31-50"
    source["岛02"]="海岛算经 51-56 57-74"
    source["岛03"]="海岛算经 75-80 81-99"
    source["岛04"]="海岛算经 100-103 104-111"
    source["岛05"]="海岛算经 112-116 117-122"
    source["岛06"]="海岛算经 123-128 129-138"
    source["岛07"]="海岛算经 139-143 144-162"
    source["岛08"]="海岛算经 163-167 168-179"
    source["岛09"]="海岛算经 180-186 187-200"
}
# 从底稿独立分段。先核九问的首尾及索引，再核哪些题已入表。
function islandfail(why) {
    print "海岛问次.md " why > "/dev/stderr"
    bad=1
}
function islandlink(a,b) {
    return "[" a "–" b "](../文本底稿/海岛算经.md#L" a ")"
}
function checkislands(    file,line,n,i,k,qa,art,ans,rows,cols,id,entry,finish) {
    file=base "/../文本底稿/海岛算经.md"
    while ((getline line < file)>0) {
        n++
        if (line~/^今有/) qa[++i]=n
        if (line~/^術曰/) {
            if (i in art) islandfail("同一问重复起术")
            art[i]=n
        }
        if (line~/答曰/) {
            if (i in ans) islandfail("同一问重复起答")
            ans[i]=n
        }
        if (line=="海島算經" && i) { finish=n; break }
    }
    close(file)
    if (i!=9 || !finish) { islandfail("海岛九问或卷尾有异"); return }
    qa[i+1]=finish
    file=base "/海岛问次.md"
    while ((getline line < file)>0) if (line~/^\| 岛[0-9]/) {
        k=++rows
        id=sprintf("岛%02d",k)
        split(line,cols,"[|]")
        if (cols[2]!=" " id " " || qa[k]>ans[k] || ans[k]>=art[k] || art[k]>=qa[k+1] ||
            cols[3]!=" " islandlink(qa[k],art[k]-1) " " ||
            cols[4]!=" " islandlink(art[k],qa[k+1]-1) " ") islandfail(id " 问次或行界有异")
        if (id in elsewhere) {
            entry="海岛算经 " qa[k] "-" (art[k]-1) " " art[k] "-" (qa[k+1]-1)
            if (entry!=source[id] || cols[6]!~/^ \[已合\]/) islandfail(id " 题表与问次有异")
        } else if (cols[6]!=" 待读 ") islandfail(id " 问次未入表")
    }
    close(file)
    if (rows!=i) islandfail("海岛问次数不合")
}
function checksource(    title,qa,notespan,path,k,line,r,t,cut,sep,fields,extra) {
    title=$foreign
    qa=$(col["问答行"])
    notespan=$(col["术草行"])
    if (!($1 in source) || source[$1]!=(title " " qa " " notespan)) {
        fail("原书或问答、术草行号不合"); return
    }
    path=base "/../文本底稿/" title ".md"
    split(qa,r,"-")
    while (k+0<r[2]+0 && (getline line < path)>0) {
        k++
        if (k<r[1]+0) continue
        # 只舍本问和答之间的按语。原答内的异体字、括注和全角空格一律保留。
        if ($1=="衍01" && k==52) {
            cut=index(line,"按揲蓍之法")
            if (!cut) fail("问后按语已变")
            line=substr(line,1,cut-1)
        }
        if ($1=="衍03" && k==258) {
            if (line!~/^按題意以四縣修堤.*故令人不能驟觧$/) fail("四县按语已变")
            continue
        }
        if ($1=="衍05" && k==314) {
            if (line!~/^按題意謂三行遲疾不同.*皆為整日數也$/) fail("相及按语已变")
            continue
        }
        if ($1=="衍06" && k==217) {
            if (line!~/^按題意謂以一尺三寸量基之廣.*其求深之意亦同$/) fail("砖尺按语已变")
            continue
        }
        if ($1=="衍11" && k==481) {
            if (line!~/^按此以兩積曰之遞差積度.*故古法皆以其術歩之$/) fail("推星按语已变")
            continue
        }
        t=t line
    }
    close(path)
    if ($1 in pile) {
        split(pile[$1],fields,"[|]")
        if (k!=r[2]+0 || !$ask || !$ans || $1 in elsewhere || t!=$ask "答曰" $ans) fail("启蒙重号或问答有异")
        if (!col["正本页"] || !col["底数"] || !col["答积子"] || !col["答积母"] || !col["并验·实法"] ||
            $(col["正本页"])!=fields[1] || $(col["底数"])!=fields[2] || $(col["答积子"])!=fields[3] ||
            $(col["答积母"])!=1 || $(col["并验·实法"])!=fields[4]) fail("启蒙页位、题数、积或实法不合")
        split(notespan,r,"-")
        k=0
        while (k<r[1] && (getline line < path)>0) k++
        close(path)
        if (k!=r[1] || !col["录文术句"] || line!=$(col["录文术句"]) || line!~/^術曰.*合問$/) fail("启蒙术句不合")
        elsewhere[$1]=1
        qmpile++
        return
    }
    # 卷首三图为图说，答数嵌在段中。问、幂辞和相邻段数字样须同时在原行。
    if (title=="四元玉鉴") {
        if (k!=r[2]+0 || !$ask || !$ans || $1 in elsewhere) fail("玉鉴重号或缺文")
        if ($1 in direct || $1 in mixed || $1 in granary || $1 in craft || $1 in fractions || $1 in mingle || $1 in cross || $1 in circles || $1 in showarea || $1 in sight || $1 in cloth || $1 in branch) {
            if ($1 in cloth || $1 in branch) {
                chapter=($1 in cloth ? "端匹" : "连枝")
                split(($1 in cloth ? cloth[$1] : branch[$1]),fields,"[|]")
                if (!col["正本页"] || !col["题数"] || !col["天元"] || !col["录文术句"] ||
                    $(col["正本页"])!=fields[1] || $(col["题数"])!=fields[2] || $(col["天元"])!=fields[3]) fail(chapter "原页、题数或天元不合")
                if ($1 in cloth) {
                    if (!col["答首子"] || !col["答首母"] || !col["并验·天元"] || !col["并验·别解"] ||
                        $(col["答首子"])!=fields[4] || $(col["答首母"])!=fields[5] ||
                        $(col["并验·天元"])!=fields[6] || $(col["并验·别解"])!=fields[7]) fail("端匹答数、天元或别解不合")
                } else {
                    if (!col["答根子"] || !col["答根母"] || !col["并验·别根"] ||
                        $(col["答根子"])!=fields[4] || $(col["答根母"])!=fields[5] || $(col["并验·别根"])!=fields[6]) fail("连枝答根或别根不合")
                }
                if (t!=$ask "答曰：" $ans "。") fail(chapter "问答多字或缺字")
            } else {
                if ($1 in direct) {chapter="直段"; data=direct[$1]}
                else if ($1 in granary) {chapter="廪粟"; data=granary[$1]}
                else if ($1 in craft) {chapter="商功"; data=craft[$1]}
                else if ($1 in fractions) {chapter="和分"; data=fractions[$1]}
                else if ($1 in mingle) {chapter="如意"; data=mingle[$1]}
                else if ($1 in sight) {chapter="测望"; data=sight[$1]}
                else if ($1 in showarea) {chapter="明积"; data=showarea[$1]}
                else if ($1 in circles) {chapter="三率"; data=circles[$1]}
                else if ($1 in cross) {chapter="交错"; data=cross[$1]}
                else {chapter="混积"; data=mixed[$1]}
                split(data,fields,"[|]")
                # 命分的补积另占一栏。题表中的天元仍记书里的未知量名。
                extra=($1 in circles ? "并验·补积" : "并验·天元")
                if (!col["正本页"] || !col["题数"] || !col["天元"] || !col["答首子"] || !col["答首母"] || !col[extra] || !col["录文术句"] ||
                    $(col["正本页"])!=fields[1] || $(col["题数"])!=fields[2] ||
                    $(col["天元"])!=fields[3] || $(col["答首子"])!=fields[4] ||
                    $(col["答首母"])!=($1 in fractions || $1 in circles ? fields[7] : 1) || $(col[extra])!=fields[5]) fail(chapter "页位、天元、题数或答数有异")
                if ($1 in granary && (!col["并验·积尺"] || $(col["并验·积尺"])!=fields[6])) fail("廪粟积尺不合")
                if (($1 in craft || $1 in fractions || $1 in mingle || $1 in cross || $1 in circles || $1 in showarea || $1 in sight) && (!col["并验·复核"] || $(col["并验·复核"])!=fields[6])) fail(chapter "复核量不合")
            }
            if ($1 in sight && (!col["并验·各量"] || $(col["并验·各量"])!=fields[7])) fail("测望各量不合")
            # 有些录文在术后紧接下一问。相邻处只取本题一段。
            if ($1=="玉隐二" || $1=="玉隐三" || $1=="玉直九" || $1=="玉直十六" || $1~/^玉混(二|八|九|十|十五)$/) sub(/^術曰：.*合問。今有/,"今有",t)
            if ($1~/^玉明(二|三|四|五|六|七|八|九|十)$/ && !sub(/^術曰：[^今]+合問。今有/,"今有",t))
                fail("明积前术与本问分界有异")
            # 第 523 行自十一答至十二答，不能把相邻两题合看。
            if ($1~/^玉究(四|五|六|九|十|十一|十三|十四)$/ && !sub(/^術曰：[^今]*合問。今有/,"今有",t))
                fail("三率前术与本问分界有异")
            if ($1=="玉究十二" && !sub(/^答曰：[^。]+。術曰：.*合問。今有/,"今有",t))
                fail("三率十二问的起处有异")
            cut=$ask "答曰：" $ans "。"
            if (index(t,cut)!=1) fail(chapter "原问或原答不合")
            line=substr(t,length(cut)+1)
            split(notespan,r,"-")
            if (k!=r[1]) {
                if (line!="") fail(chapter "答后多字")
                k=0
                while (k<r[1] && (getline line < path)>0) k++
                close(path)
                if (k!=r[1]) fail(chapter "缺术文")
            }
            if ($1=="玉隐一" || $1=="玉隐二" || $1=="玉枝二" || $1=="玉直八" || $1=="玉直十五" || $1~/^玉混(一|七|八|九|十四)$/) sub(/今有.*/,"",line)
            if ($1~/^玉究(三|四|五|八|九|十|十一|十二|十三)$/ && !sub(/合問。今有.*/,"合問。",line))
                fail("三率本术与后问分界有异")
            if ($1~/^玉明(一|二|三|四|五|六|七|八|九)$/ && !sub(/合問。今有.*/,"合問。",line))
                fail("明积本术与后问分界有异")
            if ($1=="玉明十一") {
                # 第 577 行只到得句。第 579 行又立天元求黄方，二列不可漏一。
                k=0
                while (k<r[2] && (getline secondLine < path)>0) k++
                close(path)
                if (k!=r[2] || secondLine!~/^又立天元一為黃方，/) fail("明积缺黄方次列")
                line=line secondLine
            }
            if ($1=="玉究十四" && !sub(/○明積演段（二十問）$/,"",line)) fail("三率末问与明积演段分界有异")
            if (index(line,"術曰：立天元一為" fields[3] "，")!=1 || line!~/合問。$/ ||
                line!=$(col["录文术句"])) fail(chapter "天元或术文不合")
            if ($1 in direct) jadeDirect++
            else if ($1 in mixed) jadeMixed++
            else if ($1 in cloth) jadeCloth++
            else if ($1 in granary) jadeGranary++
            else if ($1 in craft) jadeCraft++
            else if ($1 in fractions) jadeShare++
            else if ($1 in mingle) jadeRuyi++
            else if ($1 in cross) jadeCross++
            else if ($1 in circles) jadeCircles++
            else if ($1 in sight) jadeSight++
            else if ($1 in showarea) jadeArea++
            else jadeBranch++
        } else if ($1=="玉假一") {
            if (index(t,"△一氣混元" $ask "答曰：" $ans "。草曰：立天元一為句，")!=1 ||
                !index(t,"以一百六十二乘元積，相消")) fail("一气混元问答或通分依据有异")
            jadeAsk++
        } else if ($1=="玉假二" || $1=="玉假三" || $1=="玉假四") {
            if (t!=(($1=="玉假二"?"兩儀化元":"") $ask "答曰：" $ans "。")) fail("假令原问或原答不合")
            jadeAsk++
        } else {
            tail=($1=="玉图二"?"。考圖認之":($1=="玉图三"?"，共為二十五段也。":"，共為二十五段。"))
            if (!index(t,$ask $ans tail)) fail("玉鉴演段图说与幂辞有异")
            jadeFig++
        }
        elsewhere[$1]=1
        return
    }
    sep=($1~/^缉/ || $1=="衍01" || $1=="衍07" || $1=="衍08"?"荅曰":"答曰")
    if (k!=r[2]+0 || !$ask || t!=($ask sep $ans)) fail(title " " qa " 原问或原答不合")
    elsewhere[$1]=1
    if ($1=="衍11") {
        cut=$ans
        if (!col["依草答"] || sub(/常度三度九十度初行率/,"常度三度九十分初行率",cut)!=1 ||
            cut!=$(col["依草答"])) fail("推星原辞与依草答只应相差度分一字")
        if (!bad) print "推星对读  原答和依草答相差一字，另列 1 问"
        return
    }
    more[title]++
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
# 只认卷七买鸡题原处的「苔曰」。其余各问仍照底稿定答首。
function answerline(k) {
    if (k==2230) return book[k] ~ /^苔曰/
    return book[k] ~ /^荅曰/
}
# 单表可独验。全表以答首行号逐问销号。
function mark(span,   r,k,n,v) {
    split(span,r,"-")
    v=volume[r[1]+0]
    if (v<1 || v>9 || v!=volume[r[2]+0]) fail("原问须落在正文同一卷")
    counted[v]++
    if (v==2 || v==6 || v==7 || v==8 || v==9) {
        for (k=r[1]+0;k<=r[2]+0;k++) if (answerline(k)) {
            if (k in entryat) fail("重复收录第 " k " 行")
            entryat[k]=FILENAME
            sub(/^.*\//,"",entryat[k])
            entryat[k]="[" $1 "](" entryat[k] ")"
            startat[k]=r[1]+0
            n++
        }
        if (n!=1) fail("每段应恰含一条原答")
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
# 已算部分必须挂上题表。待算部分也要有问、答的正确位置。
# 卷九两处待校单列。其余每问须有唯一题号，逐问核正次序。
function checkindex(ch,first,endline,total,done,file,   k,m,a,line,row,n,entry,href,qpos,apos,required) {
    for(k=first;k<=endline;k++) {
        if (ch=="卷九" && k==3212) {
            if (book[k] ~ /^有木去人/) qpos[++m]=k
        } else if (ch=="卷九" && k==3220) {
            if (book[k] ~ /^有山居木西/) qpos[++m]=k
        } else if (book[k] ~ /^今有/) qpos[++m]=k
        if (answerline(k)) apos[++a]=k
    }
    while ((getline line < file)>0) {
        if (line !~ /^[|] [0-9]+ [|]/) continue
        split(line,row,/[|]/)
        k=apos[++n]
        entry=(ch=="卷九" && (n==4 || n==7)) ? "待校" : "待算"
        required=(ch=="卷九" ? (entry!="待校") : (n<=done))
        if (required) {
            if (!(k in entryat) || startat[k]!=qpos[n]) {
                print ch "全表对读 缺第 " n " 问或问首有误，答首 " k > "/dev/stderr"
                bad=1
                continue
            }
            entry=entryat[k]
        }
        href="](../文本底稿/九章算术.md#L" qpos[n] ") "
        if (row[2]!=" " n " " || !index(row[3],href) || row[4]!=" " k " " ||
            row[5]!=" " entry " " || (!required && k in entryat)) {
            print ch "全表对读 请核第 " n " 问，答首 " k "，应列 " entry > "/dev/stderr"
            bad=1
        }
    }
    close(file)
    if (n!=total || a!=total || m!=total || counted[volume[first]]!=done) {
        print ch "全表对读 目录、起题与答辞须各 " total " 条，已算 " done " 条" > "/dev/stderr"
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
    foreign=col["原书"]
    if (foreign) {
        if ($1!="题号" || !ask || !ans || where || !col["问答行"] || !col["术草行"])
            fail("请核另书题表列名")
        next
    }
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
    if ($1 in idfile) {fail("题号与 " idfile[$1] " 重复"); next}
    idfile[$1]=FILENAME
    if (foreign) { checksource(); next }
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
        # 卷七买鸡原字作「苔曰」。仅此四行按该字核，两边改写均须报错。
        if ($where=="2228-2231") {
            if (!$ask || text!=($ask "苔曰" $ans)) {fail("买鸡题须按底稿苔曰对读"); next}
        } else if (!$ask || (text!=($ask "荅曰" $ans) && text!=($ask "答曰" $ans))) {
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
    if (islands) {
        checkislands()
        if (more["海岛算经"]!=9) islandfail("海岛五篇须收齐九问")
    }
    if (jadeCloth && jadeCloth!=9) fail("端匹应有九问")
    if (jadeGranary && jadeGranary!=6) fail("廪粟应有六问")
    if (jadeCraft && jadeCraft!=7) fail("商功应有七问")
    if (qmpile && qmpile!=6) fail("启蒙堆积还源应有前六问")
    if (jadeSight && jadeSight!=8) fail("测望应有八问")
    if (jadeArea && jadeArea!=20) fail("明积应有二十问")
    if (jadeCircles && jadeCircles!=14) fail("三率应有十四问")
    if (jadeCross && jadeCross!=9) fail("交错应有九问")
    if (jadeRuyi && jadeRuyi!=2) fail("如意应有二问")
    if (jadeShare && jadeShare!=13) fail("和分应有十三问")
    if (jadeBranch && jadeBranch!=3) fail("连枝应有三处书列")
    if (jadeMixed && jadeMixed!=18) fail("混积应有十八问")
    if (jadeDirect && jadeDirect!=18) fail("直段应有十八问")
    if (all) {
        for (id in source) if (!(id in elsewhere)) {
            print "另书缺问 " id > "/dev/stderr"
            bad=1
        }
        checkvolume()
        checkislands()
        if (excerpt("823-834")!="今有北鄉算八千七百五十八西鄉算七千二百三十六南鄉算八千三百五十六凡三鄉發傜三百七十八人欲以算數多少衰出之問各幾何荅曰北鄉遣一百三十五人一萬二千一百七十五分人之一萬一千六百二十七西鄉遣一百一十二人一萬二千一百七十五分人之四千四南鄉遣一百二十九人一萬二千一百七十五分人之八千七百九" ||
            excerpt("1550-1552")!="今有芻童下廣二丈袤三丈上廣三丈袤四丈高三丈問積幾何荅曰一萬六千五百尺") {
            print "卷三、卷五待校的问答已变，须重新核对" > "/dev/stderr"
            bad=1
        }
        checkindex("卷二",477,743,46,46,base "/粟米问次.md")
        if (book[457]!="粟率五十糲米三十" || book[458]!="粺米二十七糳米二十四" ||
            book[577]!="術日以糳米求粟二十五之十三而一" ||
            book[749]!="粟率五十糲米三十粺米二十七糳米二十四") {
            print "卷二糳米两处原率或题下术文已变，须重新核对" > "/dev/stderr"
            bad=1
        }
        checkindex("卷六",1711,2187,28,28,base "/均输问次.md")
        checkindex("卷七",2224,2478,20,20,base "/盈不足问次.md")
        checkindex("卷八",2537,2845,18,18,base "/方程问次.md")
        checkindex("卷九",3003,3257,24,22,base "/句股问次.md")
        if (excerpt("3019-3021")!="今有圓材徑二尺五寸欲爲方版令厚七寸問廣幾何荅曰二尺四寸五分" ||
            excerpt("3050-3052")!="今有立木繫索其末委地三尺引索郤行去本八尺而索盡問索長幾何荅曰一丈二尺二十一分尺之一") {
            print "卷九两处待校的问答已变，须重新核对" > "/dev/stderr"
            bad=1
        }
    }
    if (bad || !(questions+notes+jadeAsk+jadeFig+jadeDirect+jadeMixed+jadeCloth+jadeGranary+jadeCraft+jadeShare+jadeCross+jadeCircles+jadeArea+jadeSight+jadeRuyi+qmpile+jadeBranch+more["緝古算經"]+more["孙子算经"]+more["数书九章"]+more["海岛算经"]+more["夏侯陽算經"]+elsewhere["衍11"])) exit 1
    if (jadeDirect) printf "四元玉鉴对读  直段求源 %d 问\n",jadeDirect
    if (jadeCloth) printf "四元玉鉴对读  端匹互隐 %d 问\n",jadeCloth
    if (jadeGranary) printf "四元玉鉴对读  廪粟回求 %d 问\n",jadeGranary
    if (jadeCraft) printf "四元玉鉴对读  商功修筑 %d 问（壕深余分存异）\n",jadeCraft
    if (jadeShare) printf "四元玉鉴对读  和分索隐 %d 问\n",jadeShare
    if (qmpile) printf "算学启蒙对读  堆积还源前 %d 问\n",qmpile
    if (jadeSight) printf "四元玉鉴对读  句股测望 %d 问（九列，第五问照段与补草分记，第七问正益分记）\n",jadeSight
    if (jadeArea) printf "四元玉鉴对读  明积演段 %d 问（二十三列）\n",jadeArea
    if (jadeCircles) printf "四元玉鉴对读  三率究圆 %d 问（第四问图本九、字本七）\n",jadeCircles
    if (jadeCross) printf "四元玉鉴对读  方圆交错 %d 问（末问图本二、字本三）\n",jadeCross
    if (jadeRuyi) printf "四元玉鉴对读  如意混和 %d 问\n",jadeRuyi
    if (jadeBranch) printf "四元玉鉴对读  连枝同体 %d 处书列\n",jadeBranch
    if (jadeMixed) printf "四元玉鉴对读  混积问元 %d 问\n",jadeMixed
    if (jadeFig+jadeAsk) printf "四元玉鉴对读  卷首图说 %d 条  假令 %d 问\n",jadeFig,jadeAsk
    if (more["緝古算經"]) printf "缉古对读  正文 %d 问\n",more["緝古算經"]
    if (more["夏侯陽算經"]) printf "夏侯阳对读  正文 %d 问\n",more["夏侯陽算經"]
    if (more["海岛算经"]) printf "海岛对读  正文 %d 问\n",more["海岛算经"]
    if (more["孙子算经"] || more["数书九章"])
        printf "另书对读  孙子算经 %d 问  数书九章 %d 问\n",more["孙子算经"],more["数书九章"]
    if (questions+notes) printf "九章对读  正文 %d 问  注积 %d 笔\n",questions,notes
    if (all) {
        printf "正文分卷"
        for (v=1;v<=9;v++) printf "  卷%d=%d",v,counted[v]
        printf "\n"
    }
}
' "$base/../文本底稿/九章算术.md" "$@"
if [ "$all" -eq 1 ]; then
    ruby -EUTF-8 "$base/玉鉴问次.rb"
    bash "$base/粟米连读.sh"
    bash "$base/粮率对读.sh"
    bash "$base/损益对读.sh"
    bash "$base/脚价对读.sh"
    bash "$base/省算对读.sh"
    bash "$base/进退对读.sh"
    bash "$base/轻重对读.sh"
    bash "$base/夏侯阳总账.sh"
    bash "$base/兵曹对读.sh"
    bash "$base/集曹对读.sh"
    bash "$base/金曹对读.sh"
    bash "$base/九章总账.sh"
    bash "$base/七库对读.sh"
    bash "$base/演纪对读.sh"
    bash "$base/推星对读.sh"
    bash "$base/递乘对读.sh"
    bash "$base/筹算对读.sh"
fi
