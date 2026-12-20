#!/usr/bin/env bash
# 只找器、跑卷、比字。算术写在术篇中，应答来自题表。
set -eu
die() { printf '%s\n' "$*" >&2; exit 2; }
base=$(cd "$(dirname "$0")" && pwd)
if [ "${1:-}" = --试算 ]; then
    command -v ruby >/dev/null || die '本机需 Ruby 2.6 或更高版本。请参阅 试算/README.md。'
    # 查术单只读道码源码，未安装香炉也可查。
    if [ "${2:-}" = --list ]; then
        shift
        exec ruby -EUTF-8:UTF-8 "$base/../试算/开门.rb" '' "$@"
    fi
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/suan.XXXXXXXX") || exit 2
trap 'rm -rf -- "$work"' EXIT
trap 'exit 2' HUP INT TERM

# 默认读取相邻望天目录的原包，不下载，不在望天或算目录解包。
from_wangtian() {
    case "$(uname -s)-$(uname -m)" in
        Darwin-arm64) plat=macos-arm64; digest=f77b684e2fa6140f1bcd0bb189c970de727c11365967c8b5b5dac4f851fee5fe ;;
        Linux-arm64|Linux-aarch64) plat=linux-arm64; digest=421d534ce059aa5f17f04d92d875a9e09a398294dccc05f9aa882e9a6db3fcee ;;
        Linux-x86_64|Linux-amd64) plat=linux-x86_64; digest=fb542ea7ebc37164a9ff81fc7961e9d27533d08bd9c70080c88fc6723b266cb8 ;;
        *) die '这一版没有对应平台的香炉包，可用 XL 指定已有的香炉。' ;;
    esac
    pkg="${WANGTIAN_ROOT:-$base/../../望天}/香炉成品/香炉-$plat.tgz"
    [ -f "$pkg" ] || die "缺望天原包 ${pkg}，请参阅 道码/README.md 或用 XL 指定香炉。"
    if command -v sha256sum >/dev/null; then actual=$(sha256sum "$pkg")
    elif command -v shasum >/dev/null; then actual=$(shasum -a 256 "$pkg")
    else die '需要 sha256sum 或 shasum 核对原包。'; fi
    [ "${actual%% *}" = "$digest" ] || die '香炉包校验不合，未解包。请核对文档中的望天版本。'
    tar -xzf "$pkg" -C "$work" || die '香炉包未能解开。'
    lu="$work/香炉-$plat/香炉"
}
if [ -n "${XL:-}" ]; then
    lu=$XL
    case "$lu" in
        /*) ;;
        */*) lu="$PWD/$lu" ;;
        *) lu=$(command -v "$lu") || die "未找到 $XL" ;;
    esac
else
    from_wangtian
fi
[ -f "$lu" ] && [ -x "$lu" ] || die "香炉不可执行 $lu"
cd "$base"

if [ "${1:-}" = --试算 ]; then
    shift
    ruby -EUTF-8:UTF-8 "$base/../试算/开门.rb" "$lu" "$@"
    exit 0
fi

# 公开术篇与验卷都只走普通卷可用的口。正常题不一定经过拒绝分支。
awk '/^[[:space:]]*#/ {next}
     /【雷火丰卦】[[:space:]]+鸣停([[:space:]]|$)/ {
         print FILENAME ":" FNR " 仍在调用库私口鸣停"; bad=1
     }
     END {if (bad) exit 1}' 术/*.dao 术/*/*.dao 今术/*.dao 今术/*/*.dao 今验/*/*.dao 今验/*/反例/*.dao 验/*.dao 自验/*.dao 验用/*.dao 初读/*.dao 停验/*.dao >&2 ||
    die '请按格式中的「先鸣后讼」修订。'

if [ "${1:-}" = --卷首 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --卷首。'
    for name in 卷首细草 卷首筹式 卷首三才 卷首四象 卷首交数; do
        printf '验  验用/%s.dao\n' "$name"
        if ! "$lu" "验用/$name.dao" >"$work/出" 2>"$work/鸣" ||
           [ -s "$work/鸣" ] || ! diff -u "验用/$name.应" "$work/出"; then
            tail -n 8 "$work/出" "$work/鸣" >&2
            die "$name 有异。"
        fi
        printf '过  验用/%s.dao\n' "$name"
    done
    printf '卷首四问核式三至二十九，六组交数含带率还尺，两组续入直段前四问，六组另入第九问。\n'
    exit 0
fi

if [ "${1:-}" = --直段 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --直段。'
    printf '验  验用/直段同形.dao\n'
    if ! "$lu" 验用/直段同形.dao >"$work/出" 2>"$work/鸣" ||
       [ -s "$work/鸣" ] || ! diff -u 验用/直段同形.应 "$work/出"; then
        tail -n 8 "$work/出" "$work/鸣" >&2
        die '直段同形有异。'
    fi
    printf '过  验用/直段同形.dao\n'
    exit 0
fi

case "${1:-}" in
    --混积|--端匹|--廪粟|--商功|--和分|--混和|--交错|--究圆|--明积|--测望|--两表|--两矩|--池田|--酒果|--游春|--两根|--斜田|--银盘|--截层|--换田|--价田|--盈虚|--尖阔|--半弦|--比筹|--合弧|--车辋|--招兵|--交垛|--分垛|--台垛|--两垛|--末垛|--锁套|--方程|--杂范|--合辙|--逢元|--变通|--朝元|--卷末|--通式|--取式|--巧算|--四读|--五读|--四十一|--一百一十二|--三百二十一|--九事追乘|--三问相承|--配径|--八分之一)
    [ "$#" -eq 1 ] || die "请单独运行 bash 道码/跑.sh $1。"
    case "$1" in
        --端匹) set -- 端匹交数 端匹同份 端匹两段 ;;
        --交错) set -- 方圆交田 方圆限田 方圆留因 方圆接圆 ;;
        --究圆) set -- 方圆接圆 究圆两补 究圆接池 ;;
        --明积) set -- 明积交数 明积互推 明积两坡 明积大尺 ;;
        --测望) set -- 明积两城 明积三城 ;;
        --两表) set -- 测望两表 测望变景 ;;
        --两矩) set -- 测望两矩 测望四读 测望清渊 测望两根 ;;
        --池田) set -- 蒲葭交田 ;;
        --酒果) set -- 酒果还账 酒果立列 ;;
        --游春) set -- 游春逐店 游春尽位 ;;
        --两根) set -- 椽砖两根 ;;
        --斜田) set -- 斜田接池 斜田辨解 ;;
        --银盘) set -- 银盘接池 三才还田 ;;
        --截层) set -- 茭草交层 茭草分段 ;;
        --换田) set -- 截田借户 ;;
        --价田) set -- 截田价积 ;;
        --盈虚) set -- 截田盈虚 ;;
        --尖阔) set -- 截田尖阔 ;;
        --半弦) set -- 截田半弦 ;;
        --比筹) set -- 截田比筹 ;;
        --合弧) set -- 截田合弧 ;;
        --车辋) set -- 截田车辋 ;;
        --招兵) set -- 如像方圆 如像换制 ;;
        --交垛) set -- 招兵交果垛 ;;
        --分垛) set -- 方排交圆锥 ;;
        --台垛) set -- 台垛对层 台垛补差 ;;
        --方程) set -- 三匹各开 三粜异读 取粮还价 圭梯扣积 持钱买丝 三斜交股 直环分根 两和两较 四形各开 ;;
        --杂范) set -- 沈球两深 酒珠两账 两问赎解 五人余率 木球用布 斜长双校 锯材往还 同股异材 四题同股 四雁同列 两弧补差 两弧割验 三事同伸 ;;
        --合辙) set -- 两和还地 一和多形 三边容圆 两较辨廉 周径分较 末较还形 三幂还地 ;;
        --逢元) set -- 股列四根 逐黄试股 弦旁一幂 通乘逐较 二较带分 积从平出 小和小较 开和存较 一田两根 退平三 同长异平 小平又消 三四成幂 四事两列 四根双向 半平留九 弦较归题 ;;
        --变通) set -- 两较取弦 黄方定形 六九归田 九事三除 六题先列 一股辨幂 逐因还率 黄方正开 ;;

        --朝元) set -- 和较正向 两率辨向 同一半步 十三事两枝 半黄寻周 两处空位 ;;

        --取式) set -- 通式取用 ;;
        --巧算) set -- 巧算取用 ;;
        --三问相承) set -- 同径反求弦差 较占句弦和 外积去留 ;;
        --配径) set -- 配径辨弦 配径换题 ;;
        --八分之一) set -- 明积移较 逐黄辨较 ;;
        --九事追乘) set -- 九事追乘 九事循平 九事两幂 ;;
        --三百二十一) set -- 六九留长 九事逐筹 九事辨余 九事退幂 ;;
        --一百一十二) set -- 两枝还边 十三事辨方 通实辨列 ;;
        --四十一) set -- 四象补草 十三事寻隅 启蒙辨隅 ;;
        --五读) set -- 弦差追矢 同四辨位 内外两积 三才留和 九事试田 十四字 四象重消 十三事反消 ;;
        --四读) set -- 两位同消 三斜看隅 遮答辨面 四位并之 持丝辨半 平列去留 两和寻周 十三事辨位 ;;
        --通式) set -- 通式还边 通式还田 通式补方 通式邻积 通式分段 通式八角 通式反配 通式易元 通式还壕 通式归率 通式混圆 通式命分 通式积和 通式倒差 通式层积 通式两率 通式尖田 通式累账 通式同排 通式容圆 通式积斜 通式添弧 通式消元 通式立验 通式相承 通式垛账 ;;
        --卷末) set -- 直田交弦 斜幂留余 两平同题 四门交数 ;;
        --锁套) set -- 锁套交环 锁套交形 ;;
        --末垛) set -- 果垛末五 同排与换位 ;;
        --两垛) set -- 两垛交数 两垛留余 ;;
        --廪粟) set -- 廪粟交数 廪粟留因 廪粟分候 廪粟接台 ;;
        --商功) set -- 商功还土 商功留法 商功补圆 商功交工 ;;
        --和分) set -- 和分接弦 和分交田 和分辨田 和分留率 和分互校 ;;
        --混和) set -- 混和以重求周 混和还垛 ;;
        --混积) set -- 混积交数 混积折半 混积较量 ;;
    esac
    for name in "$@"; do
        printf '验  验用/%s.dao\n' "$name"
        if ! "$lu" "验用/$name.dao" >"$work/出" 2>"$work/鸣" ||
           [ -s "$work/鸣" ] || ! diff -u "验用/$name.应" "$work/出"; then
            tail -n 8 "$work/出" "$work/鸣" >&2
            die "$name 有异。"
        fi
        printf '过  验用/%s.dao\n' "$name"
    done
    if [ "$1" = 端匹交数 ]; then
        printf '端匹九问交数。首尾按份造题 300 组，第三、八问分段核候 342 组，另验大数。\n'
    elif [ "$1" = 方圆交田 ]; then
        printf '方圆九问接田，另换十二田走到第七问。五九限田，五笔大数和 576 对开方，三组交数入三率前十问。\n'
    elif [ "$1" = 方圆接圆 ]; then
        printf '三率究圆。三组接前十问，末四问同面还两幂，另换 120 面，三池复核 60 个田径。\n'
    elif [ "$1" = 明积交数 ]; then
        printf '明积演段。直段与容圆接二十问，96 组三边各推十积，113 笔核两坡。放大一亿倍仍还两解。\n'
    elif [ "$1" = 明积两城 ]; then
        printf '句股测望。两行方程出同路两城，四组三边各造圆城、方城、直邑。\n'
    elif [ "$1" = 测望两表 ]; then
        printf '两表。四五问分尺步，另换二十四组退数。六问将景差交给重差，另核四十八组带余的法。\n'
    elif [ "$1" = 测望两矩 ]; then
        if ! "$lu" 验用/测望视图.dao >"$work/同门.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/同门与等高.svg "$work/同门.svg"; then
            tail -n 8 "$work/图讯" >&2
            diff -u ../验例/同门与等高.svg "$work/同门.svg" >&2 || :
            die '测望两矩的视线图有异。'
        fi
        printf '过  验用/测望视图.dao  复图逐字节相合\n'
        printf '两矩。观泉取平距，门额与门阈验同远。三十六组四读逐个遮数，再添二十四组明积两解核清渊两术。\n'
    elif [ "$1" = 蒲葭交田 ]; then
        printf '或问歌彖。九章句股、池葭与明积同黄同出一池。十二次配岸，逐一由池交田、由田验秋千。\n'
    elif [ "$1" = 酒果还账 ]; then
        printf '酒果。两物与四列分求整倍，回填梨果。再换率、换总量，分验四列和零位。\n'
    elif [ "$1" = 游春逐店 ]; then
        if ! "$lu" 验用/游春视图.dao >"$work/游春.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/游春四店.svg "$work/游春.svg"; then
            tail -n 8 "$work/图讯" >&2
            diff -u ../验例/游春四店.svg "$work/游春.svg" >&2 || :
            die '游春四店的酒量图有异。'
        fi
        printf '过  验用/游春视图.dao  复图逐字节相合\n'
        printf '游春。蜀贾倒还再逐店顺行，另验异饮与同饮、六十三回的实法。\n'
    elif [ "$1" = 椽砖两根 ]; then
        printf '两根。买椽、金砖与折西交数还本息，另换四十八笔买椽，验先扣较幂再折半。\n'
    elif [ "$1" = 斜田接池 ]; then
        printf '斜田。两岸交数还一亩，放大至一亿倍，另换三百二十四笔比逐长与分段。\n'
    elif [ "$1" = 银盘接池 ]; then
        printf '歌彖末两问。银盘一百八十周数，六十笔三池补积。三才一百二十组齐率，句股还弦。\n'
    elif [ "$1" = 茭草交层 ]; then
        if ! "$lu" 验用/茭草视图.dao >"$work/茭草.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/茭草五形.svg "$work/茭草.svg"; then
            tail -n 8 "$work/图讯" >&2
            diff -u ../验例/茭草五形.svg "$work/茭草.svg" >&2 || :
            die '茭草五形的计束图有异。'
        fi
        printf '过  验用/茭草视图.dao  复图逐字节相合\n'
        printf '茭草七问。拆末层、换原底，十二层截段 546 笔，另验大层号和整量边界。\n'
    elif [ "$1" = 截田借户 ]; then
        printf '借户换田。两题各放至十二倍，三次借弦差求大边，再验两路所得尺寸与换田前后的亩数。\n'
    elif [ "$1" = 截田价积 ]; then
        printf '截田价积。两价还两积，交第五至八问反求。另验 66 块圭田、128 块梯田与四块大田。\n'
    elif [ "$1" = 截田盈虚 ]; then
        printf '验  验用/截田视图.dao\n'
        if ! "$lu" 验用/截田视图.dao >"$work/盈虚.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/截田盈虚.svg "$work/盈虚.svg"; then
            tail -n 8 "$work/图讯" "$work/盈虚.svg" >&2
            die '截田盈虚复图有异。'
        fi
        printf '过  验用/截田视图.dao  复图逐字节相合\n'
        printf '以盈补虚。两道邪田、两道截田，432 条截线从两头求。另验四人倒截与五笔大数。\n'
    elif [ "$1" = 截田尖阔 ]; then
        printf '尖阔互求。以九章两道圭田起，复核第七至十二问，528 条截线从两头求，另验七笔大田。\n'
    elif [ "$1" = 截田半弦 ]; then
        printf '验  验用/截田共矢.dao\n'
        if ! "$lu" 验用/截田共矢.dao >"$work/共矢.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/截田共矢.svg "$work/共矢.svg"; then
            tail -n 8 "$work/图讯" "$work/共矢.svg" >&2
            die '截田共矢复图有异。'
        fi
        printf '过  验用/截田共矢.dao  复图逐字节相合\n'
        printf '按矢求半弦。60 组换数，每组交十四至十六问，另加半步辨尾。五笔大数只走先约。\n'
    elif [ "$1" = 截田比筹 ]; then
        printf '截田比筹。同圆两弧先约比径。放大书题、互素两矢、倍积增减一，复核三种方向。\n'
    elif [ "$1" = 三匹各开 ]; then
        printf '三匹各开。核七组三列，另查锦长二至一千及九个余零起点，各试复乘数上下差一。三粜四读各自核钱，84 份另出题验麦列。圭梯核扣积、开立留余与两田拼题。持钱两行再用来分丝，另核九百九十九种少半价。三斜田用两种问法求中股。直环分根换四块田，交换根再验。两和两较验换位与同积异弦。四形各开核同总异积。\n'
    elif [ "$1" = 沈球两深 ]; then
        printf '沈香截顶。核两深各自还径，36 组中 8 组恰截球心，另验原题、一万倍及九章锯道。酒珠两账验移整与通隅，另造 32 组。两问赎解核一文之利和月率两读。五人同放二十次，另换二十题。木球用布按实求长，换周率辨两拟。斜长核实旁和眉批，交叉错配，再退到分。锯材另换 42 组，股二十四列七对，回查四道旧题。四群雁以同列换 65 题，另查半只和重根。两弧从圆田取补差，另割八回，移到同径合验半圆。三事同伸另按比例逐组找，接四形，试同一百万合与不合。\n'
    elif [ "$1" = 两和还地 ]; then
        printf '两和还地。先从列还四根，再按地元辨句股。只给一个和，另穷尽十八、二十五、三十二、四十九所合各形。三边和与容圆径同开，转到锁套求周。再从上廉辨两幂，第五问只还两直边。第六、七问按周径拆列，取两较还户。八、九问只留末两较，交回明积。三幂各自还地，开弦另看余。\n'
    elif [ "$1" = 股列四根 ]; then
        printf '左右逢元二十一问。另开书列，换数还题，核两解、异读、余数及伪根。逐题见道码/交/左右逢元术.md。\n'
    elif [ "$1" = 两较取弦 ]; then
        printf '三才变通。按题独求，另验书列、换数与还题。详见道码/交/三才变通术.md。\n'
    elif [ "$1" = 和较正向 ]; then
        printf '四象朝元六问。核两开与还弦、十六组率、两列半步、十三事余积、半黄寻周及末列两处数位。详见道码/交/四象朝元术.md。\n'
    elif [ "$1" = 明积移较 ]; then
        printf "%s\n" "第 251 问。由六、四找回明积十二、八。核两列相消、四形还边及六十六组辨较。见验例/玉鉴五读/追八分之一.md。"
    elif [ "$1" = 配径辨弦 ]; then
        printf "%s\n" "第 171 问。先辨两弦能否配径，再立乙列。核五组两弧、七十二对换题与八个反例。见验例/玉鉴五读/配径辨弦.md。"
    elif [ "$1" = 同径反求弦差 ]; then
        printf "%s\n" "第 171、251、267 问。求弦差、立股列、辨明哪一行可省。见验例/玉鉴五读/三问相承.md。"
    elif [ "$1" = 九事追乘 ]; then
        printf "%s\n" "第 275 问。按较两行消、按平三行消，再换先收的幂。见验例/玉鉴五读/九事追乘.md。"
    elif [ "$1" = 六九留长 ]; then
        printf "%s\n" "第 275 问。前题留长、细草逐筹、两句分查、退幂辨枝。见验例/玉鉴五读/追三百二十一.md。"
    elif [ "$1" = 两枝还边 ]; then
        printf "%s\n" "第 287 问。先以两边通实，再换十三项，最后只凭通实筛四十七列。见验例/玉鉴五读/追一百一十二.md。"
    elif [ "$1" = 四象补草 ]; then
        printf "%s\n" "第 287 问。对读补草的字与筹，遮答还隅，再查换份与空廉。见验例/玉鉴五读/追四十一.md。"
    elif [ "$1" = 弦差追矢 ]; then
        printf '四元玉鉴第五读。核增设的条件、相消前的两积、立列所留的因子、反例与十四字异文。见验例/玉鉴五读/README.md。\n'
    elif [ "$1" = 两位同消 ]; then
        printf '四元玉鉴第四读。逐卷对照原列和换数，读法见验例/玉鉴四读/README.md。\n'
    elif [ "$1" = 通式取用 ]; then
        awk 'NR%2 { name=$0; next } { print name "  " $0 }' "$work/出"
    elif [ "$1" = 通式还边 ] || [ "$1" = 巧算取用 ]; then
        name=通式辨界
        if [ "$1" = 巧算取用 ]; then
            awk 'NR%2 { name=$0; next } { print name "  " $0 }' "$work/出"
            name=巧算辨界
        fi
        printf '验  验用/%s.dao\n' "$name"
        count=$(awk 'END {print NR-1}' "验用/$name.应")
        if ! "$lu" "验用/$name.dao" >"$work/出" 2>"$work/鸣" ||
           ! awk -v n="$count" 'NR<=n && !/^讼败：/ {bad=1} END {if (bad || n<1 || NR!=n+1) exit 1}' "$work/出" ||
           ! tail -n 1 "$work/出" >>"$work/鸣" ||
           ! diff -u "验用/$name.应" "$work/鸣"; then
            tail -n 8 "$work/出" "$work/鸣" >&2
            die "${name}的停因、停数或复算有异。"
        fi
        printf '过  验用/%s.dao  %s 次拦后复算\n' "$name" "$count"
        if [ "$1" = 巧算取用 ]; then
            printf '巧算随术。取舍与来处见道码/巧算.md。\n'
        else
            printf '玉鉴通式。独立给量，逐式回验。详见道码/术/通式/README.md。\n'
        fi
    elif [ "$1" = 直田交弦 ]; then
        printf '卷末六门。三田交弦，三十六棱查余，左右八双解五十九组，十二组过四门，四象五查尽六十四份。\n'
    elif [ "$1" = 锁套交环 ]; then
        printf '锁套吞容十九问。核 78 组余地，其中 26 组转方田。另核三种斜隙、同径、换池与梯田两头。\n'
    elif [ "$1" = 果垛末五 ]; then
        printf '果垛末五问。十五的余积交茭草，换出后五题。另核底积 100 组，底倍 27 组，四笔大底，末排同数九对。\n'
    elif [ "$1" = 两垛交数 ]; then
        printf '果垛十四、十五。合积 144 组，余积 84 组，互核原列、简列与相邻底。另验九组大底与整份同而余数异。\n'
    elif [ "$1" = 台垛对层 ]; then
        if ! "$lu" 验用/台垛视图.dao >"$work/台垛.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/三角台垛.svg "$work/台垛.svg"; then
            tail -n 8 "$work/图讯" "$work/台垛.svg" >&2
            die '三角台垛复图有异。'
        fi
        printf '过  验用/台垛视图.dao  复图逐字节相合\n'
        printf '果垛八至十一。三角台 136 组逐排对底与列，另核大底。方台、刍童、刍甍逐层点数，与两端补差互核 216 组。\n'
    elif [ "$1" = 方排交圆锥 ]; then
        printf '如像二交果垛七、十三、十二。方垛转圆锥，十三问余果给丙，丙多一层再分圆锥。\n'
    elif [ "$1" = 招兵交果垛 ]; then
        printf '中卷交下卷。由招兵账造果垛题，底三至十七，六问逐层核量，两路还底，合九十组。\n'
    elif [ "$1" = 如像方圆 ]; then
        if ! "$lu" 验用/如像视图.dao >"$work/方圆.svg" 2>"$work/图讯" ||
           [ -s "$work/图讯" ] || ! cmp -s ../验例/方排与圆心.svg "$work/方圆.svg"; then
            tail -n 8 "$work/图讯" >&2
            die '方排与圆心复图有异。'
        fi
        printf '过  验用/如像视图.dao  复图逐字节相合\n'
        printf '如像招数。方排交圆排，逐日核 24 次。另核 60 列、五笔放大题与百万日的简列。\n'
    elif [ "$1" = 截田车辋 ]; then
        printf '截田车辋。十八问小弧接环田。两周留余，另核两条半圆、三组弦未尽、九十次定向和两笔大数。\n'
    elif [ "$1" = 截田合弧 ]; then
        printf '截田合弧。从十六、十七问各取一弧。两路核 32 题，另试两笔开方有余、两笔大数。\n'
    elif [ "$1" = 廪粟交数 ]; then
        printf '廪粟六问两轮交数，三读还斛。两囤 60 组、开周 90 笔、三事 48 题，另验双解和大数。圆囤 60 高接商功圆台。\n'
    elif [ "$1" = 商功还土 ]; then
        printf '商功七问。壕池还土、留因求深、补圆较积，堤台互换尺寸，衰分核四日及六十日工钱。\n'
    elif [ "$1" = 和分接弦 ]; then
        printf '和分十三问。三台接弦，三田各走九问，辨田 160 组。再看大数留率、九问互校。\n'
    elif [ "$1" = 混和以重求周 ]; then
        printf '如意混和。三笔隐积按重求周，三笔改重皆无整周。九事取七积，五组回验两垛。\n'
    else
        printf '直段、三才、田术交数入混积。方、梯、圭 68 组，另核两尖、圆径、上下周、弧田与车辋。\n'
    fi
    exit 0
    ;;
esac

if [ "${1:-}" = --如像 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --如像。'
    for name in 如像辨积 如像逐日; do
        printf '验  验用/%s.dao\n' "$name"
        if ! "$lu" "验用/$name.dao" >"$work/出" 2>"$work/鸣" ||
           [ -s "$work/鸣" ] || ! diff -u "验用/$name.应" "$work/出"; then
            tail -n 8 "$work/出" "$work/鸣" >&2
            die "$name 有异。"
        fi
        printf '过  验用/%s.dao\n' "$name"
    done
    printf '五问逐日 120 组，另核三角嵐峰、还原夹注及人八两读。\n'
    exit 0
fi

if [ "${1:-}" = --截田 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --截田。'
    for name in 截田夹矢 截田同径 截田逐带 截田校读 截田辨兆; do
        printf '验  验用/%s.dao\n' "$name"
        if ! "$lu" "验用/$name.dao" >"$work/出" 2>"$work/鸣" ||
           [ -s "$work/鸣" ] || ! diff -u "验用/$name.应" "$work/出"; then
            tail -n 8 "$work/出" "$work/鸣" >&2
            die "$name 有异。"
        fi
        printf '过  验用/%s.dao\n' "$name"
    done
    printf '课分 625 组，夹矢 96 题及 3 笔有根题，四人逐带 256 组，另验四不等田、两处校字、同径择根、前问造题反求与九点辨兆。\n'
    exit 0
fi

if [ "${1:-}" = --交参 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --交参。'
    printf '验  验用/交参逐排.dao\n'
    if ! "$lu" 验用/交参逐排.dao >"$work/出" 2>"$work/鸣" ||
       ! printf '%s\n' '724' '11' | diff -u - "$work/出" ||
       ! awk '$0!="箭积交参：无合题的整排" {bad=1} END {if (bad || NR!=288) exit 1}' "$work/鸣"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        die '箭积的整排、同和别解或停因有异。'
    fi
    printf '交参 144 对外周，共 724 笔，含同和两解 11 笔。奇数周和两路均停。\n'
    if ! "$lu" 验用/交参交周.dao >"$work/出" 2>"$work/鸣" ||
       [ -s "$work/鸣" ] || ! diff -u 验用/交参交周.应 "$work/出"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        die '箭积七问的交数、三角还差或子母同约有异。'
    fi
    printf '过  验用/交参交周.dao  七问交数，同周与换率各 96 组，另验大数。\n'
    exit 0
fi

if [ "${1:-}" = --茭草 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --茭草。'
    printf '验  验用/茭草逐底.dao\n'
    if ! "$lu" 验用/茭草逐底.dao >"$work/出" 2>"$work/鸣" ||
       ! printf '%s\n' '224' | diff -u - "$work/出" ||
       ! awk '$0!="茭草形段：总数不能还整底" {bad=1} END {if (bad || NR!=448) exit 1}' "$work/鸣"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        die '茭草的层积、还底或停因有异。'
    fi
    printf '茭草 224 组。两路得积并还底，多一束或一文两路均停。\n'
    exit 0
fi

if [ "${1:-}" = --蒲葭 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --蒲葭。'
    printf '验  验用/蒲葭试分.dao\n'
    if ! "$lu" 验用/蒲葭试分.dao >"$work/出" 2>"$work/鸣" ||
       ! printf '%s\n' '[396, 76, 320]' | diff -u - "$work/出" ||
       ! awk '$0!="或问歌彖：两梢可相接，水深非有理数" {bad=1} END {if (bad || NR!=640) exit 1}' "$work/鸣"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        die '蒲葭的试分、两路所得或停因有异。'
    fi
    printf '蒲葭 396 组。76 组两路与试分逐量相同，320 组水深非有理数，两路均停。\n'
    exit 0
fi

if [ "${1:-}" = --合余 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --合余。'
    printf '验  验用/大衍互核.dao\n'
    if ! "$lu" 验用/大衍互核.dao >"$work/出" 2>"$work/鸣" ||
       ! printf '%s\n' '[303, 138]' | diff -u - "$work/出" ||
       ! awk '$0!="大衍总数术：余差不尽公等" {bad=1} END {if (bad || NR!=138) exit 1}' "$work/鸣"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        printf '合余的实得、停数或鸣讯与预录不合。\n' >&2
        exit 1
    fi
    printf '合余 441 组，303 组首数和周期相合，138 组无解均停\n'
    exit 0
fi

if [ "${1:-}" = --斛历 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --斛历。'
    printf '验  验用/斛历互核.dao\n'
    rc=0
    "$lu" 验用/斛历互核.dao >"$work/出" 2>"$work/鸣" || rc=$?
    printf 'rc%s\n' "$rc" >>"$work/出"
    if [ "$rc" -ne 0 ] || ! diff -u 验用/斛历互核.应 "$work/出" ||
       ! awk '$0!="治历推闰术：气所弃不敷补朔" {bad=1} END {if (bad || NR!=90) exit 1}' "$work/鸣"; then
        tail -n 5 "$work/出" "$work/鸣" >&2
        die '斛历互核的实得、停数或鸣讯与预录不合。'
    fi
    printf '三斛 60 组。古历逐年走 3040 年。借补 100 组，55 组借补相合，45 组两路均停。\n'
    exit 0
fi

if [ "${1:-}" = --停验 ]; then
    [ "$#" -eq 1 ] || die '停验覆盖各术，请单独运行 bash 道码/跑.sh --停验。'
    for name in 直停 接险; do
        src="停验/$name.dao"
        expected="停验/$name.应"
        [ -f "$src" ] && [ -f "$expected" ] || die "缺停验卷或应答 $name"
        printf '验  %s\n' "$src"
        rc=0
        "$lu" "$src" >"$work/出" 2>"$work/鸣" || rc=$?
        if [ "$name" = 直停 ]; then
            # 不能把找不到函数、语法错、退出码恰为 1 算作守住了条件。
            if [ "$rc" -ne 1 ] || [ -s "$work/出" ] ||
               ! grep -Fq '断不立：「所有率子」当不等于 0，实为 0' "$work/鸣"; then
                cat "$work/出" "$work/鸣" >&2
                exit 1
            fi
            head -n 1 "$work/鸣" >"$work/实得"
        else
            # 每条原定鸣讯须在标准错误中出现一次，化块逐次输出讼败，最后另有一行正常实得。
            count=$(awk 'END {print NR-2}' "$expected")
            if [ "$rc" -ne 0 ] || ! awk -v n="$count" '
                NR<=n && !/^讼败：/ {bad=1}
                END {if (bad || n<1 || NR!=n+1) exit 1}
            ' "$work/出"; then
                cat "$work/出" "$work/鸣" >&2
                exit 1
            fi
            cat "$work/鸣" >"$work/实得"
            tail -n 1 "$work/出" >>"$work/实得"
        fi
        printf 'rc%s\n' "$rc" >>"$work/实得"
        diff -u "$expected" "$work/实得" || exit 1
        printf '过  %s\n' "$src"
    done
    printf '直停 1 次，接险 %s 次，接后复算相合\n' "$count"
    exit 0
fi

if [ "${1:-}" = --玉鉴 ]; then
    shift
    ruby -EUTF-8 ../验例/玉鉴问次.rb --篇 "$@" >"$work/玉鉴篇" || die '请查玉鉴问次或分卷名。'
    set --
    while IFS= read -r name; do
        [ -f "自验/$name.dao" ] && [ -f "自验/$name.应" ] || die "缺玉鉴自验或应答 $name"
        set -- "$@" "$name"
    done <"$work/玉鉴篇"
    [ "$#" -gt 0 ] || die '玉鉴篇目为空。'
    printf '四元玉鉴按书序验 %s 篇，每篇正验、自验各一卷。\n' "$#"
fi

# 古术对书答，今术对独立算例。空参仍跑全库。
scope=全部
case "${1:-}" in
    --古术|--今术) [ "$#" -eq 1 ] || die '按类复跑时请勿另给术名。'; scope=$1; shift ;;
esac
if [ "$#" -eq 0 ]; then
    for path in 术/*.dao 今术/*.dao; do
        [ -f "$path" ] || die "未找到术篇 $path"
        case "$scope/$path" in --古术/今术/*|--今术/术/*) continue ;; esac
        name=${path##*/}
        set -- "$@" "${name%.dao}"
    done
fi

passed=0
failed=0
check() {
    local group=$1 name=$2 art=${3:-$2} src expected rc count
    src="$group/$name.dao"
    expected="$group/$name.应"
    [ -f "$src" ] && [ -f "$expected" ] || die "缺验卷或应答 $group/$name"
    [ "$(tail -n 1 "$expected")" = rc0 ] || die "应答须以 rc0 收尾 $expected"
    count=$(awk 'END {print NR-1}' "$expected")
    [ "$count" -gt 0 ] || die "空验卷 $expected"
    if [ "$group" = 验 ]; then
        [ -f "../验例/$name.tsv" ] || die "缺题表 $name"
        if [ "$art" = 八角田术 ] || [ "$art" = 锁套吞容术 ] || [ "$art" = 方程正负术 ] || [ "$art" = 杂范类会术 ] || [ "$art" = 两仪合辙术 ] || [ "$art" = 左右逢元术 ] || [ "$art" = 三才变通术 ] || [ "$art" = 四象朝元术 ]; then
            bash ../验例/对读.sh "../验例/$name.tsv" || die '八角田、锁套、方程正负、杂范、两仪合辙、左右逢元、三才变通或四象朝元与原文有异。'
        fi
        if [ "$art" = 果垛叠藏术 ] || [ "$art" = 堆积还源术 ]; then
            bash ../验例/对读.sh "../验例/$name.tsv" || die '堆积或果垛与原文有异。'
        fi
        if [ "$art" = 如像招数术 ]; then
            bash ../验例/对读.sh "../验例/$name.tsv" || die '如像招数两账或原文有异。'
        fi
        if [ "$art" = 或问歌彖术 ]; then
            # 依术试算与题面校字分开查。不能去掉第八问的待校标记。
            bash ../验例/对读.sh "../验例/$name.tsv" || die '歌彖的题数或校读记录有异。'
        fi
        # 核对三制是否立在术篇中，只认头注，不接受后文出现同名词。
        awk '
          BEGIN {split("原制 算制 还制", names, " ")}
          NR>=10 && NR<=12 {
            prefix="# " names[NR-9] "："
            if (index($0,prefix)!=1) exit 1
            $0=substr($0,length(prefix)+1)
            if ($0 !~ /[^[:space:]]/ || $0 ~ /待校/) exit 1
          }
          END {if (NR<12) exit 1}
        ' "术/$art.dao" || die "$art 须在样后依次写原制、算制、还制。"

        # 只拼接题表已有的各栏。折升、计算和还制均由道码完成。
        awk -F '\t' '
          NR==1 {
            width=NF
            for (i=1;i<=NF;i++) {
              if (col[$i]) exit 1
              col[$i]=i
              # 同题另有注答或中间量时，按题表列序逐字比对。
              if (index($i,"并验·")==1) {
                label[i]=substr($i,length("并验·")+1)
                if (label[i]=="") exit 1
              }
              if ($i ~ /^答.*子$/) num=i
              if ($i ~ /^答.*母$/) den=i
            }
            a=col["原制"]; b=col["算制"]; c=col["还制"]
            book=col["原答"] ? col["原答"] : col["九章原答"]
            other=col["对读原答"] ? col["对读原答"] : col["孙子原答"]
            inNum=col["入升子"]; inDen=col["入升母"]
            if ($1!="题号" || !num || !den || !a || !b || !c || !book) exit 1
            if ((inNum==0)!=(inDen==0)) exit 1
            next
          }
          {
            if (NF!=width || !$1 || seen[$1]++) exit 1
            if ($a !~ /[^[:space:]]/ || $b !~ /[^[:space:]]/ || $c !~ /[^[:space:]]/) exit 1
            if ($a $b $c ~ /待校/ || $book=="") exit 1
            line=$1 " " $num "/" $den
            if (inNum) line=line " 入" $inNum "/" $inDen "升"
            word=$book
            if (col["依草答"]) {
              if ($1!="衍11" || sub(/常度三度九十度初行率/,"常度三度九十分初行率",word)!=1 ||
                  word!=$(col["依草答"])) exit 1
            } else if ($1=="衍11") exit 1
            line=line " " word
            if (other && $other!="") line=line " " $other
            for (i=1;i<=width;i++) if (i in label) {
              if ($i !~ /[^[:space:]]/ || $i ~ /待校/) exit 1
              line=line " " label[i] "=" $i
            }
            print line
          }
          END { print "rc0" }
        ' "../验例/$name.tsv" >"$work/书答" || die "$name 请查题表列名、题号和三制。待校项须单列。"
        cmp -s "$expected" "$work/书答" || die "$name 题表与应答不合，请核对题号、子母、入量和原答。"
    fi
    rc=0
    "$lu" "$src" >"$work/实得" 2>&1 || rc=$?
    printf 'rc%s\n' "$rc" >>"$work/实得"
    if [ "$rc" -eq 0 ] && cmp -s "$expected" "$work/实得"; then
        case "$src" in
            今验/*) printf '过  %s  %s 行\n' "$src" "$count" ;;
            初读/纳丝.dao) printf '过  %s  1 题（分得、还原共 %s 行）\n' "$src" "$count" ;;
            验用/兵曹.dao) printf '过  %s  %s 题（十一问合字，给绢一问依尺还丈）\n' "$src" "$count" ;;
            验/或问歌彖术.dao) printf '过  %s  %s 行（十一问核书答，第八问依术试算，和寸待校）\n' "$src" "$count" ;;
            验/商功修筑术.dao) printf '过  %s  %s 题（第一问壕深余分依寸异，另列实算）\n' "$src" "$count" ;;
            验/缀术推星术.dao) printf '过  %s  %s 题（依草，原答有异）\n' "$src" "$count" ;;
            验用/缉古待校.dao|验用/七库*|验用/商余互核.dao|验用/演纪*|验用/推星*|验用/重差*|验用/景差*|验用/重矩*|验用/清渊*|验用/登望*|验用/孙子递乘.dao|验用/孙子粮率.dao|验用/筹留因互核.dao|验用/粮率*|验用/粟米通率.dao|验用/筹算*|验用/十四减.dao|验用/九年仓耗.dao|验用/损益过关.dao|验用/十二管.dao|验用/脚价逐位.dao|验用/脚价异数.dao|验用/脚价合筹.dao|验用/进退长筹.dao|验用/身外加减.dao|验用/仓曹.dao|验用/并积互核.dao|验用/端匹对读.dao|验用/满余互核.dao|验用/集曹另问.dao|验用/金曹互读.dao|验用/逐等互核.dao|验用/纳分互核.dao) printf '过  %s  %s 行\n' "$src" "$count" ;;
            *) printf '过  %s  %s 题\n' "$src" "$count" ;;
        esac
        passed=$((passed + 1))
    else
        printf '异  %s\n' "$src" >&2
        diff -u "$expected" "$work/实得" >&2 || :
        failed=$((failed + 1))
    fi
}
if [ "${1:-}" = --初读 ]; then
    shift
    if [ "$#" -eq 0 ]; then
        set -- 今有 约分 平分 纳丝 分丝 备席 并绢 分粜推原 大衍通数 治历推闰
    fi
    for name in "$@"; do
        case "$name" in
            今有|约分|平分|纳丝|分丝|备席|并绢|分粜推原|大衍通数|治历推闰) ;;
            *) die "初读没有这一问 ${name}。可选今有、约分、平分、纳丝、分丝、备席、并绢、分粜推原、大衍通数、治历推闰。" ;;
        esac
    done
    for name in "$@"; do
        printf '读  %s\n' "$name"
        check 初读 "$name"
        [ "$failed" -eq 0 ] || exit 1
        sed '$d' "$work/实得"
    done
    exit 0
fi
if [ "${1:-}" = --七库 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --七库。'
    bash ../验例/七库对读.sh
    check 验用 七库足钱
    [ "$failed" -eq 0 ] || exit 1
    printf '足钱与周期  '
    head -n 1 "$work/实得"
    check 验用 七库借数
    [ "$failed" -eq 0 ] || exit 1
    printf '试遍借数，能合七余时甲分得  '
    tail -n 3 "$work/实得" | head -n 1
    check 验用 七库旧会
    [ "$failed" -eq 0 ] || exit 1
    printf '账目、全折合、整陌带零合、旁按、旁按与全折合  '
    tail -n 2 "$work/实得" | head -n 1
    printf '仍有差异。末两列为书数减并记数、倒推足钱减应缴足钱。\n'
    grep -E '^(乙小|己小|庚小) ' "$work/实得"
    check 验用 商余互核
    [ "$failed" -eq 0 ] || exit 1
    printf '自拟逐组扣与大积商余  '
    head -n 1 "$work/实得"
    exit 0
fi
if [ "${1:-}" = --兵曹 ] || [ "${1:-}" = --兵曹读卷 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 --兵曹 或 --兵曹读卷。'
    bash ../验例/兵曹对读.sh
    check 验用 兵曹读卷
    [ "$failed" -eq 0 ] || exit 1
    if [ "$1" = --兵曹读卷 ]; then
        printf '各题依次为问、答、术中的整数。第六问另列夹注。\n'
        sed '$d' "$work/实得"
        exit 0
    fi
    for name in 兵曹 端匹对读 并积互核; do
        printf '验  验用/%s.dao\n' "$name"
        check 验用 "$name"
        [ "$failed" -eq 0 ] || exit 1
        case "$name" in
            兵曹)
                sed '$d' "$work/实得"
                printf '第七问原作「竒三文」，按尺还丈得「竒三丈」。底稿照存。\n' ;;
            端匹对读)
                awk 'NR==1 {print "每端、每匹的尺数  兵曹术文 ",$0}
                     NR==2 {print "夏侯阳明文 ",$0}
                     NR==3 {print "夏侯阳两问反求 ",$0}
                     NR==4 {print "孙子依字连乘 ",$0}
                     NR==5 {print "给布依兵曹  端、余寸 ",$0}
                     NR==6 {print "给布试代孙子  端、余寸 ",$0}
                     NR==7 {print "给绢  疋、余尺、折丈 ",$0}' "$work/实得" ;;
            并积互核)
                awk 'NR==1 {print "小数目逐笔互核 ",$0}
                     NR==2 {print "排法总数、四笔各触发进位的次数 ",$0}
                     NR==3 || NR==4 {print "积和位数、商、余 ",$0}' "$work/实得" ;;
        esac
    done
    if ! "$lu" 验用/兵曹视图.dao >"$work/兵.svg" 2>"$work/图讯" ||
        [ -s "$work/图讯" ] || ! cmp -s ../验例/四笔并绢.svg "$work/兵.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/四笔并绢.svg "$work/兵.svg" >&2 || :
        die '兵曹复图有异。'
    fi
    printf '过  验用/兵曹视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --集曹 ] || [ "${1:-}" = --集曹读卷 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 --集曹 或 --集曹读卷。'
    bash ../验例/集曹对读.sh
    check 验用 集曹读卷
    [ "$failed" -eq 0 ] || exit 1
    if [ "$1" = --集曹读卷 ]; then
        printf '各题依次为问、答、术中的整数。第五问术末按书保留换麦的八千。\n'
        sed '$d' "$work/实得"
        exit 0
    fi
    for name in 集曹 集曹另问 满余互核; do
        printf '验  验用/%s.dao\n' "$name"
        check 验用 "$name"
        [ "$failed" -eq 0 ] || exit 1
        case "$name" in
            集曹) sed '$d' "$work/实得" ;;
            集曹另问)
                awk 'NR==1 {print "换麦  题答斛、依八千直除的子母、倒求的法 ",$0}
                     NR==2 {print "整得、实余、余得子母、余本子母";print "麻  升率 ",$0}
                     NR==3 {print "麻  斗率 ",$0}
                     NR==4 {print "梨  按比例 ",$0}
                     NR==5 {print "梨  整批另问，批、枚、余文 ",$0}
                     NR==6 {print "满席、余客、备席、空位 ",$0}
                     NR==7 {print "整除不添席 ",$0}
                     NR==8 {print "夏侯阳 ",$0}' "$work/实得" ;;
            满余互核) awk 'NR==1 {print "备席小题 ",$0} NR==2 {print "易物小题 ",$0}' "$work/实得" ;;
        esac
    done
    if ! "$lu" 验用/集曹视图.dao >"$work/集.svg" 2>"$work/图讯" ||
        [ -s "$work/图讯" ] || ! cmp -s ../验例/席与梨.svg "$work/集.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/席与梨.svg "$work/集.svg" >&2 || :
        die '集曹复图有异。'
    fi
    printf '过  验用/集曹视图.dao  复图逐字节相合\n'
    exit 0
fi
# 出题卷读底稿。答题卷在另一目录中运行，只带闭卷所需的道码与一份题面。
# 答卷回到这里才与原应比对。目录分开只为隔开输入，不限制宿主文件权限。
jin_exam() {
    local room="$work/闭卷" src name rc key
    mkdir -p "$room/术" "$room/验用"
    for src in 术/{今有术,其率术,合分术,均输术,损益术,方堢壔术,约分术,衰分术}.dao \
               验用/{丝帛,互核,五曹读数,少广,市物,损益还量,斗升,正脚还辞,还制,金曹闭卷,金曹题面}.dao; do
        cp "$src" "$room/$src"
    done
    "$lu" 验用/金曹出题.dao >"$work/原题"
    cp 验用/金曹换数.题 "$work/换题"
    for name in 原题 换题; do
        awk '$0!~/^今有/ || /答曰|術曰/ {bad=1} END{if(NR!=10||bad)exit 1}' "$work/$name" ||
            die "金曹$name 须为十行净题。"
        if [ "$name" = 原题 ]; then key=金曹; else key=金曹换数; fi
        printf '验  金曹闭卷  %s\n' "$name"
        cp "$work/$name" "$room/题"
        rc=0
        (cd "$room" && "$lu" 验用/金曹闭卷.dao 题) >"$work/实得" 2>&1 || rc=$?
        printf 'rc%s\n' "$rc" >>"$work/实得"
        if [ "$rc" -ne 0 ] || ! cmp -s "验用/$key.应" "$work/实得"; then
            diff -u "验用/$key.应" "$work/实得" >&2 || :
            die "金曹闭卷 $name 实得有异。"
        fi
        printf '过  金曹闭卷  %s  10 题\n' "$name"
        if [ "$1" = --金曹闭卷 ]; then
            sed '$d' "$work/实得" | paste "$work/$name" -
        fi
    done
}
if [ "${1:-}" = --金曹 ] || [ "${1:-}" = --金曹读卷 ] || [ "${1:-}" = --金曹闭卷 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 --金曹、--金曹读卷 或 --金曹闭卷。'
    bash ../验例/金曹对读.sh
    if [ "$1" = --金曹闭卷 ]; then
        jin_exam "$1"
        exit 0
    fi
    check 验用 金曹读卷
    [ "$failed" -eq 0 ] || exit 1
    if [ "$1" = --金曹读卷 ]; then
        printf '每题依次为问、答、术中的整数。另从孙子、夏侯阳两书核黍至石的进率。\n'
        sed '$d' "$work/实得"
        exit 0
    fi
    jin_exam "$1"
    for name in 金曹 金曹互读 逐等互核 纳分互核; do
        printf '验  验用/%s.dao\n' "$name"
        check 验用 "$name"
        [ "$failed" -eq 0 ] || exit 1
        case "$name" in
            金曹) sed '$d' "$work/实得" ;;
            金曹互读) head -n 2 "$work/实得" ;;
            纳分互核)
                awk 'NR==1 {print "纳分小题 ",$0} NR==2 {print "通量与商的十进位数 ",$0}
                     NR==3 {print "逐等商和公余 ",$0}
                     NR==4 {print "原题的斤、两、铢、絫、黍 ",$0}
                     NR==5 {print "公余少记一黍后还出的量 ",$0}
                     NR==6 {print "原量、另量、相差（黍） ",$0}' "$work/实得" ;;
            逐等互核)
                printf '逐等小题  '
                head -n 1 "$work/实得"
                printf '一除七的位数、末余与还实  '
                sed -n '2p' "$work/实得" ;;
        esac
    done
    if ! "$lu" 验用/金曹视图.dao >"$work/丝.svg" 2>"$work/图讯" ||
        [ -s "$work/图讯" ] || ! cmp -s ../验例/七百三十八户分丝.svg "$work/丝.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/七百三十八户分丝.svg "$work/丝.svg" >&2 || :
        die '金曹分丝复图有异。'
    fi
    printf '过  验用/金曹视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --卷上 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --卷上。'
    bash ../验例/对读.sh ../验例/校斛术.tsv
    bash ../验例/卷上对读.sh
    bash ../验例/粟米连读.sh
    check 验 校斛术
    [ "$failed" -eq 0 ] || exit 1
    for name in 积步变米 仓曹 孙子三窖; do
        check 验用 "$name"
        [ "$failed" -eq 0 ] || exit 1
    done
    printf '卷上  复得书答 9 问。旁读仓曹 11 问合，方窖 1 问存疑。孙子三窖 3 问合。\n'
    exit 0
fi
if [ "${1:-}" = --卷中 ]; then
    shift
    [ "$#" -le 1 ] || die '卷中一次只选一节，省略节名则全跑。'
    case "${1-全卷}" in
        全卷) set -- 求地税 分禄料 计给粮 定脚价 称轻重 ;;
        求地税|分禄料|计给粮|定脚价|称轻重) ;;
        *) die '卷中可选求地税、分禄料、计给粮、定脚价、称轻重。' ;;
    esac
    bash ../验例/卷中对读.sh
    for section in "$@"; do
        printf '验  卷中/%s\n' "$section"
        case "$section" in
            定脚价)
                bash ../验例/对读.sh ../验例/定脚价术.tsv
                bash ../验例/脚价对读.sh
                check 验 定脚价术
                [ "$failed" -eq 0 ] || exit 1
                cp "$work/实得" "$work/脚价实得"
                check 验用 脚价逐位 ;;
            称轻重) bash ../验例/轻重对读.sh; check 验用 称轻重 ;;
            *) check 验用 "$section" ;;
        esac
        [ "$failed" -eq 0 ] || exit 1
        if [ "$section" = 分禄料 ]; then
            if ! "$lu" 验用/十官视图.dao >"$work/禄.svg" 2>"$work/图讯" ||
               [ -s "$work/图讯" ] || ! cmp -s ../验例/十官余钱.svg "$work/禄.svg"; then
                cat "$work/图讯" >&2
                diff -u ../验例/十官余钱.svg "$work/禄.svg" >&2 || :
                die '十官余钱复图有异。'
            fi
            printf '过  验用/十官视图.dao  复图逐字节相合\n'
        fi
        if [ "$#" -eq 1 ]; then
            if [ "$section" = 定脚价 ]; then
                sed -n '1p;2p' "$work/脚价实得" | awk '{print $3}'
                sed -n '6p' "$work/实得"
                sed -n '3p;4p' "$work/脚价实得" | awk '{print $3}'
            else
                sed '$d' "$work/实得"
            fi
        fi
    done
    if [ "$#" -eq 5 ]; then
        printf '卷中  五节六卷  复得书答 29 问（旧卷另带的邻题不重计）\n'
    fi
    exit 0
fi
if [ "${1:-}" = --轻重 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --轻重。'
    bash ../验例/轻重对读.sh
    check 验用 称轻重
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    exit 0
fi
if [ "${1:-}" = --卷下 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --卷下。'
    bash ../验例/对读.sh ../验例/损益术.tsv ../验例/定脚价术.tsv ../验例/进退位法.tsv
    for subject in 损益 脚价 进退 省算 卷下; do
        bash "../验例/${subject}对读.sh"
    done
    printf '以下按整卷复跑，含邻卷题。末行只数卷下总账标出的答辞。\n'
    for name in 说诸分 脚价逐位 脚价异数 布绢省算; do
        printf '验  验用/%s.dao\n' "$name"
        check 验用 "$name"
        [ "$failed" -eq 0 ] || exit 1
    done
    for name in 损益术 定脚价术 进退位法; do
        printf '验  验/%s.dao\n' "$name"
        check 验 "$name"
        [ "$failed" -eq 0 ] || exit 1
    done
    printf '说诸分  44 问  复得书答 42 问  复现差额 2 问（绢、米）\n'
    exit 0
fi
if [ "${1:-}" = --进退 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --进退。'
    bash ../验例/对读.sh ../验例/进退位法.tsv
    bash ../验例/进退对读.sh
    printf '商余等依次为整筹、余筹和所退的十进位数。\n'
    check 验 进退位法
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '末三行依次列正、脚、试从总额直接扣两成所得、两种读法之差。米脚列推算值，添一文为设问。\n'
    check 验用 身外加减
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '先消列两因与尚须退的等数。后两次退位都从全积起算。\n'
    check 验用 进退长筹
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    if ! "$lu" 验用/进退视图.dao >"$work/位.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/同乘四十二.svg "$work/位.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/同乘四十二.svg "$work/位.svg" >&2 || :
        die '同乘四十二复图有异。'
    fi
    printf '过  验用/进退视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --省算 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --省算。'
    bash ../验例/省算对读.sh
    check 验用 布绢省算
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    exit 0
fi
if [ "${1:-}" = --脚价 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --脚价。'
    bash ../验例/对读.sh ../验例/定脚价术.tsv
    bash ../验例/脚价对读.sh
    check 验 定脚价术
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '逐位依次记钱实（氂）、整端或匹、余钱（氂）、进尺的实、尾辞。另验折绢和匹价。\n'
    check 验用 脚价逐位
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '以下两题有异。依问、依答、依草分列，未入相合数。\n'
    check 验用 脚价异数
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '自拟大数。另以长筹相加，再逐笔验各价所占的分数。\n'
    check 验用 脚价合筹
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    if ! "$lu" 验用/脚价视图.dao >"$work/脚.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/一布三色.svg "$work/脚.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/一布三色.svg "$work/脚.svg" >&2 || :
        die '一布三色复图有异。'
    fi
    printf '过  验用/脚价视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --损益 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --损益。'
    bash ../验例/对读.sh ../验例/损益术.tsv ../验例/盈金术.tsv ../验例/重今有术.tsv ../验例/减分术.tsv
    bash ../验例/损益对读.sh
    check 验 损益术
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    for item in 十四减 九年仓耗 损益过关 十二管; do
        case "$item" in
            十四减) printf '孙子十四句。原句、所减、所余。末行与减01分读。\n';;
            九年仓耗) printf '年次、照书累计耗升、另设逐年按余再耗、相差升数。\n';;
            损益过关) printf '九章旧题。依次给每斤钱、原米斗、原金斤。\n';;
            十二管) printf '五經算術。原句、长（寸）、实（一寸 19683）。執始只对整实，余和短数另算。\n';;
        esac
        check 验用 "$item"
        [ "$failed" -eq 0 ] || exit 1
        sed '$d' "$work/实得"
    done
    if ! "$lu" 验用/律管视图.dao >"$work/管.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/三分损益.svg "$work/管.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/三分损益.svg "$work/管.svg" >&2 || :
        die '三分损益复图有异。'
    fi
    printf '过  验用/律管视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --粮率 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --粮率。'
    bash ../验例/对读.sh ../验例/今有术.tsv
    bash ../验例/粟米连读.sh
    bash ../验例/粮率对读.sh
    for item in 孙子粮率 粮率互核 粮率长分 筹留因互核 粟米通率; do
        case "$item" in
            孙子粮率) printf '原句、约率、待查一端、物率、物名。明为两名俱明，推为依表试读。\n';;
            粮率互核) printf '九章五问，入升、得升与原答。另核倒求及中途只留整升。\n';;
            粮率长分) printf '自拟长分，两次分别放大初量的子、母。\n';;
            筹留因互核) printf '筹留因上下各自倒序，分别核小因和长因组数。\n';;
            粟米通率) printf '另验二十物两两相换，组数如下。\n';;
        esac
        check 验用 "$item"
        [ "$failed" -eq 0 ] || exit 1
        sed '$d' "$work/实得"
    done
    if ! "$lu" 验用/粮率视图.dao >"$work/粮率.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/米余成饭.svg "$work/粮率.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/米余成饭.svg "$work/粮率.svg" >&2 || :
        die '米余成饭复图有异。'
    fi
    printf '过  验用/粮率视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --筹算 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --筹算。'
    bash ../验例/对读.sh ../验例/筹算乘除法.tsv
    bash ../验例/筹算对读.sh
    check 验 筹算乘除法
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    for item in 筹算逐位 筹算九九 筹算互核 筹算长积; do
        printf '验  %s\n' "$item"
        check 验用 "$item"
        [ "$failed" -eq 0 ] || exit 1
        case "$item" in
            筹算九九) sed -n '6p;11p;18p;42p;55p' "$work/实得";;
            筹算互核) printf '原生互核（乘、除）／长积（积位、商位、余）／先约还余（商、余位）\n'; sed '$d' "$work/实得";;
            筹算长积) printf '自拟续算，次、积位数、积、商、余\n'; sed '$d' "$work/实得";;
            *) sed '$d' "$work/实得";;
        esac
    done
    if ! "$lu" 验用/筹算视图.dao >"$work/筹算.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/筹算中位.svg "$work/筹算.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/筹算中位.svg "$work/筹算.svg" >&2 || :
        die '筹算中位复图有异。'
    fi
    printf '过  验用/筹算视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --递乘 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --递乘。'
    bash ../验例/递乘对读.sh
    check 验用 孙子递乘
    [ "$failed" -eq 0 ] || exit 1
    printf '次  两因  积  人数  商  余  书答  算答\n'
    awk '
        NR<=11 {split($8,s,"人分之人得"); print $1,$2,$3,$4,$5,$6,$7,s[2],$9}
        $1=="返验" {print "第" $2 "条，依书答乘回得", $3, "少", $4, "每人少", $5, "下条人数", $6}
        $1=="换数" {print "自拟换数", $2, "乘", $3, "分与", $4, "人，商", $5, "余", $6}
        $1=="续算" {print "自拟续算第" $2 "条", $3, "乘", $4, "分与", $5, "人，商", $6, "余", $7}
    ' "$work/实得"
    if ! "$lu" 验用/递乘分格.dao >"$work/递乘.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/递乘分格.svg "$work/递乘.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/递乘分格.svg "$work/递乘.svg" >&2 || :
        die '递乘分格复图有异。'
    fi
    printf '过  验用/递乘分格.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --缉古 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --缉古。'
    (
        cd ..
        grep '  文本底稿/緝古算經.md$' 底稿.sha256 >"$work/缉古底稿"
        if command -v sha256sum >/dev/null; then sha256sum -c "$work/缉古底稿"
        else shasum -a 256 -c "$work/缉古底稿"; fi
    )
    # 逐个核书序、行段和链接，题段截至卷末书名之前。待校不列入相合题数。
    awk -F'|' '
        NR==FNR {
            if (/^假令/) start[++n]=FNR
            if ($0=="緝古算經") stop=FNR
            next
        }
        /^\| [0-9]+ \|/ {
            k++
            endline=(k<n ? start[k+1] : stop)-1
            label=" [" start[k] "–" endline "](../文本底稿/緝古算經.md#L" start[k] ") "
            if ($2+0!=k || $3!=label) bad=1
        }
        END {if(bad || n!=20 || k!=n)exit 1}
    ' ../文本底稿/緝古算經.md ../验例/缉古问次.md || die '请核《緝古算經》二十问的次序和行段。'
    bash ../验例/对读.sh ../验例/仰观台术.tsv ../验例/龙尾堤术.tsv ../验例/方圆仓窖术.tsv
    # 入表号不等于书序。额外锁住已合六问，不能把同一条从题表、验卷和应答一并删去。
    awk -F '\t' '
        FNR>1 {if ($1!=sprintf("缉%02d",++n)) bad=1}
        END {if(bad || n!=6) exit 1}
    ' ../验例/仰观台术.tsv ../验例/龙尾堤术.tsv ../验例/方圆仓窖术.tsv || die '缉古相合六问的入表号有缺或错序。'
    for item in 仰观台术 龙尾堤术 方圆仓窖术; do
        check 验 "$item"
        check 自验 "$item"
    done
    check 验用 缉古待校
    [ "$failed" -eq 0 ] || exit 1
    printf '缉古二十问已定位。六问相合。以下为待校复算，另列。\n'
    sed '$d' "$work/实得"
    exit 0
fi
if [ "${1:-}" = --海岛 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --海岛。'
    bash ../验例/对读.sh --海岛
    : >"$work/九问"
    for item in 重差术 景差术 重矩术 清渊术 登望术; do
        printf '验  %s\n' "$item"
        check 验 "$item"
        [ "$failed" -eq 0 ] || exit 1
        sed '$d' "$work/实得" >>"$work/九问"
    done
    LC_ALL=C sort "$work/九问" >"$work/按问"
    awk '$1!=sprintf("岛%02d",NR){bad=1}END{if(bad||NR!=9)exit 1}' "$work/按问" ||
        die '五篇复算未按原书九问一一交卷。'
    cat "$work/按问"
    printf '海岛五篇，九问逐字相合。\n'
    exit 0
fi
if [ "${1:-}" = --登望 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --登望。'
    bash ../验例/对读.sh ../验例/登望术.tsv
    for item in 登望术 登望原草 登望留余 登望造景; do
        case "$item" in
            登望术)   dir=验;   printf '验  望津、临邑原序与先约\n' ;;
            登望原草) dir=验用; printf '验  照注换尺，末余二十寸俱退半之\n' ;;
            登望留余) dir=验用; printf '验  法与余高各留余，再只移北却一步\n' ;;
            登望造景) dir=验用; printf '验  先定两岸、邑长与广，再由两目取股\n' ;;
        esac
        check "$dir" "$item"
        [ "$failed" -eq 0 ] || exit 1
        if [ "$item" = 登望造景 ]; then
            printf '津数、津广有分、邑数、邑广有分  '
        fi
        sed '$d' "$work/实得"
    done
    printf '验  从上下两目复画两岸\n'
    if ! "$lu" 验用/登望视图.dao >"$work/登望.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/登望两岸.svg "$work/登望.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/登望两岸.svg "$work/登望.svg" >&2 || :
        exit 1
    fi
    printf '过  验用/登望视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --清渊 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --清渊。'
    bash ../验例/对读.sh ../验例/清渊术.tsv
    for item in 清渊术 清渊还望 清渊逐股 清渊反造 清渊造景; do
        case "$item" in
            清渊术)   dir=验;   printf '验  原术与先约、又术算草与同得正深\n' ;;
            清渊还望) dir=验用; printf '验  重矩分别求落差，再动四股各一寸\n' ;;
            清渊逐股) dir=验用; printf '验  四股各取一至十，交叉相乘核同值判法\n' ;;
            清渊反造) dir=验用; printf '验  从两差反造相合的下股，再移白石两股各一寸\n' ;;
            清渊造景) dir=验用; printf '验  先定水深与两处平距，投影得四股后反求\n' ;;
        esac
        check "$dir" "$item"
        [ "$failed" -eq 0 ] || exit 1
        case "$item" in
            清渊逐股)
                printf '同得正深的四股  水下、水上、石下、石上\n'
                head -n 4 "$work/实得"
                printf '总组数、望水下股较长、同得正深  '
                sed -n '5p' "$work/实得" ;;
            清渊反造)
                printf '按比例反造、同除三另造、移动后分歧  '
                head -n 1 "$work/实得" ;;
            清渊造景)
                printf '原术还原、深有分、又术也还原  '
                head -n 1 "$work/实得" ;;
            *) sed '$d' "$work/实得" ;;
        esac
    done
    printf '验  两式移股复图\n'
    if ! "$lu" 验用/清渊视图.dao >"$work/清渊.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/清渊同异.svg "$work/清渊.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/清渊同异.svg "$work/清渊.svg" >&2 || :
        exit 1
    fi
    printf '过  验用/清渊视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --重矩 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --重矩。'
    bash ../验例/对读.sh ../验例/重矩术.tsv
    for item in 重矩术 重矩还望 重矩留余 重矩造景; do
        case "$item" in
            重矩术)   dir=验;   printf '验  望深谷与登山望楼，原序与先约\n' ;;
            重矩还望) dir=验用; printf '验  两法还谷深，借去表核两落，再改上股一寸\n' ;;
            重矩留余) dir=验用; printf '验  初商不弃余，另验大数抵扣\n' ;;
            重矩造景) dir=验用; printf '验  先定谷深与楼高，再从两处引视线\n' ;;
        esac
        check "$dir" "$item"
        [ "$failed" -eq 0 ] || exit 1
        case "$item" in
            重矩造景)
                printf '谷、楼组数  '
                head -n 1 "$work/实得"
                printf '谷深为整、谷深有分  '
                sed -n '2p' "$work/实得" ;;
            *) sed '$d' "$work/实得" ;;
        esac
    done
    printf '验  逐组核对先扣再乘与直乘，两类止讯逐笔相核\n'
    rc=0
    "$lu" 验用/重矩逐扣.dao >"$work/出" 2>"$work/鸣" || rc=$?
    printf 'rc%s\n' "$rc" >>"$work/出"
    if [ "$rc" -ne 0 ] || ! diff -u 验用/重矩逐扣.应 "$work/出" || ! awk '
        NR%2==1 {mark=$0;next}
        mark=="直乘应报不足" && $0=="重矩术：所得不足所扣" {lack++;next}
        mark=="直乘应报扣尽" && $0=="重矩术：扣尽无余" {zero++;next}
        {if (!bad) print "止讯不合", NR, mark, $0;bad=1}
        END {if(bad||NR!=674||lack!=288||zero!=49)exit 1}' "$work/鸣"; then
        head -n 8 "$work/鸣" >&2
        exit 1
    fi
    printf '过  验用/重矩逐扣.dao  正、扣尽、不足  '
    head -n 1 "$work/出"
    if ! "$lu" 验用/重矩视图.dao >"$work/重矩.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/重矩视线.svg "$work/重矩.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/重矩视线.svg "$work/重矩.svg" >&2 || :
        exit 1
    fi
    printf '过  验用/重矩视图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --景差 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --景差。'
    bash ../验例/对读.sh ../验例/景差术.tsv
    for item in 景差术 景差原草 景差半寸 景差造景 景差拆法; do
        case "$item" in
            景差术)   dir=验;   printf '验  方邑与波口，原序与先约\n' ;;
            景差原草) dir=验用; printf '验  按注文换尺，再与通尺的答案相校\n' ;;
            景差半寸) dir=验用; printf '验  方邑只动半寸，波口只动一寸\n' ;;
            景差造景) dir=验用; printf '验  先定邑方、去远与口广，再从两处引视线\n' ;;
            景差拆法) dir=验用; printf '验  两段除法与直乘对读，另验上界三例\n' ;;
        esac
        check "$dir" "$item"
        [ "$failed" -eq 0 ] || exit 1
        case "$item" in
            景差造景)
                printf '造景组数  '
                head -n 1 "$work/实得"
                printf '去远为整、去远有分  '
                sed -n '2p' "$work/实得" ;;
            景差拆法)
                printf '拆法对读组数  '
                head -n 1 "$work/实得"
                printf '以有号上界为表间  大段商、小段商、余\n'
                sed -n '2,4p' "$work/实得" ;;
            *) sed '$d' "$work/实得" ;;
        esac
    done
    printf '验  道码按六个实算步数出图\n'
    if ! "$lu" 验用/景差尺图.dao >"$work/景差.svg" 2>"$work/图讯" ||
       [ -s "$work/图讯" ] || ! cmp -s ../验例/景差半寸.svg "$work/景差.svg"; then
        cat "$work/图讯" >&2
        diff -u ../验例/景差半寸.svg "$work/景差.svg" >&2 || :
        exit 1
    fi
    printf '过  验用/景差尺图.dao  复图逐字节相合\n'
    exit 0
fi
if [ "${1:-}" = --重差 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --重差。'
    bash ../验例/对读.sh ../验例/重差术.tsv
    check 验 重差术
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '验  从两处回望，再逐处改读校注\n'
    check 验用 重差还望
    [ "$failed" -eq 0 ] || exit 1
    sed '$d' "$work/实得"
    printf '验  先定高与远，再按视线寻目，反求原景\n'
    check 验用 重差造景
    [ "$failed" -eq 0 ] || exit 1
    printf '造景组数  '
    head -n 1 "$work/实得"
    printf '高远俱整、仅高有分、高远俱有分  '
    sed -n '2p' "$work/实得"
    exit 0
fi
if [ "${1:-}" = --推星 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --推星。'
    bash ../验例/对读.sh ../验例/缀术推星术.tsv
    bash ../验例/推星对读.sh
    check 验 缀术推星术
    [ "$failed" -eq 0 ] || exit 1
    head -n 1 "$work/实得"
    printf '验  两行原草、按语省法与不取整的平行率\n'
    check 验用 推星算草
    [ "$failed" -eq 0 ] || exit 1
    tail -n 13 "$work/实得" | head -n 12
    printf '验  自拟整日行程逐日累加，再从积度倒推\n'
    check 验用 推星整日
    [ "$failed" -eq 0 ] || exit 1
    printf '整日互核  %s 组\n' "$(head -n 1 "$work/实得")"
    printf '验  晨初先收会怎样改变晨末\n'
    check 验用 推星早收
    [ "$failed" -eq 0 ] || exit 1
    printf '晨日总数与末率有异的组数  '
    head -n 1 "$work/实得"
    printf '三日、三十日各列日数、两种末泛数及两种末定数  '
    sed -n '2p' "$work/实得"
    printf '有异的晨日  '
    sed -n '3p' "$work/实得"
    exit 0
fi
if [ "${1:-}" = --演纪 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --演纪。'
    bash ../验例/对读.sh ../验例/治历演纪术.tsv
    bash ../验例/演纪对读.sh
    check 验 治历演纪术
    [ "$failed" -eq 0 ] || exit 1
    head -n 1 "$work/实得"
    printf '验  原问二十三事\n'
    check 验用 演纪二十三事
    [ "$failed" -eq 0 ] || exit 1
    printf '答末与嘉泰复算各列一遍。再查三处积年，后两项是气骨、闰骨。\n'
    grep '^積年' "$work/实得"
    tail -n 4 "$work/实得" | head -n 3
    printf '验  又法和三法的长数\n'
    check 验用 演纪长数
    [ "$failed" -eq 0 ] || exit 1
    printf '前积、后积、合年、周期  '
    tail -n 2 "$work/实得" | head -n 1
    printf '验  逐年累加与两路合余\n'
    rc=0
    "$lu" 验用/演纪逐年.dao >"$work/出" 2>"$work/鸣" || rc=$?
    printf 'rc%s\n' "$rc" >>"$work/出"
    if [ "$rc" -ne 0 ] || ! diff -u 验用/演纪逐年.应 "$work/出" ||
       ! awk '$0=="治历演纪术：所求不尽等数" {a++;next}
              $0=="大衍总数术：余差不尽公等" {b++;next}
              {bad=1} END {if (bad || a!=167 || b!=29) exit 1}' "$work/鸣"; then
        tail -n 6 "$work/出" "$work/鸣" >&2
        die '逐年互核的答数、停数或鸣讯与预录不合。'
    fi
    printf '逐年 315 组，217 组首年与周期相合，98 组两路均停。原问末答仍待校。\n'
    exit 0
fi
if [ "${1:-}" = --行砖 ]; then
    [ "$#" -eq 1 ] || die '请单独运行 bash 道码/跑.sh --行砖。'
    check 验用 行砖互核
    [ "$failed" -eq 0 ] || exit 1
    printf '整里、分里各还原 12 组。借补 100 组，80 组总数有别，百组余数全合。\n'
    exit 0
fi
if [ "${1:-}" = --待校 ]; then
    [ "$#" -eq 1 ] || die '待校单独运行，不与术名合用。'
    bash ../验例/对读.sh
    # 先比完整输出，再摘报这四条的实算行。不可只检查某一行的字样。
    check 自验 衰分术
    [ "$failed" -eq 0 ] || exit 1
    grep '^北乡 ' "$work/实得"
    grep '^实得比底稿北乡 ' "$work/实得"
    check 自验 刍童术
    [ "$failed" -eq 0 ] || exit 1
    grep '^童01依术 ' "$work/实得"
    grep '^童01底稿 ' "$work/实得"
    grep '^童01所差 ' "$work/实得"
    check 验用 句股异数
    [ "$failed" -eq 0 ] || exit 1
    printf '以下各行依次为术数、底稿数、两者之差、代回的幂差。\n'
    grep '^方版 ' "$work/实得"
    grep '^系索 ' "$work/实得"
    printf '四条差异复现，仍列待校。\n'
    exit 0
fi
# 今术两名单篇。第二行给题意名和全名，文件名仍是现代对照名。
for name in "$@"; do
    case "$name" in ''|*/*|.|..) die '请给术名，例如 今有术。' ;; esac
    if [ ! -f "术/$name.dao" ]; then
        resolved=
        for path in 今术/*.dao; do
            file=${path##*/}
            file=${file%.dao}
            { IFS= read -r first && IFS= read -r header; } <"$path" || die "缺今术头注 $path"
            title=${header#\# 术：}
            purpose=${title%%（*}
            case "$purpose" in 古术|今术|*/*|*（*|*）*) die "今术题意名有误 $path" ;; esac
            [ "$header" = "# 术：${purpose}（${file}）" ] && [ "$purpose" != "$file" ] &&
                [ ! -e "术/$purpose.dao" ] || die "今术双名有误或重名 $path"
            case "$name" in
                "$purpose"|"$file"|"$title")
                    [ -z "$resolved" ] || die "今术重名 $name"
                    resolved=$file ;;
            esac
        done
        name=${resolved:-$name}
    fi
    if [ -f "今术/$name.dao" ]; then
        [ ! -e "术/$name.dao" ] || die "古今术重名 $name"
        group="今验/$name"
        # 防止少一份应答就少跑一卷。作图卷和辅助篇不计入正验。
        for src in "$group"/试算.dao "$group"/验*.dao; do
            [ -f "$src" ] && [ -f "${src%.dao}.应" ] || die "缺今术验卷或应答 $src"
        done
        for expected in "$group"/*.应; do
            [ -f "$expected" ] || die "缺今术应答 $group"
            leaf=${expected##*/}
            check "$group" "${leaf%.应}"
        done
        reasons="$group/反例/停因.tsv"
        [ -s "$reasons" ] || die "缺停因 $name"
        awk -F '\t' 'NF!=2 || !$1 || !$2 || seen[$1]++ || $1~/\// {exit 1}' "$reasons" ||
            die "停因表须逐卷登记且不重名 $name"
        for src in "$group"/反例/*.dao; do
            leaf=${src##*/}
            cut -f1 "$reasons" | grep -Fxq "${leaf%.dao}" || die "漏验反例 $src"
        done
        while IFS=$'\t' read -r fault condition || [ -n "$fault" ]; do
            src="$group/反例/$fault.dao"
            [ -f "$src" ] && [ -n "$condition" ] || die "反例缺卷或条件 $fault"
            rc=0
            "$lu" "$src" >"$work/出" 2>"$work/鸣" || rc=$?
            if [ "$rc" -ne 1 ] || [ -s "$work/出" ] || ! grep -Fq '断不立' "$work/鸣" ||
               ! grep -Fq "讼 $condition" "$work/鸣"; then
                cat "$work/出" "$work/鸣" >&2
                die "反例 $fault 未在指定条件停下"
            fi
            printf '过  %s  如期停算\n' "$src"
            passed=$((passed + 1))
        done <"$reasons"
        continue
    fi
    [ -f "术/$name.dao" ] || die "缺术篇 $name"
    check 验 "$name"
    # 同术异卷。卷二验入升，卷三依本量还制，卷五核两种土量。缺一卷也要报出。
    if [ "$name" = 今有术 ]; then
        check 验 今有术·卷三 "$name"
        check 验 今有术·卷五 "$name"
    fi
    if [ -e "自验/$name.dao" ] || [ -e "自验/$name.应" ]; then check 自验 "$name"; fi
done
printf '共 %s 卷，过 %s，异 %s\n' "$((passed + failed))" "$passed" "$failed"
[ "$failed" -eq 0 ]
