# encoding: utf-8
# 只从 --自检 进入。这里的预期字样不能进入页面、术单或调用卷。
module Suan
  # 只核引字与位置。古称、拟名是否合义，仍要读上下文。
  def self.check_names(items)
    root = File.expand_path('..', __dir__)
    books = {}
    names = []
    File.foreach(File.join(root,'古术','README.md'), encoding: 'UTF-8') do |line|
      next unless line.start_with?('| [') && line.include?('](../术/')
      row = line.match(%r{\A\| \[([^\]]+)\]\(\.\./术/\1\.md\) \| \[([^·]+) · ([^\]]+)\]\(\.\./文本底稿/([^/]+\.md)#L([1-9]\d*)\)})
      abort "古术目录缺篇名或原句链接。#{line[0,50]}" unless row
      file, label, quote, book, number = row.captures
      names << file
      abort "#{file} 通法标记和篇名不合。" unless (label == '通法') == file.end_with?('法')
      lines = books[book] ||= File.readlines(File.join(root,'文本底稿',book), encoding: 'UTF-8')
      abort "#{file} 引字不合 #{book} 第 #{number} 行。" unless lines[number.to_i-1].to_s.include?(quote)
    end
    files = items.select { |i| i[:category]=='古术' }.map { |i| i[:file] }.uniq
    abort '古术目录与试算篇目有重漏。' unless names.sort == files.sort
    puts "过  古术 #{names.size} 篇，篇名、引字与底稿行号相合"
  end

  # 真跑一卷无输出的道码。即使香炉正常退出，也不能把空当作答案。
  def self.check_empty(lu)
    r = run(lu,"震 卷首 展\n乾 \"空卷\" 1\n艮 卷终\n")
    abort "空卷停因有异。#{r[:output]}" unless !r[:ok] && r[:output] == '香炉没有返回实得。'
    puts '过  无输出时明报无实得'
  end

  def self.check(lu)
    check_empty(lu)
    items = catalog
    check_names(items)
    check_zhiduan_entries(items)
    %w[混积问元 混积立式 八角校积 斜较回题 斜较还田 方斜回题 方斜还面 弦和回题 弦和还边 梯田回题 梯田还阔 圭田回题 圭田还形 圭田换形 梭田回题 梭田还形 梭田同题 三斜回题 三斜还形 三斜同题 八角回题 八角还阔 八角辨率 八角探题 三广量田 三广回题 三广还形 三广寻差 三广定腰].each do |name|
      item = items.find { |i| i[:fn]==name }
      abort "#{name} 未登记在混积问元术" unless item && item[:file]=='混积问元术'
      code = script(item,item[:fields].map { |f| f[:sample] },item[:alt] ? 'both' : 'base')
      abort "#{name} 未直召对应分篇" unless code.include?("术/玉鉴/#{name}.dao")
    end
    by_name = items.map { |m| [m[:fn], m] }.to_h
    files = DIRS.values.flat_map { |folder| Dir.glob(File.join(ROOT,folder,'*.dao')) }.map { |f| File.basename(f,'.dao') }
    abort '术单有重名或缺篇。' unless items.size == by_name.size && items.map { |i| i[:file] }.uniq.sort == files.sort
    require_relative '公式'
    count = 0
    files.each do |file|
      Formula.read(file).each do |block|
        next unless block[:tex]
        Formula::MathML.new(block[:tex]).render
        count += 1
      end
    end
    puts "过  #{files.size} 篇术解，共 #{count} 条公式可排版"
    items.each do |i|
      code = script(i,i[:fields].map { |f| f[:sample] },i[:alt] ? 'both' : 'base')
      abort '卷首尾有误。' unless code.start_with?("震 卷首 展\n") && code.end_with?("艮 卷终\n")
    end
    puts "#{files.size} 篇，#{items.size} 个入口均可起卷。以下另换生数交香炉。"
    [
      ['自乘演段',['-7 2 3'],'both',"[9, -2, 4]\n[9, -2, 4]"],
      ['列乘段',['-2 3'],'base','[4, -6, -6, 9]'],
      ['五和',%w[5 12],'base','[17, 18, 25, 30, 20]'],
      ['五较',%w[5 12],'base','[7, 8, 1, 6, 4]'],
      ['一气混元',%w[240 25],'both',"[5, 12, 13, 4]\n[5, 12, 13, 4]"],
      ['两仪化元',%w[14 2],'base','[5, 12, 13, 4]'],
      ['三才运元',%w[2 2],'base','[5, 12, 13, 4]'],
      ['四象会元',%w[4 2],'base','[6, 8, 10, 4, 28]'],
      ['直段求源',%w[句 1069 95],'both',"[5, 12, 13, 4]\n[5, 12, 13, 4]"],
      ['直段求源',%w[股 782 960],'both',"[8, 15, 17, 6]\n[8, 15, 17, 6]"],
      ['直段求源',%w[弦 465 2],'both',"[8, 15, 17, 6]\n[8, 15, 17, 6]"],
      ['直段求源',%w[黄方 56 17],'both',"[5, 12, 13, 4]\n[5, 12, 13, 4]"],
      ['连枝同体',%w[-46004 1296 45],'both',"[62, 3]\n[62, 3]"],
      ['连枝通实',%w[-3419 578 -8],'base','[27352, -578, 1, 8]'],
      ['端匹立式',['7','162560 5 2','2'],'base','[-406400, 5, 1]'],
      ['端匹互隐',['1','3419 578 8'],'both',"[52, 1, 263, 4, 526, 1, 13, 2]\n[52, 1, 263, 4, 526, 1, 13, 2]"],
      ['端匹互隐',['9','10 25 10'],'both',"[5, 1, 5, 1, 5, 1, 5, 1]\n[5, 1, 5, 1, 5, 1, 5, 1]"],
      ['廪粟回求',['3','12 5 2 6'],'both',"[0]\n[0]"],
      ['廪粟回求',['6','727 90 2 3 1 8'],'both',"[4, 2, 2, 7, 1, 2, 1]\n[4, 2, 2, 7, 1, 2, 1]"],
      ['廪粟回求',['6','53208 90 1 40 1 53'],'alt','[4, 2, 3, 44, 9, 6, 2, 8, 4, 7, 48, 5, 42, 6]'],
      ['廪粟回求',['6','2813076 90 2 120 1 185'],'both',"[6, 3, 4, 126, 59, 12, 3, 8, 4, 6, 128, 57, 30, 5]\n[6, 3, 4, 126, 59, 12, 3, 8, 4, 6, 128, 57, 30, 5]"],
      ['廪粟立式',['6','5484 5 7 20 3 48','3'],'base','[-18264, 11115, -4496, 936, -96, 4]'],
      ['商功回求',['4','2 96 46 1160'],'both',"[10, 18, 12, 580]\n[10, 18, 12, 580]"],
      ['商功回求',['6','38 6 32'],'both',"[48, 72, 24]\n[48, 72, 24]"],
      ['商功立式',['7','1803360 7 10 38 28 3 17340 7 4','2'],'base','[-1638, 1805, -741, 156, -16]'],
      ['补圆较积',['18528 13 6 27'],'both',"[35, 45, 28950, 1, 28950, 1, 0, 1]\n[35, 45, 28950, 1, 28950, 1, 0, 1]"],
      ['补圆较积',['1600 4 16 27'],'both',"[10, 26, 3108, 1, 3100, 1, 8, 1]\n[10, 26, 3108, 1, 3100, 1, 8, 1]"],
      ['和分索隐',['8','6 1 4 5 1 5 11 5'],'both',"[3, 4, 8, 1, 2, 1, 3, 1]\n[3, 4, 8, 1, 2, 1, 3, 1]"],
      ['和分设问',%w[8 26 3 51 4],'both',"[221, 2, 3, 8, 4, 9, 107, 12]\n[221, 2, 3, 8, 4, 9, 107, 12]"],
      ['和分设问',%w[13 4 1 5 1],'both',"[319, 1, 3, 1]\n[319, 1, 3, 1]"],
      ['和分索隐',['12','280 9 2 1 3 5 4 3'],'both',"[7, 3, 4, 1]\n[7, 3, 4, 1]"],
      ['和分立式',['13','1692227 144 55 12','3'],'base','[-104208452812800, 233700360192, 91902528, 15792, 1]'],
      ['堆积还源',['2','18'],'both',"[37, 1]\n[37, 1]"],
      ['堆积还源',['5','7'],'both',"[140, 1]\n[140, 1]"],
      ['如意混和',['1','1779479 55264 136543323 13816 1 1 7 9 168 168'],'both',"[9, 8, 7, 243, 16, 1600, 157, 2401, 352, 45927, 8, 470400, 157, 50421, 44]\n[9, 8, 7, 243, 16, 1600, 157, 2401, 352, 45927, 8, 470400, 157, 50421, 44]"],
      ['如意混和',['2','14399 4 20 1 1'],'both',"[11, 1, 9, 1, 12, 1, 6, 1, 21, 1, 12, 1, 25, 1, 10, 1, 12, 1, 286, 1, 285, 1, 16, 1, 7, 1, 1323, 4, 972, 1, 625, 1, 1000, 1, 78, 1]\n[11, 1, 9, 1, 12, 1, 6, 1, 21, 1, 12, 1, 25, 1, 10, 1, 12, 1, 286, 1, 285, 1, 16, 1, 7, 1, 1323, 4, 972, 1, 625, 1, 1000, 1, 78, 1]"],
      ['堆积实法',['2','54'],'base','[3240, 12, 1]'],
      ['混和立式',['2','10589 1 33 1 1','3'],'base','[177652224, -13902144, 314248, -1809]'],
      ['交错设问',['8','12 36'],'both',"[1698, 157, 4]\n[1698, 157, 4]"],
      ['交错设问',['9','42 141 2'],'both',"[120414, 1, 47, 2]\n[120414, 1, 47, 2]"],
      ['方圆交错',['1','30720000 1 3'],'both',"[80, 240]\n[80, 240]"],
      ['方圆交错',['7','13607 4 2'],'both',"[20, 33]\n[20, 33]"],
      ['方圆交错',['9','2592 1 18 3'],'both',"[12, 36]\n[12, 36]"],
      ['交错立式',['5','922752 157 3','1'],'alt','[-20736, 0, 0, 0, 1]'],
      ['三率究圆',%w[4 504 11],'both',"[84, 11, 0, 1]\n[84, 11, 0, 1]"],
      ['三率究圆',%w[11 265 1],'both',"[179, 11, 24, 121]\n[179, 11, 24, 121]"],
      ['三率究圆',%w[14 9 2],'both',"[189, 2, 27, 8]\n[189, 2, 27, 8]"],
      ['究圆立式',%w[14 58 7],'base','[196882, -343, 0]'],
      ['明积演段',%w[6 420 49],'both',"[-11, 19]\n[-11, 19]"],
      ['明积还边',%w[1 420 49],'both',"[12, 35, 37, 20, 21, 29]\n[12, 35, 37, 20, 21, 29]"],
      ['明积立式',%w[18 120 50 2],'base','[1840, -80, 0]'],
      ['明积设问',%w[17 8 15],'both',"[120, 288]\n[120, 288]"],
      ['明积同黄',%w[6],'base','[7, 24, 25, 8, 15, 17, 9, 12, 15]'],
      ['明积十给',%w[120 6],'both',"[42, 60, 54, 63, 18, 90, 288, 50, 800, 4896]\n[42, 60, 54, 63, 18, 90, 288, 50, 800, 4896]"],
      ['明积演段',%w[20 10800000000000000 378000000000000000],'alt','[150000000]'],
      ['句股测望',['1','33 112 195'],'both',"[132, 1, 112, 1, 168, 1, 88, 1]\n[132, 1, 112, 1, 168, 1, 88, 1]"],
      ['测望同路',%w[8 15 9 12],'both',"[168, 660, 1105]\n[168, 660, 1105]"],
      ['测望同路',%w[33 56 3 4],'both',"[33, 112, 195]\n[33, 112, 195]"],
      ['测望立式',['1','240 180 600','2'],'base','[1866240000, 20736000, -270000, 360, 1]'],
      ['测望校读',['5','150 40 56 80 30 50'],'base','[108, 5, 47, 5, 31, 1]'],
      ['测望校读',['7','40 160 60 56'],'base','[220, 1, 440, 1, 0, 1]'],
      ['测望景差',['432 100 148 648'],'both',"[15, 1, 1, 5, 2500, 1, 18426, 5]\n[15, 1, 1, 5, 2500, 1, 18426, 5]"],
      ['矩远',%w[40 160 60 56],'both',"[3360, 1]\n[3360, 1]"],
      ['测望同门',['300 500 480 360 288 240'],'both',"[24, 1, 1, 1, 10, 1]\n[24, 1, 1, 1, 10, 1]"],
      ['测望补股',%w[4 2 3 0],'both',"[12, 7]\n[12, 7]"],
      ['测望双门',%w[420 49],'both',"[100, 700, 40, 12, 15, 8, 100, 700, 24, 10, 15, 8]\n[100, 700, 40, 12, 15, 8, 100, 700, 24, 10, 15, 8]"],
      ['或问歌彖',['12','3 13'],'both',"[16, 1, 30, 1, 34, 1]\n[16, 1, 30, 1, 34, 1]"],
      ['歌彖立式',['1','14 3 1','3'],'base','[2745, -198, 1]'],
      ['蒲葭相接',%w[17 9 1],'both',"[45, 8, 53, 8, 117, 8, 27, 2, 7, 2]\n[45, 8, 53, 8, 117, 8, 27, 2, 7, 2]"],
      ['酒果齐整',['2 1 4 3 2 9'],'both',"[2, 3, 6, 3, 4, 9, 2]\n[2, 3, 6, 3, 4, 9, 2]"],
      ['游春逐店',['1 3 7 9'],'both',"[43, 16, 35, 8, 23, 4, 9, 2, 0, 1]\n[43, 16, 35, 8, 23, 4, 9, 2, 0, 1]"],
      ['折西',%w[20 20 30],'both',"[20, 1, 0]\n[20, 1, 0]"],
      ['斜田各解',%w[11712 1 167 65],'both',"[2, 183, 64, 192, 61]\n[2, 183, 64, 192, 61]"],
      ['斜田各解',%w[48 2 5 5],'both',"[1, 8, 6]\n[1, 8, 6]"],
      ['斜田各解',%w[241 6 4 15],'both',"[0]\n[0]"],
      ['茭草截层',['5','2 4'],'both',"118\n118"],
      ['茭草截层',['6','2 4 6 3 2'],'both',"67\n67"],
      ['茭草截层',['7','2 4 6 3 2'],'both',"77\n77"],
      ['茭草截层',['1','999999999 1000000001'],'both',"1500000001500000001\n1500000001500000001"],
      ['金砖校读',['64 1 110 15 18 17 15 6 7 2'],'base','[689472, 378, 1824, 1100, 1202704, 1096, 1488]'],
      ['银盘命分',['30'],'both',"[4, 44, 1, 69, 44, 69, -1100, 4761]\n[4, 44, 1, 69, 44, 69, -1100, 4761]"],
      ['八角校积',['12'],'base','[3456, 5, 17136, 25, 144, 25]'],
      ['混积问元',['14','300 4'],'both',"[8, 12, 28]\n[8, 12, 28]"],
      ['混积问元',['1','268 40'],'both',"[26]\n[26]"],
      ['混积问元',['17','1371 1'],'both',"[6, 30]\n[6, 30]"],
      ['混积立式',['12','132 40'],'base','[12816, 4072, -231, 3]'],
      ['长平求源',['8','11655 66 4'],'both',"[9, 12, 9]\n[9, 12, 9]"],
      ['长平求源',['17','912'],'both',"[1, 6, 1]\n[1, 6, 1]"],
      ['长平立式',['12','279630'],'base','[-503334, -9, -12, -3, 5]'],
      ['直段立式',%w[黄方 10 7],'base','[-200, 100, 2, -1]'],
      ['天元验式',['-2','4 0 -1'],'base','0'],
      ['方仓圆窖',%w[203 625 2 3 1 2 3],'both',"[5, 7, 7, 4]\n[5, 7, 7, 4]"],
      ['仓窖还元',%w[5 7 7 4],'both',"[7, 100, 77, 1250]\n[7, 100, 77, 1250]"],
      ['方圆窖',%w[5145 1 1 1 140 70],'both',"[70, 280, 210]\n[70, 280, 210]"],
      ['方圆窖还元',%w[70 280 210],'both',"[14406, 5, 11319, 5]\n[14406, 5, 11319, 5]"],
      ['龙尾堤',['3 13','3','8','3','1','2'],'both',"[20, 40, 10, 30, 10, 15, 25, 20, 15, 40]\n[20, 40, 10, 30, 10, 15, 25, 20, 15, 40]"],
      ['仰观台',%w[2 6 12 2 6 4 2 4],'base','[6, 2, 8, 4, 8]'],
      ['羡道',%w[1 5 108 6 2 6],'base','[18, 10, 4, 12]'],
      ['分台',%w[3 6 8 8 2 30],'base','[1, 1, 9, 2, 8, 1]'],
      ['分道',%w[4 4 4 3 6],'base','[2, 2, 3, 2, 3, 2, 4, 1]'],
      ['从开立方',%w[2 3 5 95],'base','[2, 57]'],
      ['移囷',['3','0 0 -2 0 0 0 1; 0 0 0 0 0 2 1'],'base','[8, 1, 15, 1, 0, 1, 0, 1, 0, 1, 0, 1]'],
      ['棋账',['3','-1 0 0 1 0 0 1; 0 -1 0 0 1 0 1'],'base','[336, 504, 176, 456, 176, 456, 914, 512, 1024]'],
      ['落囷',['0','0','0','0 0 -2 0 0 0 1; 0 0 0 0 0 2 1'],'base','[1, 1]'],
      ['移盖积方',['0 0 0 4 0 0 1; 0 0 0 -4 3 0 1'],'base','[16, 81]'],
      ['并囷',['3','9','0 -5; 4 3; -7 0'],'base','[486, 432, 1, 132, 1]'],
      ['截囷',['3','9','0','1 0; 4 3; 0 1'],'base','[108, 1, 33, 1]'],
      ['分囷',['3','9','1','3','1 0; 4 3; 0 1'],'base','[112, 1, 308, 9]'],
      ['合盖积方',['1','3','1 0; 1 1'],'base','[512, 9]'],
      ['挂谷',%w[转针 7 113],'base','[178, 5696, 11, 178]'],
      ['挂谷',%w[陈针 2 14],'base','[70, 0, 1, 7]'],
      ['寻针',%w[5 -12 5 5],'base','[4, 24, 24, 160, 5]'],
      ['守维',%w[9],'base','[1, 2112, 90, 5]'],
      ['叠积',%w[3],'base','[8, 21, 14167, 15120, 14167, 30240]'],
      ['约分',%w[1800 3],'both',"[600, 1]\n[600, 1]"],
      ['约分',%w[3 -1800],'alt','[-1, 600]'],
      ['约分',%w[18 27],'base','[2, 3]'],
      ['约分',%w[18 28],'base','[9, 14]'],
      ['约分',%w[300000000000000003 600000000000000006],'base','[1, 2]'],
      ['合分',['1 2，1 7'],'both',"[9, 14]\n[9, 14]"],
      ['方程新',["1 1 11\n2 1 18"],'alt','[7, 1, 4, 1]'],
      ['正负',%w[13 -8 相减],'base','21']
    ].each do |fn, values, mode, expected|
      result = run(lu,script(by_name.fetch(fn),values,mode))
      abort "#{fn} 实得有异 #{result[:output]}" unless result[:ok] && result[:output] == expected
      puts "过  #{fn}  #{values.join(' | ').tr("\n",'；')}  →  #{result[:output].gsub("\n",'、')}"
    end
    %w[base alt].each do |mode|
      stop = run(lu,script(by_name.fetch('约分'),%w[17 0],mode))
      abort "约分 #{mode} 未拒绝零母。" if stop[:ok] || !stop[:output].include?('约分术：母为零')
    end
    puts '过  原术与先约均拒绝零母'
    [
      ['约分',["2\n兑 0",'7']], ['约分',%w[1.5 3]], ['约分',[1,'3']],
      ['约分',%w[9223372036854775808 1]], ['约分',['','2']], ['合分',['1,,2']],
      ['正负',['1','2','另选']], ['方程新',["1 1 11\n\n2 1 18"]]
    ].each do |fn, values|
      begin
        script(by_name.fetch(fn),values,'base')
        abort "#{fn} 错收输入。"
      rescue InputError
        next
      end
    end
    puts '过  8 组不合输入，均未起卷'
    check_qimeng(lu)
    check_liutou(lu)
    check_jiugui(lu)
    check_yicheng(lu)
    check_kuwu(lu)
    check_zhe(lu)
    check_huan(lu)
    check_cang(lu)
    check_shuang(lu)
    check_qiucha(lu)
    check_junpei(lu)
    check_xiuzhu(lu)
    check_fanlv(lu)
    check_qitong(lu)
    check_duiji(lu)
    check_congfang(lu)
    check_dinghe(lu)
    check_quxiao(lu)
    check_jucha(lu)
    check_guibian(lu)
    check_zaikai(lu)
    check_xiaoping(lu)
    check_xianjiao(lu)
    check_xianfen(lu)
    check_lianhuan(lu)
    check_jiuyu(lu)
    check_liuwen(lu)
    check_zexing(lu)
    check_huangfen(lu)
    check_pingchang(lu)
    check_lianglv(lu)
    check_sanshi(lu)
    check_wushi(lu)
    check_shisanshi(lu)
    check_huiyuan(lu)
    check_zhiduan_fenbu(lu)
    check_changping_yun(lu)
    check_changping_sanli(lu)
    check_hejixian(lu)
    check_pingmi(lu)
    check_sanwu(lu)
    check_kaiyuan(lu)
    check_xiejiao(lu)
    check_fangxie(lu)
    check_xianhe(lu)
    check_titian(lu)
    check_guitian(lu)
    check_suotian(lu)
    check_sanxie(lu)
    check_bajiaotian(lu)
    check_sanguang(lu)
    check_sanguang_yao(lu)
    check_wujiao(lu)
    check_yingbu(lu)
    check_fangfu(lu)
    check_shisuo(lu)
    check_fangchi(lu)
    check_shuangshang(lu)
    check_zhoutai(lu)
    check_sanshi_qichang(lu)
    check_sixing(lu)
    check_piles(lu)
    check_rows(lu)
    check_machine(lu)
    check_rods(lu)
    check_four(lu)
    check_mixed(lu)
    check_mixed_lengths(lu)
    check_mixed_arcs(lu)
    check_silks(lu)
    check_fields(lu)
    check_days(lu)
    check_fruit(lu)
    check_lock(lu)
    check_system(lu)
    check_varied(lu)
    check_paired(lu)
    check_sides(lu)
    check_triple(lu)
    check_meeting(lu)
  end

  def self.check_qitong(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    full, short, split, merge, share = %w[齐同 小母齐同 平分 通分内子 重分人得]
    [full,short,split,merge,share].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 先约有异" unless item && !!item[:alt]==[split,share].include?(name)
      abort "#{name} 出处有异" unless name==split || item[:book].include?('算学启蒙')
    end
    rice = [[5,6,4,5,3,4]]
    big = [[1,4000000000000000000,1,2000000000000000000]]
    large = [[6000000000000000001,1,6000000000000000003,1]]
    [
      [full,rice,'base',[%w[100 96 90],'120']],
      [short,rice,'base',[%w[50 48 45],'60']],
      [short,[[-2,-4,0,7,1,-2]],'base',[%w[1 0 -1],'2']],
      [split,rice,'both',['143','180','180',%w[-7 -1 8]]],
      [split,[[1,3,2,3]],'both',['1','2','6',%w[1 -1]]],
      [split,big,'alt',['3','8000000000000000000','8000000000000000000',%w[1 -1]]],
      [split,large,'alt',['6000000000000000002','1','1',%w[1 -1]]],
      [merge,[8,[3,7,5,6]],'base',%w[389 42 53 336]],
      [merge,[1163,[113,149]],'base',%w[173400 149 113 173287]],
      [share,[8,[3,7,5,6],6,4,5],'both',%w[1945 1428]],
      [share,[4,[1,2,1,3,1,6],2,1,2],'both',%w[2 1]],
      [share,[256,[8,9],12,0,1],'both',%w[578 27]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [full,[[1,3,2]],'base','子母不成对'],
      [short,[[1,0,2,3]],'base','母为零'],
      [split,[[1,2]],'alt','不足两分'],
      [split,big,'base','整数乘溢出'],
      [split,large,'base','整数加溢出'],
      [split,[[1,4000000000000000000,1,3999999999999999999]],'alt','正负术：相乘越界'],
      [merge,[8,[1,0]],'base','通全之母为零'],
      [share,[8,[1,3],1,-1,1],'base','人份为零'],
      [share,[8,[1,3],1,-1,1],'alt','人份为零'],
      [share,[8,[1,3,1,0],1,0,1],'alt','母为零']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  齐同与小母、平分两路、通分内子、重分人得，十二笔十停'
  end

  def self.check_fanlv(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    price, count = %w[其率分账 反率分账]
    [price,count].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && item[:alt]
    end
    big = [6*10**18+1,4,6]
    [
      [price,[345,140,1],'both',%w[75 2 150 0 65 3 195 0 1]],
      [count,[840,7290],'both',%w[2160 8 270 5130 9 570]],
      [price,[25300,122216,11520],'both',%w[29160 2384 6034 5760 93056 2385 19265 5760 11520]],
      [count,[28680,133784],'both',%w[38464 4 9616 95320 5 19064]],
      [price,[37,37,1],'both',%w[37 1 37 0 0 1 0 0 1]],
      [count,[37,37],'both',%w[37 1 37 0 1 0]],
      [price,big,'alt',%w[2 9000000000000000001 3000000000000000000 2 2 9000000000000000002 3000000000000000000 4 6]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} 交答有异 #{r[:output]}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [price,[0,2,1],'base','出钱须正'],
      [price,[1,0,1],'alt','所买须正'],
      [price,[1,2,0],'base','计价物量须正'],
      [price,[840,7290,1],'alt','每份不足一钱'],
      [count,[345,140],'base','每钱不足一物'],
      [count,[0,4],'alt','出钱须正'],
      [price,big,'base','逐因相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  其率分账、反率分账、两尾合文，七笔七停'
  end

  def self.check_xiuzhu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    earth, height, work, counts, detail = %w[穿地互求 城垣求高 除功用徒 圆城列枚 圆城列枚草]
    [earth,height,work,counts,detail].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && !!item[:alt]==(name!=detail)
    end
    gates = [48114,21,[24,16],[4,4],14,3]
    huge = [6*10**18,1,10,10,10]
    [
      [earth,[360,1,'穿','壤'],'both',%w[450 1]],
      [earth,[7,11,'坚','墟'],'both',%w[28 33]],
      [height,[68886,1,22,38,26700],'both',%w[43 5]],
      [height,huge,'alt',%w[6000000000000000000 1]],
      [work,[22447125,1,598,1,2,7],'both',%w[31425975 598]],
      [counts,gates,'both',%w[72120 7]],
      [detail,gates,'base',%w[48240 160 48080 144240 14 10302 12]],
      [detail,[48114,21,[24,16],[4,6],14,3],'base',%w[48240 192 48048 144144 14 10296 0]],
      [counts,[48114,21,[24,16],[4,6],14,3],'both',%w[10296 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} 交答有异 #{r[:output]}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [earth,[1,0,'壤','穿'],'alt','积母须正'],
      [height,[1,1,0,0,10],'base','两广不能皆零'],
      [height,[1,1,10,10,0],'alt','袤须正'],
      [height,huge,'base','乘积越界'],
      [work,[1,1,2,1,3,3],'alt','去功须留余'],
      [counts,[10,1,[3,2],[4],5,1],'base','门阔与门数须一一相对'],
      [detail,[10,1,[3,2],[4,3],5,1],'base','门阔之和多于外周'],
      [counts,[10,1,[3],[1],0,1],'alt','每长须正']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  穿地互求、城垣求高、除功用徒、圆城列枚与草，九笔八停'
  end

  def self.check_junpei(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fold, diff, rate = %w[递折列衰 按户配差 按户配率]
    [fold,diff,rate].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && !!item[:alt]==(name!=fold)
    end
    big = [6,[2,3],[6*10**18,4*10**18]]
    [
      [fold,[1000,6,10,4],'base',%w[1000 600 360 216]],
      [fold,[8*10**18,6,10,2],'base',%w[8000000000000000000 4800000000000000000]],
      [diff,[26,[2,3],4],'both',%w[38 5 76 5 18 5 54 5]],
      [rate,[26,[2,3],[5,1]],'both',%w[10 1 20 1 2 1 6 1]],
      [rate,big,'alt',%w[3 2 3 1 1 1 3 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} 交答有异 #{r[:output]}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [fold,[100,6,10,4],'base','首率不足以列整衰'],
      [fold,[12,1,1,2],'base','续子须小于续母'],
      [fold,[12,1,2,0],'base','须正'],
      [diff,[7,[2,3],4],'alt','抛差多于总量'],
      [rate,[26,[2,3],[5]],'base','户与率须一一相对'],
      [rate,[26,[2,3],[5,0]],'alt','取衰之量须正'],
      [rate,big,'base','逐因相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  递折列衰、按户配差、按户配率、避大积及七停'
  end

  def self.check_liangbi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    name='两物求比'
    wide=[4000000002,4000000001,4000000002,4000000003,1,1]
    [
      [[4,1,2,1,272,100],'both',%w[9 16]],
      [[50,10,10,10,30,20],'both',%w[1 7]],
      [[3,4,1,3,568,994],'both',%w[4 3]],
      [[3,4,1,3,13,24],'both',%w[1 1]],
      [[3,4,1,3,1,2],'both',%w[2 3]],
      [[2097151,1,0,1,1,1],'both',%w[1 2097150]],
      [[2097152,1,0,1,1,1],'both',%w[1 2097151]],
      [wide,'alt',%w[4000000001 4000000003]]
    ].each do |values,mode,expected|
      r=machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key=mode=='both' ? 'base' : 'alt'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort "#{name} 未直召分篇" unless r[:code].include?("术/启蒙/两物求比.dao")
    end
    [
      [wide,'base','相乘越界'],
      [[4,1,2,1,2,1],'base','合率须大于少率'],
      [[4,1,2,1,4,1],'alt','合率须小于多率'],
      [[2,1,4,1,3,1],'alt','合率须大于少率'],
      [[3,4,1,3,4,0],'base','率母须正'],
      [[3,4,-1,3,4,7],'alt','率子不得为负']
    ].each do |values,mode,why|
      r=machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  两物求比，八笔两端差实与六笔停因'
  end

  def self.check_qiucha(lu)
    check_liangbi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fn = '求差分和'
    grass = fn+'草'
    cost = '同值差价'
    [fn,grass,cost].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && !!item[:alt]==(name!=grass)
    end
    big = [10**10,9*10**18,1200000000,600000000,'多']
    [
      [fn,[100,272,4,2,'少'],'both',%w[36 1 64 1]],
      [fn,[100,273,4,2,'多'],'both',%w[73 2 127 2]],
      [grass,[100,273,4,2,'多'],'base',%w[400 127 2 63 1]],
      [cost,[12,15,23,4],'both',%w[115 4 23 1]],
      [fn,big,'alt',%w[5000000000 1 5000000000 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} 交答有异 #{r[:output]}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [fn,[10,20,2,2,'多'],'base','多率须大于少率'],
      [fn,[10,19,4,2,'多'],'alt','低于全少'],
      [fn,[10,41,4,2,'少'],'base','高于全多'],
      [fn,big,'base','逐因相乘越界'],
      [cost,[7,9,36,0],'alt','差母须正'],
      [cost,[7,7,36,1],'base','多量须大于少量']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  求差分和、商余、同值差价、避大积及六停'
  end

  def self.check_shuang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fn = '双据互换'
    [fn,fn+'草','重今有草'].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && !!item[:alt]==(name==fn)
    end
    orig = [[12,1],[96,1],[576,1]]
    [
      [orig+['甲',[180,1],[2790,1]],%w[31 1],%w[3214080 103680 31 0]],
      [orig+['乙',[31,1],[2790,1]],%w[180 1],%w[3214080 17856 180 0]],
      [orig+['成',[31,1],[180,1]],%w[2790 1],%w[3214080 1152 2790 0]],
      [[[3,2],[5,4],[2,3],'成',[7,3],[9,2]],%w[56 15],%w[1008 270 3 198]]
    ].each do |values,expected,raw|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "双据两路有异 #{values} #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
      r = machine.answer('fn'=>fn+'草','values'=>values,'mode'=>'base')
      abort "双据原列有异 #{values} #{r[:output]}" unless r[:ok] && r[:result]['base']==raw
    end
    r = machine.answer('fn'=>'重今有草','values'=>[19292,75,[78,10,45,10,84,10,15,1]],'mode'=>'base')
    abort "黍酒原列有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==%w[1302210000 4914000 265 0]
    big = [10**10,1]
    large = [big,big,[2,1],'成',big,big]
    [
      ['base',[[0,1],[2,1],[1,1],'乙',[1,1],[1,1]],'原三量须正'],
      ['alt',orig+['甲',[0,1],[3,1]],'所有率须正'],
      ['base',orig+['成',[1],[3,1]],'每量须有子母两项'],
      ['alt',orig+['成',[1,1],[3,0]],'母须正'],
      ['base',large,'逐因相乘越界']
    ].each do |mode,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "双据停因有异 #{values} #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    r = machine.answer('fn'=>fn,'values'=>large,'mode'=>'alt')
    abort "双据先约有异 #{r[:output]}" unless r[:ok] && r[:result]['alt']==%w[2 1]
    puts '过  双据四笔互核、四草、黍酒原列、五停及先约避大积'
  end

  def self.check_cang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fn = '圆囷依法'
    item = catalog.find { |i| i[:fn]==fn }
    abort '圆囷依法出处或先约有异' unless item && item[:book].include?('算学启蒙') && item[:alt]
    [
      ['量斛',[261725,1,2500,1],%w[10469 100]],
      ['归积',[10469,100,2500,1],%w[261725 1]],
      [fn,[10469,100,87,10,2500,1],%w[19 1 0]],
      [fn,[2000,1,40,3,1620,1],%w[54 1 0]],
      [fn,[1,1,1,1,2500,1],%w[5 1 5]],
      [fn,[1,1,1,1,1620,1],%w[22 5 2]],
      [fn,[1,1,1,1,2500,3],%w[3 1 1]],
      [fn,[0,1,1,1,2500,1],%w[0 1 0]]
    ].each do |name,values,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'both')
      abort "#{name} 原巧有异 #{values} #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    large = [10**16,1,10**16,1,2500,1]
    [
      ['base',[1,1,0,1,2500,1],'囷高须正'],
      ['alt',[1,1,1,1,0,1],'斛法须正'],
      ['alt',[1,1,1,1,2500,0],'尺度母须正'],
      ['base',[-1,1,1,1,2500,1],'尺度为负'],
      ['base',large,'逐因相乘越界']
    ].each do |mode,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "圆囷依法停因有异 #{values} #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    r = machine.answer('fn'=>fn,'values'=>large,'mode'=>'alt')
    abort "圆囷依法先约有异 #{r[:output]}" unless r[:ok] && r[:result]['alt']==%w[5 1 5]
    puts '过  斛积往返、圆囷依法六笔原巧、五笔停因、一笔大数先约'
  end

  def self.check_huan(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fn = '整环依率'
    grass = '整环依率草'
    [fn,grass].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && !!item[:alt]==(name==fn)
    end
    [
      [[54,144,157,50], %w[2250 157 222750 157], %w[2250 157 222750 157 1418 124]],
      [[54,144,22,7], %w[315 22 2835 2], %w[315 22 31185 22 1417 11]],
      [[54,144,44,14], %w[315 22 2835 2], %w[630 44 62370 44 1417 22]],
      [[2,5,3,1], %w[1 2 7 4], %w[3 6 21 12 1 9]],
      [[8,8,3,1], %w[0 1 0 1], %w[0 3 0 3 0 0]]
    ].each do |values,expected,raw|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "整环依率两路有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
      r = machine.answer('fn'=>grass,'values'=>values,'mode'=>'base')
      abort "整环原余有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==raw
    end
    large = [0,8000000000,4,1]
    [
      ['base',[6,4,3,1],'中周不可大于外周'],
      ['alt',[-1,5,3,1],'尺度为负'],
      ['base',[1,2,0,1],'周率须正'],
      ['alt',[1,2,3,0],'径率须正'],
      ['base',[3,9223372036854775806,3,1],'奇和越界'],
      ['base',[1,9223372036854775806,3,1],'逐因相乘越界'],
      ['base',large,'逐因相乘越界']
    ].each do |mode,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "整环停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    r = machine.answer('fn'=>fn,'values'=>large,'mode'=>'alt')
    abort "整环先约大积有异 #{r[:output]}" unless r[:ok] && r[:result]['alt']==%w[1000000000 1 4000000000000000000 1]
    puts '过  整环五笔原巧互核、五草原余、七笔停因、一笔先约避大积'
  end

  def self.check_zhe(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fn = '折变互差'
    item = catalog.find { |i| i[:fn]==fn }
    abort '折变互差出处或先约有异' unless item && item[:book].include?('算学启蒙') && item[:alt]
    [
      [[5700,1,[1,2],[3,4],[500,300]],%w[18 1 36 1]],
      [[404314,3,[1,2,3],[6,7,9],[53,54,55]],%w[3164 1 6328 1 9492 1]],
      [[1,1,[2,4],[6,9],[4,3]],%w[3 4 3 2]],
      [[0,7,[1,1],[2,4],[6,9]],%w[0 1 0 1]]
    ].each do |values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "折变互差两路有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    large = [12,1,[1,2],[4000000000,4000000000],[4000000000,4000000000]]
    [
      ['base',[1,0,[1],[1],[1]],'尺度母须正'],
      ['alt',[-1,1,[1],[1],[1]],'尺度为负'],
      ['base',[1,1,[1],[1,2],[1]],'停、每两列异长'],
      ['alt',[1,1,[1],[1],[1,2]],'停、给两列异长'],
      ['base',[1,1,[0],[1],[1]],'取衰之量须正'],
      ['alt',[1,1,[1],[0],[1]],'取衰之量须正'],
      ['base',[1,1,[1],[1],[0]],'取衰之量须正'],
      ['alt',[1,1,[1,1],[1,1],[6000000000000000000,6000000000000000000]],'相并越界'],
      ['base',large,'逐因相乘越界']
    ].each do |mode,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "折变互差停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    r = machine.answer('fn'=>fn,'values'=>large,'mode'=>'alt')
    abort "折变互差大数先约有异 #{r[:output]}" unless r[:ok] && r[:result]['alt']==%w[4 1 8 1]
    puts '过  折变互差四笔同答、九笔停因、一笔大数先约'
  end

  def self.check_kuwu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['贴钱求价',[3760,300,40,3,10350,150],%w[86250 1]],
      ['贴钱求价',[11,5,5,2,7,1],%w[35 3]],
      ['递损还本',[3000,1,[30,1,50,3],'末余'],%w[4500000 1363]],
      ['递损还本',[5616,1,[10,1,30,1],'合取'],%w[43200 1]]
    ].each do |fn,values,expected|
      item = catalog.find { |i| i[:fn]==fn }
      abort "#{fn} 出处或先约有异" unless item && item[:book].include?('算学启蒙') && item[:alt]
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 两路有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    [
      ['贴钱求价','base',[11,4,5,2,7,1],'实取须多于应取'],
      ['贴钱求价','alt',[10,2,5,1,7,1],'实取须多于应取'],
      ['贴钱求价','base',[11,5,5,2,7,0],'所买须正'],
      ['贴钱求价','base',[6000000000000000000,4000000000000000001,3,2,7,3],'逐因相乘越界'],
      ['递损还本','base',[1,1,[2,1,3],'末余'],'每取须成对'],
      ['递损还本','alt',[1,1,[5,5],'末余'],'所据为零率'],
      ['递损还本','base',[1,1,[5,0],'合取'],'所据为零率'],
      ['递损还本','base',[1,1,[4000000000,2000000000,4000000000,2000000000],'末余'],'逐因相乘越界']
    ].each do |fn,mode,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  库务两益四笔同答，八笔停因'
  end

  def self.check_yicheng(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    item = catalog.find { |i| i[:fn]=='异乘同除' }
    abort '异乘同除出处或先约有异' unless item && item[:book].include?('算学启蒙') && item[:alt]
    [
      [[[3,6,9,0],[5,3,4],[9,8,7,9]],[%w[6 8 2 6 5],['0']]],
      [[[1,4],[1,2],[1,5]],[%w[1 7],['6']]],
      [[[4,6],[2,5],[1,8]],[%w[3 3],['3']]]
    ].each do |values,expected|
      r = machine.answer('fn'=>'异乘同除','values'=>values,'mode'=>'both')
      abort "异乘同除商余有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==expected && r[:same]
    end
    [
      ['base',[[1],[0],[2]],'零不为法'],
      ['alt',[[0],[0],[2]],'零不为法'],
      ['base',[[1],[2],[0,3]],'首位不得空置']
    ].each do |mode,values,why|
      r = machine.answer('fn'=>'异乘同除','values'=>values,'mode'=>mode)
      abort "异乘同除停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  异乘同除出处、三笔两路同余、三笔停因'
  end

  def self.check_jiugui(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    item = catalog.find { |i| i[:fn]=='九归除' }
    abort '九归除出处有异' unless item && item[:book].include?('算学启蒙')
    [
      [[[1,7,7,4,5],[2,1,0]],[%w[8 4],%w[1 0 5]]],
      [[[1,9,8],[2,9]],[%w[6],%w[2 4]]],
      [[[2,8,9],[2,9]],[%w[9],%w[2 8]]]
    ].each do |values,expected|
      r = machine.answer('fn'=>'九归除','values'=>values,'mode'=>'base')
      abort "九归除商余有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==expected
    end
    [
      [[[9],[0]],'零不为法'],
      [[[9],[0,1]],'首位不得空置'],
      [[[10],[2]],'一位至多九']
    ].each do |values,why|
      r = machine.answer('fn'=>'九归除','values'=>values,'mode'=>'base')
      abort "九归除停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  九归除出处、三笔商余、三笔停因'
  end

  def self.check_liutou(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['留头乘',[[8,4],[2,1,0]],%w[1 7 6 4 0]],
      ['身外减',[[7,5,2,4],[1,1,0]],[%w[6 8],%w[4 4]]],
      ['留头退位',[[6,3,2,5,0,0],[3,8,0],4],[%w[2 4 0 3 5],['0'],'4']],
      ['留头退位',[[2,1,0,6],[7,2],4],[%w[1 5],%w[1 6 3 2],'4']],
      ['逐等通末',[[5,7,18],[16,24]],'2106'],
      ['逐等拆末',[2106,[16,24]],%w[5 7 18]]
    ].each do |fn,values,expected|
      item = catalog.find { |i| i[:fn]==fn }
      abort "#{fn} 出处有异" unless item && item[:book].include?('算学启蒙')
      both = fn=='留头退位'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>both ? 'both' : 'base')
      abort "#{fn} 实得有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==expected && (!both || r[:same])
    end
    [
      ['留头乘',[[0,1],[7]],'首位不得空置'],
      ['身外减',[[8],[1]],'率须有身下位'],
      ['身外减',[[8],[2,1]],'率须以一领头'],
      ['逐等通末',[[5,7,24],[16,24]],'所纳下等须不满上一等'],
      ['逐等拆末',[2106,[16,1]],'相邻两等的进率须大于一']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'base')
      abort "#{fn} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  启蒙五益出处、六笔正例（含两笔先约）和五笔停因'
  end

  def self.check_qimeng(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    catalog.each do |item|
      next unless %w[纵横因 身外加 斤下留 筹乘 进退位].include?(item[:fn])
      source = %w[纵横因 身外加 斤下留].include?(item[:fn]) ? '算学启蒙' : (item[:fn]=='筹乘' ? '孙子算经' : '夏侯陽算經')
      abort "#{item[:fn]} 出处串篇" unless item[:book].include?(source)
    end
    [
      ['纵横因',[[1,4,4],[3,0,0]],%w[4 3 2 0 0]],
      ['身外加',[[3,2,6,0],[1,7,0,5]],%w[5 5 5 8 3 0 0]],
      ['斤下留',[1],%w[0 625 4]],
      ['斤下留',[10],%w[0 6250 4]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'base')
      abort "#{fn} 实得有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==expected
    end
    [
      ['纵横因',[[3,4],[2,1]],'率只取一个非零位'],
      ['身外加',[[3,4],[2,1]],'率须以一领头'],
      ['身外加',[[3,4],[1]],'率须有身下位'],
      ['斤下留',[-1],'所入为负']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'base')
      abort "#{fn} 停因有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  启蒙三益出处、四笔正例和四笔停因'
  end

  def self.check_sixing(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      [[2,-2,2,-2],%w[6 4 5 3 1 1]],
      [[-459358,430528,434372,-463202],%w[186 124 155 93 31 31]],
      [[-921726,863928,870012,-927810],%w[234 156 195 117 39 39]],
      [[-990160,926080,940880,-999920],%w[240 160 220 120 60 40]],
      [[-978640,910720,944720,-996080],%w[240 160 260 120 100 40]]
    ].each do |values,expected|
      r=machine.answer('fn'=>'四实求形','values'=>values,'mode'=>'both')
      abort "四实求形 #{values} 两路有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected
      abort '四实求形未直召分篇' unless r[:code].include?('术/玉鉴/四实求形.dao')
    end
    [
      [[3,-2,2,-2],'alt','所求与原条件不合'],
      [[2,-1,2,-2],'alt','所求与原条件不合'],
      [[-995200,932800,939200,-1001600],'base','超出本问范围'],
      [[-995200,932800,939200,-1001600],'alt','超出本问范围'],
      [[6602,-8802,2202,2198],'base','超出本问范围'],
      [[152752,146698,149402,-482652],'alt','超出本问范围'],
      [[0,0,0,0],'alt','须有合题的正整量']
    ].each do |values,mode,why|
      r=machine.answer('fn'=>'四实求形','values'=>values,'mode'=>mode)
      abort "四实求形 #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  四实求形，五笔盖住两差，七笔查余、还行与界限'
  end

  def self.check_sanshi_qichang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    seed, size = %w[三事齐长 三事求长]
    [
      [seed,[7,6,2,3],'both',%w[12 14 8 3716 64]],
      [seed,[2,4,2,4],'both',%w[4 2 2 44 4]],
      [seed,[3,12,1,4],'both',%w[4 1 1 37 1]],
      [seed,[3,4,11,8],'both',%w[8 6 11 504 121]],
      [size,[4080400,3,4,11,8],'both',%w[160 120 220]],
      [size,[1103228,3,12,1,4],'both',%w[124 31 31]],
      [size,[1124188,3,4,15,12],'both',%w[104 78 130]],
      [size,[116, '9223372036854775807','9223372036854775807',1,1],'both',%w[4 4 4]],
      [size,[1277724,7,6,2,3],'both',%w[84 98 56]],
      [size,[1124188,3,4,5,4],'both',%w[104 78 130]],
      [size,[1582333116,1,1,1,1],'both',%w[1004 1004 1004]],
      [size,['9033203515625000000',1,4,1,4],'alt',%w[2500000 625000 625000]]
    ].each do |name,values,mode,expected|
      r=machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key=mode=='both' ? 'base' : 'alt'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort "#{name} 未直召分篇" unless r[:code].include?("术/玉鉴/#{name}.dao")
    end
    [
      [seed,[7,0,2,3],'base','率须正'],
      [seed,[2097152,3,1,4],'base','约后已越整尺上界'],
      [seed,[3,4,2,5081034],'alt','约后已越整尺上界'],
      [seed,[1,1599,1,1601],'alt','约后已越整尺上界'],
      [size,[4080401,3,4,11,8],'base','须有合题正量'],
      [size,[4080401,3,4,11,8],'alt','共积不合整组三长'],
      [size,[1277725,7,6,2,3],'alt','共积不合整组三长'],
      [size,[1277723,7,6,2,3],'base','须有合题正量'],
      [size,['9033203515625000000',1,4,1,4],'base','相乘越界'],
      [size,['9033203515625000001',1,4,1,4],'alt','共积不合整组三长']
    ].each do |name,values,mode,why|
      r=machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  三事齐长与按倍求长，十一笔同答、一笔大数先约、十笔停因'
  end

  def self.check_zhoutai(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    root, towers, cones, mixed = %w[周根合积 台积求形 锥积求形 方圆杂积]
    entries = catalog.select { |i| [root,towers,cones,mixed].include?(i[:fn]) }
    abort '释锁末八问分篇有异' unless entries.size==4 && entries.all? { |i|
      i[:book].include?('算学启蒙') && i[:entry]=="启蒙/#{i[:fn]}.dao"
    }
    wide = [108000000006000]
    [
      [root,[114],'both',%w[36 12]],
      [towers,['方台',258,1,1,2],'both',%w[5 8 6]],
      [towers,['圆台',5040,1,108,16],'both',%w[36 72 20]],
      [cones,['方锥',9408,1,22],'both',%w[28 36]],
      [cones,['圆锥',3072,1,61],'both',%w[64 27]],
      [mixed,['三件',1277724,1,14,28],'both',%w[98 84 56]],
      [mixed,['四件',18586,1,2,8],'both',%w[16 24 14 48]],
      [mixed,['五件',6724437,200,4,3],'both',%w[24 28 84 24 21]],
      [towers,['方台',124384,3,18,-14],'both',%w[28 32 46]],
      [towers,['圆台',72637,18,71,-9],'both',%w[29 42 38]],
      [root,wide,'alt',%w[36000000 12000000]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort "#{name} 未直召分篇" unless r[:code].include?("术/启蒙/#{name}.dao")
    end
    [
      [root,[120],'alt','余数不合周根'],
      [towers,['圆台',5040,1,108,-109],'base','高多于上周超出两周和'],
      [cones,['圆锥',3073,1,61],'alt','无合题正整尺'],
      [cones,['方锥',9409,1,22],'alt','开方不尽'],
      [mixed,['四件',18579,1,2,8],'base','无合题正整尺'],
      [mixed,['五件',1,7,4,3],'alt','有余，未得整步'],
      [root,wide,'base','相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  周根合积、台积求形、锥积求形、方圆杂积，十笔同答、周根大数与七停'
  end

  def self.check_shuangshang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    ratios, sides, squares, circles = %w[直田两商 直田较和 方田并求 三率合田]
    names = [ratios,sides,squares,circles]
    entries = catalog.select { |i| names.include?(i[:fn]) }
    abort '两商与方圆的分篇或出处有异' unless entries.size==4 && entries.all? { |i|
      i[:book].include?('算学启蒙') && i[:entry]=="启蒙/#{i[:fn]}.dao"
    }
    tall = ['较乘和',2000000000000000000,3000000000000000000]
    wide = ['两方余',3999999000000,999998000000]
    [
      [ratios,['两商并',1024,425,100],'both',%w[16 64 1 4 4 1]],
      [ratios,['两商减',4096,15,4],'both',%w[32 128 1 4 4 1]],
      [squares,['两方并',6529,3120],'both',%w[48 65]],
      [squares,['两方余',1268,748],'both',%w[28 36]],
      [sides,['较乘和',2065,2256],'both',%w[35 59]],
      [sides,['根加和',129,39],'both',%w[25 64]],
      [squares,['三方等较',14384,204],'both',%w[52 68 84]],
      [circles,[283563,50,7],'both',%w[42 49 56]],
      [sides,tall,'alt',%w[1000000000 2000000000]],
      [squares,wide,'alt',%w[1000000 2000000]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort "#{name} 未直召分篇" unless r[:code].include?("术/启蒙/#{name}.dao")
    end
    [
      [ratios,['两商并',6,1,1],'base','两商并不足二'],
      [ratios,['两商减',7,3,2],'alt','有余，未得整步'],
      [sides,['根加和',39,39],'base','根加和须大于较'],
      [squares,['两方余',1268,749],'alt','两余不能同成'],
      [circles,[1,3,1],'alt','有余，未得整步'],
      [sides,tall,'base','相乘越界'],
      [squares,wide,'base','相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  直田两商、直田较和、方田并求、三率合田，八笔同答、两笔巧算、七停'
  end

  def self.check_fangchi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    fields, take, pond = %w[方圆合地 直田分取 方圆留地]
    names = [fields,take,pond]
    entries = catalog.select { |i| names.include?(i[:fn]) }
    abort '方圆与分取的分篇或出处有异' unless entries.size==3 && entries.all? { |i|
      i[:book].include?('算学启蒙') && i[:entry]=="启蒙/#{i[:fn]}.dao"
    }
    ten = ['多一平',2856,[2,11,10,13,5,8],2,1]
    [
      [fields,[2268,1,0],%w[36 36]],
      [fields,[1708,1,13],%w[25 38]],
      [take,['长平并',2352,[5,8,2,3],63,1],%w[42 56]],
      [take,['多一平',2856,[2,11,7,13,5,8],2,1],%w[42 68]],
      [take,['少二长',4704,[3,4,1,4,1,2,2,3],7,3],%w[56 84]],
      [take,['长平并',12,[1,1,2,1],10,1],%w[3 4 2 6]],
      [pond,['圆田','只核数',7943,4,13,1],%w[91 117 65 91]],
      [pond,['圆田','按古率',7943,4,13,1],%w[65 91]],
      [pond,['方田','按古率',486,1,99,10],%w[27 18]]
    ].each do |name,values,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'both')
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected
      abort "#{name} 未直召分篇" unless r[:code].include?("术/启蒙/#{name}.dao")
    end
    [
      [take,ten,'base','没有正有理根'],
      [take,ten,'alt','没有正有理根'],
      [take,['多一平',2856,[2,11,7,13],2,1],'alt','率数与取法不合'],
      [take,['长平并',12,[1,1001,1,1],10,1],'base','至一千'],
      [fields,[2268,1,-1],'alt','须非负'],
      [pond,['方田','按古率',486,1,1,3],'base','通数未尽'],
      [pond,['圆田','按古率',1,0,1,1],'alt','分母须正']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  方圆合地、直田分取、方圆留地，九笔同答、七停，含题面十份与按草七份'
  end

  def self.check_shisuo(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    digit, fourth, circle, field = %w[开方布商 开三乘方 圆田开径周 直田和较]
    part = '启蒙/直田和较.dao'
    entries = catalog.select { |i| [digit,fourth,circle,field].include?(i[:fn]) }
    abort '开方释锁门出处或分篇有异' unless entries.size==4 && entries.all? { |i|
      i[:book].include?('算学启蒙') && (i[:fn]!=field || i[:entry]==part)
    }
    big = ['和求较',4000000002000000000,4000000001]
    [
      [digit,['平方',4096],'base',%w[64 0 10 6 600 100 0 3600 496 1 4 124 1 0 496 0]],
      [digit,['立方',17576],'base',%w[26 0 10 2 4000 2000 1000 8000 9576 1 6 1596 66 1 9576 0]],
      [fourth,[705911761,625],'both',%w[163 5 0]],
      [fourth,[80,1],'both',%w[2 1 64]],
      [fourth,[16000000,1000000],'alt',%w[2 1 0]],
      [circle,['径',588,1],'both',%w[28 1 0]],
      [circle,['周',1875,4],'both',%w[75 1 0]],
      [circle,['周',468750000,1000000],'alt',%w[75 1 0]],
      [field,['和求平',2052,92],'both',%w[38 54 92 16]],
      [field,['和求较',1288,74],'both',%w[28 46 74 18]],
      [field,['较求平',1176,25],'both',%w[24 49 73 25]],
      [field,['较求和',1456,30],'both',%w[26 56 82 30]],
      [field,['和求较',9,6],'both',%w[3 3 6 0]],
      [field,big,'alt',%w[2000000000 2000000001 4000000001 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort '直田试算未直召小篇' if name==field && !r[:code].include?("术/#{part}")
    end
    [
      [digit,['平方',-1],'base','积为负'],
      [fourth,[1,0],'base','积母须正'],
      [fourth,[-1,3],'alt','积子为负'],
      [fourth,[16000000,1000000],'base','补母越界'],
      [circle,['周',468750000,1000000],'base','相乘越界'],
      [field,['和求平',0,1],'base','积步须正'],
      [field,['较求平',1,-1],'alt','云数须非负'],
      [field,['和求较',10,6],'alt','积过和所容'],
      [field,['较求和',2,0],'alt','开不尽'],
      [field,big,'base','相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    [
      [fourth,[32,16],%w[2 2 16],%w[1 1 1],4,2,1],
      [circle,['周',1,2],%w[9 4 15],%w[2 1 2],2,6,1]
    ].each do |name,values,base,alt,k,n,d|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'both')
      abort "#{name} 未区分两尺 #{r}" unless r[:status]=='different' && !r[:ok] && r[:same]==false && r[:result].values_at('base','alt')==[base,alt]
      [base,alt].each do |triple|
        m,t,b = triple.map(&:to_i)
        abort "#{name} 未还实" unless (m**k+b)*d==n*t**k && b>=0 && m**k+b<(m+1)**k
      end
    end
    puts '过  开方布商、开三乘方、圆田开径周、直田和较，十四笔、十停、两次异尺还实'
  end

  def self.check_fangfu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    step, silk, field = %w[倍行并减 三家持丝 分和求边]
    part = '启蒙/分和求边.dao'
    entries = catalog.select { |i| [step,silk,field].include?(i[:fn]) }
    abort '方程正负门出处或分篇有异' unless entries.size==3 && entries.all? { |i|
      i[:book].include?('算学启蒙') && (i[:fn]==field ? i[:entry]==part : i[:entry]=='方程术.dao')
    }
    big = ['开周',[1,2,2,9,5400000000],[-1,6,2,3,4200000000]]
    [
      [step,[[4,3,1,148],1,[3,1,4,132],1,'相减'],'base',%w[1 2 -3 16]],
      [step,[[0,-1,24,1500],5,[0,5,-1,300],1,'相并'],'base',%w[0 0 119 7800]],
      [silk,[148,128,132],'both',%w[84 1 68 1 52 1]],
      [silk,[149,128,132],'both',%w[1189 14 957 14 717 14]],
      [field,['开周',[1,2,2,9,54],[-1,6,2,3,42]],'both',%w[72 81 27 36 45]],
      [field,['立弦',[-4,7,6,7,22],[5,8,-1,3,14]],'both',%w[56 63 21 28 35]],
      [field,big,'alt',%w[7200000000 8100000000 2700000000 3600000000 4500000000]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort '分和试算未直召小篇' if name==field && !r[:code].include?("术/#{part}")
    end
    [
      [step,[[1,2],1,[1,2,3],1,'相减'],'base','行宽不合'],
      [step,[[1,2],1,[1,2],0,'相并'],'base','乙倍须正'],
      [step,[[9223372036854775807,2],2,[1,2],1,'相减'],'base','相乘越界'],
      [silk,[1,100,1],'alt','有一家持丝不为正'],
      [silk,[0,1,1],'base','三家所满须正'],
      [field,['开周',[1,0,2,9,54],[-1,6,2,3,42]],'alt','母须正'],
      [field,['开周',[1,2,2,9,54],[1,2,2,9,54]],'base','不能唯定'],
      [field,['开周',[1,1,0,1,8],[0,1,1,1,10]],'base','周幂开不尽'],
      [field,['立弦',[1,1,0,1,8],[0,1,1,1,10]],'alt','没有正有理根'],
      [field,big,'base','相乘越界']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  倍行并减、三家持丝、分和求边，七笔十停'
  end

  def self.check_yingbu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    price, day = %w[持钱买物 松竹等长]
    [price,day].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 先约或出处有异" unless item && item[:alt] && item[:book].include?('算学启蒙')
    end
    [
      [price,[12,15,16,57],'both',%w[231 1 18 1]],
      [price,[2,3,7,4],'both',%w[29 5 7 5]],
      [price,[2000000000,5000000000,7000000000,5000000000],'alt',%w[9000000000 1 2 1]],
      [day,[5,2],'both',%w[20 9 70 9]],
      [day,[4,1],'both',%w[3 1 7 1]],
      [day,[5,1],'both',%w[191 59 525 59]],
      [day,[30,10],'both',%w[32 13 630 13]],
      [day,[500000000000000000,200000000000000000],'alt',%w[20 9 7000000000000000000 9]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [price,[12,15,12,57],'base','前率须大于后率'],
      [price,[17,15,16,57],'alt','多买须多于少买'],
      [price,[12,0,16,57],'alt','盈欠为零须用适足'],
      [day,[5,5],'base','松首须长于竹首'],
      [day,[1,2],'alt','松首须长于竹首'],
      [day,[5,0],'alt','倍首须正']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  持钱买物、松竹等长，八笔六停'
  end

  def self.check_xianjiao(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['和较还形',['两较',2,1,1,1],'both',%w[3 1 4 1 5 1]],
      ['和较还形',['两和',52,5,117,10],'both',%w[39 10 26 5 13 2]],
      ['和较还形',['两较',5000000000,1,2499900001,1],'alt',%w[7499800001 1 9999900000 1 12499800001 1]],
      ['和较还形',['两和',19999600002,1,22499700001,1],'alt',%w[7499800001 1 9999900000 1 12499800001 1]],
      ['黄率还较',[3,1],'both',%w[63 14 89]],
      ['黄率还较',[39,20],'both',%w[1096641 576800 333401]],
      ['弦较取份',[63,14,89],'both',%w[1 1 15393 39605]],
      ['弦较取份',[6,3,2],'both',%w[3 2 1 1]],
      ['弦较取份',[9,2,1],'both',%w[89 7 -237 20]],
      ['弦较取份',[2000000000,1000000000,1],'alt',%w[1000000000 1 -666666665000000000 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result]['alt']==expected
    end
    [
      ['和较还形',['两较',1,1,2,1],'alt','句弦较须大于股弦较'],
      ['和较还形',['两和',8,1,10,1],'base','周幂开不尽'],
      ['和较还形',['两较',5000000000,1,2499900001,1],'base','相乘越界'],
      ['黄率还较',[3,2],'alt','首句不能加正较'],
      ['弦较取份',[3,1,1],'alt','开不尽'],
      ['弦较取份',[2000000000,1000000000,1],'base','相乘越界']
    ].each do |name,values,mode,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  和较还形、黄率还较、弦较取份，十答六停'
  end

  def self.check_sanshi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['三事还边',[1,1],[3,4,5,2,1,12]],
      ['三事还边',[176,117],[495,1188,1287,396,2,2970]],
      ['三事还边',[352,234],[495,1188,1287,396,1,2970]],
      ['三事还边',[171,100],[532,1824,1900,456,3,4256]],
      ['三事还边',[1674,1275],[6200,11625,13175,4650,2,31000]],
      ['三事还边',[4096,4096],[12288,16384,20480,8192,1,49152]],
      ['三事还边',[3,1515],[]],
      ['三事回份',[495,1188,1287,2],[176,1,117,1,1485,1]],
      ['三事回份',[5,12,13,1],[32,9,26,11,30,1]],
      ['三事回份',[3,4,5,4000000],[1,4000000,1,4000000,3,1000000]],
      ['三事通尺',[4,6],[2,3,176,117,1,2]],
      ['三事通尺',[3,5],[3,5,558,425,3,6]],
      ['三事通尺',[1,3],[]],
      ['三事列形',[171],[1,2,1,1,1,1,171,171,171,3,4,171,100,3,3,1,0,0]],
      ['三事验句',[1,1,3,4,5,1],[0,1,0,1,1584,1]],
      ['三事验句',[3,1515,9,12,15,1],[0,1,-45360,1,0,1]],
      ['三事验句',[1,1,3,4,5,12],[11,18,-55,72,-55,72]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['三事还边',[4097,1],'各至四千零九十六'],
      ['三事回份',[3,4,6,1],'句股幂并须为弦幂'],
      ['三事通尺',[64,65],'约后母至六十四'],
      ['三事列形',[0],'须正'],
      ['三事验句',[1,1,3,4,5,50001],'边子与母各至五万']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 逐题起卷，避免立一次式也把长平、启蒙与分步的整篇一同带进来。
  def self.check_zhiduan_entries(items)
    by_name = items.map { |i| [i[:fn],i] }.to_h
    %w[直段立式 直段求源 长平立式 长平求源 直段回题 直段取尺 直段分边 直段分黄 长平回题 长平两云 积幂减平 长平分列 长平分边 和积弦回题 两首还田 和积弦求源 平幂回题 平幂求源 三五回题 三五还田 长根回题 长根还田 开方数回题 开方数还田].each do |name|
      item = by_name.fetch(name)
      code = script(item,item[:fields].map { |f| f[:sample] },item[:alt] ? 'both' : 'base')
      abort "#{name} 未直召对应分篇" unless item[:file]=='直段求源术' && code.include?("术/玉鉴/#{name}.dao")
    end
  end

  def self.check_zhiduan_fenbu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['直段回题',['句',15,20,25,2],[4225,4,375,4]],
      ['直段回题',['股',15,20,25,2],[875,2,450,1]],
      ['直段回题',['弦',15,20,25,2],[250,1,5,2]],
      ['直段回题',['黄方',3,4,5,7],[-2,49,1,1]],
      ['直段取尺',['句',12833,5,1027,5],[64165,5135,5,1,5]],
      ['直段取尺',['句',1189,181,56,181],[215209,10136,181,1,181]],
      ['直段取尺',['句',659228245,1,58774320,1],[659228245,58774320,905,1,1]],
      ['直段取尺',['句',169,2,15,2],[]],
      ['直段取尺',['股',875,2,450,1],[70,72,2,5,2]],
      ['直段取尺',['弦',250,1,5,2],[40,1,1,5,2]],
      ['直段分边',['句',4225,4,375,4],[15,20,25,10,2]],
      ['直段分边',['股',1750,4,900,2],[15,20,25,10,2]],
      ['直段分边',['弦',250,1,5,2],[15,20,25,10,2]],
      ['直段分边',['弦',250,1,1,1],[]],
      ['直段分边',['句',1189,1,56,1],[]],
      ['直段分边',['黄方',0,1,7,6],[3,4,5,2,6]],
      ['直段分边',['黄方',-2,49,1,1],[3,4,5,2,7]],
      ['直段分边',['黄方',119,1936,119,88],[51,68,85,34,88,35,84,91,28,88]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['直段回题',['股',4,3,5,1],'句须短于股'],
      ['直段回题',['句',3,4,6,1],'须合弦幂'],
      ['直段取尺',['弦',40,1,32769,1],'率子各至'],
      ['直段取尺',['股',70,1,72,0],'分子分母须正'],
      ['直段分边',['句',1000000000,1,1,9],'未查边'],
      ['直段分边',['黄方',-32769,1,7,5],'所欠的子']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 直段五至八。两次量相合仍须验首，分步第八问可有两副田。
  def self.check_changping_yun(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['长平回题',[5,9,12,1],[8460,1,3,1]],
      ['长平回题',[6,12,25,1],[1950,1,7,1]],
      ['长平回题',[7,16,24,1],[9744,1,4,1]],
      ['长平回题',[8,15,20,2],[11235,2,55,4]],
      ['长平两云',[6,1,1,8,55,4],[15,20,2]],
      ['长平两云',[8,33,2,6,7,1],[279,1010,60]],
      ['长平两云',[6,-1,15,8,19,12],[1,1,1]],
      ['长平两云',[6,0,1,8,1,8],[9,10,120]],
      ['长平两云',[5,-1,1,6,1,1],[]],
      ['长平两云',[6,1,1,8,1,1],[]],
      ['积幂减平',[11655,1,33,2],[9,12,1]],
      ['积幂减平',[494,405,71,36],[13,25,15,162,175,135]],
      ['积幂减平',[-11,900,35,24],[33,80,60,54,115,90]],
      ['积幂减平',[-339,2401,1,3],[1,2,7]],
      ['积幂减平',[1,7,1,1],[]],
      ['积幂减平',[0,1,1,12],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['长平回题',[5,2,1,1],'长不得短于平'],
      ['长平回题',[8,30001,30001,1],'两边子与同母各至三万'],
      ['长平两云',[6,1,1,6,2,1],'须取不同问次'],
      ['长平两云',[5,1,1,7,-1000001,1],'子绝对值至百万'],
      ['积幂减平',[-1,2,0,1],'次子须正'],
      ['积幂减平',[0,1,7601,12],'总数至七千六百，未逐格']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 五至七须能按格重列。八改从共口进也要交齐两形。
  def self.check_changping_sanli(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['长平分列',[5,8460,1,3,1],[-684531,108,22,1,9,27]],
      ['长平分列',[6,1950,1,7,1],[-3510000,1050,115,1,9,105]],
      ['长平分列',[7,9744,1,4,1],[-446976,2544,93,1,4,48]],
      ['长平分列',[5,4,9,0,1],[-4,0,1,0,6,0]],
      ['长平分列',[7,67,32,7,24],[78,-59,8,1,8,7]],
      ['长平分列',[6,1,7,1,3],[]],
      ['长平分边',[5,66775,16,5,2],[15,20,2]],
      ['长平分边',[6,20,343,1,3],[1,5,7]],
      ['长平分边',[7,67,32,7,24],[8,27,24,2,5,4]],
      ['长平分边',[7,-17,324,1,6],[8,15,18,52,57,36]],
      ['长平分边',[8,494,405,71,36],[13,25,15,162,175,135]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['长平分列',[5,8460,0,3,1],'首母须正'],
      ['长平分列',[5,1,1,-1,7],'长平较不能为负'],
      ['长平分列',[7,1,1,1,1200012],'齐云之母至十万'],
      ['长平分列',[6,1,14400,16667,5],'合段绝对值至十万'],
      ['长平分边',[9,1,1,1,1],'只收第五至八问']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

# 和积弦。第九首相等时换三相和，十留二余，斜不可开仍有两首。
  def self.check_hejixian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['和积弦回题',[9,12,1],[99,1,13932,1,333,1,3,1,225,1,36,1]],
      ['和积弦回题',[5,8,1],[31,1,2120,1,129,1,3,1,89,1]],
      ['两首还田',[71,1,333,1],[]],
      ['两首还田',[99,1,333,1],[9,12,1]],
      ['两首还田',[11,49,37,49],[3,4,7]],
      ['和积弦求源',[9,11,1,12,1],[3,4,1,7,1]],
      ['和积弦求源',[9,11,1,30,1],[5,12,1,17,1]],
      ['和积弦求源',[10,732,2401,1,7],[3,4,7,12,49]],
      ['和积弦求源',[10,744,2401,1,7],[]],
      ['和积弦求源',[11,333,1,36,1],[9,12,1,15,1]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['和积弦回题',[3,2,5],'长不得短于平'],
      ['两首还田',[3,0,9,1],'第一母须正'],
      ['和积弦求源',[10,9,1,-1,1],'较不得负'],
      ['和积弦求源',[9,99,1,0,1],'三相和须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 直段十二、十六。前后田互换，负首、错母与大通实另验。
  def self.check_sanwu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['三五回题',[10,6],[-9575,729,15,25,9]],
      ['三五还田',[279630,1],[18,30,1]],
      ['三五还田',[-9575,729],[15,25,9]],
      ['三五还田',[21456,1],[48,80,5]],
      ['三五还田',[1,1],[]],
      ['长根回题',[12,7,4,7],[222336,16807,112,144,49]],
      ['长根还田',[3900,1,7,1],[12,25,1]],
      ['长根还田',[444672,33614,8,14],[112,144,49]],
      ['长根还田',[5075,64,1,1],[14,25,4]],
      ['长根还田',[5075,63,1,1],[]],
      ['长根还田',[2000000001,100000000,1,1000000000],[2000000001,4000000000,1000000000]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['三五回题',[1,55109],'四次母越界'],
      ['三五还田',[2,0],'母须正'],
      ['长根回题',[2,1,3,1],'平不大于长'],
      ['长根还田',[3900,1,0,1],'子须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 十七、十八。只给本题首数，另验负首、同形异写与大通实。
  def self.check_kaiyuan(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['开方数回题',[17,3,2],[1031535,64,27,72,12,8]],
      ['开方数回题',[18,8,3],[1896153184,59049,864,1024,216,81]],
      ['开方数还田',[17,147216,1],[8,12,2,1]],
      ['开方数还田',[18,177162,1],[12,30,3,1]],
      ['开方数还田',[17,2063070,128],[27,72,12,8]],
      ['开方数还田',[17,-807,64],[1,24,4,8]],
      ['开方数还田',[17,-57550194667647456,8594754748609397887],[1,96774,16129,2048383]],
      ['开方数还田',[17,1,125],[]],
      ['开方数还田',[18,1896153184,59049],[864,1024,216,81]],
      ['开方数还田',[18,9055437988671226560,1],[240,12538320,60,1]],
      ['开方数还田',[18,9055437988671226561,1],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['开方数回题',[17,1,256],'母幂过界'],
      ['开方数还田',[18,3,0],'母须正'],
      ['开方数回题',[18,13,5],'长不可短于平'],
      ['开方数回题',[18,61,1],'相乘越界']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积第一问。书题、负平假根、半积、带分田与超格斜幂。
  def self.check_xiejiao(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['斜较回题',[27,36,16],[891,256,45,16,0,27,8]],
      ['斜较回题',[864,1024,81],[828416,6561,1339,81,2151]],
      ['斜较回题',[200000,9999999999,127],[787385827244096063,254,10000000001,127,0,19999800000,127]],
      ['斜较回题',[6000000000,8000000000,11],[4000000000000000000,11,10000000000,11,0,12000000000,11]],
      ['斜较还田',[67,1,20,1],[5,12,13,1]],
      ['斜较还田',[1782,512,81,24],[27,36,45,16]],
      ['斜较还田',[233,2,24,1],[8,15,17,1]],
      ['斜较还田',[58,1,12,1],[]],
      ['斜较还田',[787385827244096063,254,19999800000,127],[200000,9999999999,10000000001,127]],
      ['斜较还田',[787385827244096064,254,19999800000,127],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['斜较还田',[1,0,6,1],'须正'],
      ['斜较回题',[4,3,1],'平不可大于长'],
      ['斜较回题',[6000000000,8000000000,1],'合成单整数越界']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积八。两次开方各守其余，三率由面与余另求。
  def self.check_bajiaotian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['八角回题',[12,1,1],[106416,5,3456,5,24,5]],
      ['八角回题',[12,1,2],[531936,25,17136,25,119,25]],
      ['八角回题',[28,1,3],[617712,1,3840,1,240,49]],
      ['八角回题',[5,2,1],[1005,16,30,1,24,5]],
      ['八角还阔',[106416,5,1],[1459,1,0,12,1,0]],
      ['八角还阔',[106416,5,2],[7294,1,14400]],
      ['八角还阔',[106416,5,3],[71491,5,45264]],
      ['八角还阔',[58,5,1],[39,1,0,1,1,1]],
      ['八角还阔',[1005,16,1],[163,2,0,5,2,0]],
      ['八角还阔',[9223372036854775807,1,1],[30370004999,1,46192591060]],
      ['八角辨率',[12,1,106416,5],[24,5,1]],
      ['八角辨率',[12,1,531936,25],[119,25,2]],
      ['八角辨率',[28,1,617712,1],[240,49,3]],
      ['八角辨率',[12,1,106417,5],[3457,720,0]],
      ['八角探题',[106416,5],[1,12,1,0]],
      ['八角探题',[106417,5],[]],
      ['八角探题',[567,25],[2,9,5,0]],
      ['八角探题',[8704,1089],[2,40,33,50,3,40,33,17]]
    ].each do |fn,values,expected|
      mode = fn=='八角辨率' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode=='base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['八角回题',[12,1,4],'方五斜七'],
      ['八角还阔',[7,0,1],'母须正'],
      ['八角辨率',[0,1,7,5],'面阔与题余须正'],
      ['八角探题',[3,-2],'母须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积九。一腰接两半，端差遮去时须收全两候。
  def self.check_sanguang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['三广量田',[16,12,18,48,1],[336,1,360,1,696,1]],
      ['三广量田',[5,3,8,7,2],[7,2,77,16,133,16]],
      ['三广量田',[100000001,4,10,12,1],[300000015,1,42,1,300000057,1]],
      ['三广回题',[4,1,2,1],[15888,1,16,12,18,48,4,1]],
      ['三广回题',[7,2,3,2],[4517289,1024,112,84,124,217,28,8]],
      ['三广回题',[4,1,499,10],[-28043,24000,160,120,659,1,40,10]],
      ['三广回题',[100,1,1,1],[4271329273017361,24,400,300,401,1009297,100,1]],
      ['三广还形',[15888,1,2,1],[16,12,18,48,4,1]],
      ['三广还形',[15889,1,2,1],[]],
      ['三广还形',[4517289,1024,3,2],[112,84,124,217,28,8]],
      ['三广还形',[52404616,1,647,1],[44,33,691,726,11,1]],
      ['三广寻差',[4,1,15888,1],[2,48,1]],
      ['三广寻差',[4,1,15889,1],[]],
      ['三广寻差',[11,1,52404616,1],[114,1259,1,647,726,1]],
      ['三广寻差',[9,1,32590642,3],[66,679,1,279,466,1]],
      ['三广寻差',[9,2,156925103,3456],[8,1861,24]]
    ].each do |fn,values,expected|
      mode = fn=='三广寻差' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode=='base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['三广量田',[16,0,18,48,1],'子母须正'],
      ['三广回题',[4,1,50,1],'扣去端差'],
      ['三广还形',[15888,0,2,1],'子母须正'],
      ['三广寻差',[2,1,1,1],'不足以成正长']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 给积反求两段，另辨腰位不定和不能成田。
  def self.check_sanguang_yao(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      [[16,12,18,48,1,696,1],[24,1,24,1]],
      [[16,12,18,48,1,690,1],[30,1,18,1]],
      [[18,12,16,48,1,690,1],[18,1,30,1]],
      [[16,12,16,48,1,672,1],[0]],
      [[16,12,18,48,1,720,1],[]],
      [[5,3,8,7,2,133,16],[7,4,7,4]]
    ].each do |values,expected|
      r = machine.answer('fn'=>'三广定腰','values'=>values,'mode'=>'base')
      abort "定腰 #{values} 交答有异 #{r}" unless r[:ok] && r[:result]['base']==expected.map(&:to_s)
    end
    r = machine.answer('fn'=>'三广定腰','values'=>[16,12,18,48,1,696,0])
    abort "定腰零母未停 #{r}" unless r[:status]=='stopped' && r[:output].include?('子母须正')
  end

  # 混积七。取底须知方向，负余可有两股。第三口另造题。
  def self.check_sanxie(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['三斜还形',[76,1,9,1,2,1],[8,15,6,21,17,10,1]],
      ['三斜还形',[28,1,9,1,2,1],[]],
      ['三斜还形',[72,1,3,1,1,1],[]],
      ['三斜还形',[639,2,12,1,9,2],[36,48,27,75,60,45,2]],
      ['三斜还形',[0,1,6,7,4,21],[16,30,12,42,34,20,21]],
      ['三斜还形',[-3840,26047,270,427,60,427],[240,450,180,630,510,300,427]],
      ['三斜还形',[-582120,8128201,2646,2851,294,2851],[1960,9702,2058,11760,9898,2842,8553,6615,15876,4116,19992,17199,7791,11404]],
      ['三斜回题',[8,15,6,1],[76,1,17,10,1,0,0,9,1,2,1]],
      ['三斜回题',[8,15,5,1],[72,1,17,9,1,0,8]],
      ['三斜回题',[36,48,27,2],[639,2,60,45,2,0,0,12,1,9,2]],
      ['三斜同题',[20,99,21,45,108,28],[-582120,8128201,2646,2851,294,2851]],
      ['三斜同题',[8,15,6,8,15,6],[-3840,26047,270,427,60,427]],
      ['三斜同题',[8,15,6,36,48,27],[]]
    ].each do |fn,values,expected|
      mode = fn=='三斜同题' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode=='base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['三斜还形',[76,1,2,1,9,1],'中斜所多须大'],
      ['三斜回题',[12,9,5,1],'大斜须长'],
      ['三斜同题',[8,6,15,8,15,6],'长段须大']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积六。书题、开方有余、分步、两形及重合。
  def self.check_suotian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['梭田回题',[18,24,1],[36,1,5,1,0,4,1]],
      ['梭田回题',[34,186,1],[30278,1,13,1,18]],
      ['梭田回题',[44,77,4],[2299,16,18,4,0,1,1]],
      ['梭田回题',[240,96,25],[-59904,625,55,25,0,13,5]],
      ['梭田还形',[36,1,4,1],[18,24,9,1]],
      ['梭田还形',[2299,16,1,1],[44,77,22,4]],
      ['梭田还形',[-832,1,11,1],[28,8,14,1,32,24,16,1]],
      ['梭田还形',[-59904,625,26,10],[240,96,120,25,300,264,150,25]],
      ['梭田还形',[-7072,49,23,7],[88,56,44,7]],
      ['梭田还形',[1,5,1,1],[]],
      ['梭田同题',[3,5,1],[-832,1,11,1]],
      ['梭田同题',[11,17,5],[-59904,625,13,5]],
      ['梭田同题',[3,3,1],[-7072,49,23,7]],
      ['梭田同题',[3,3,2],[]]
    ].each do |fn,values,expected|
      mode = fn=='梭田同题' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode=='base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['梭田回题',[18,0,1],'须正'],
      ['梭田还形',[36,1,0,1],'须正'],
      ['梭田同题',[2,1,1],'开方数须大于一']
    ].each do |fn,values,why|
      r=machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积第五问。辨衍字、半步、两形与重合。换形只有一路。
  def self.check_guitian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['圭田回题',[12,25,1],[50,1,1,1]],
      ['圭田回题',[11,15,3],[-65,6,-7,3]],
      ['圭田回题',[34,93,1],[1209,1,25,1]],
      ['圭田回题',[8,9223372036854775807,1],[0,1,9223372036854775791,1]],
      ['圭田还形',[50,1,1,1],[12,25,1]],
      ['圭田还形',[56,1,1,1],[]],
      ['圭田还形',[-18,1,1,1],[7,16,2,4,9,1]],
      ['圭田还形',[-130,12,-14,6],[11,15,3,33,52,6]],
      ['圭田还形',[-289,16,1,1],[15,34,4]],
      ['圭田还形',[-4,1,1,1],[15,32,2]],
      ['圭田还形',[0,1,9223372036854775791,1],[8,9223372036854775807,1]],
      ['圭田换形',[33,52,6],[11,15,3]],
      ['圭田换形',[15,34,4],[15,34,4]],
      ['圭田换形',[12,25,1],[]]
    ].each do |fn,values,expected|
      mode = fn=='圭田换形' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode=='base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['圭田回题',[0,25,1],'阔须正'],
      ['圭田还形',[50,1,1,0],'母须正'],
      ['圭田换形',[12,-25,1],'长须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积第四问。核两阔、正长、半步、双解和开立方余积。
  def self.check_titian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['梯田回题',[16,12,25,1],[4152,1,9,1,4,1]],
      ['梯田回题',[2,1,3,1],[7,2,1,1,1,1]],
      ['梯田回题',[117,50,135,1],[560275,1,18,1,67,1]],
      ['梯田回题',[3,1,4611686018427387904,1],[9223372036854775806,1,4611686018427387901,1,2,1]],
      ['梯田还阔',[4152,1,9,1,4,1],[16,12,25,1]],
      ['梯田还阔',[34,108,2,2,7,7],[4,1,7,3]],
      ['梯田还阔',[-1,48,1,4,2,3],[9,1,12,12,10,2,13,12]],
      ['梯田还阔',[0,1,1,12,1,1],[15,3,16,12]],
      ['梯田还阔',[4153,1,9,1,4,1],[]],
      ['梯田还阔',[1,5,1,1,1,1],[]],
      ['梯田还阔',[9223372036854775806,1,4611686018427387901,1,2,1],[3,1,4611686018427387904,1]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['梯田回题',[2,2,3,1],'大阔须多于小阔'],
      ['梯田还阔',[1,1,1,1,1,0],'母须正'],
      ['梯田还阔',[1,1,0,1,1,1],'长差须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积第三问。核田积与三边和、负弦和开弦余积。
  def self.check_xianhe(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['弦和回题',[7,24,1],[17,1,25,1,0,140,1]],
      ['弦和回题',[10,24,28],[1,2,13,14,0,225,98]],
      ['弦和回题',[5,5,1],[0,1,7,1,1]],
      ['弦和回题',[3000000000,4000000000,7],[1000000000,7,5000000000,7,0,6000000084000000000,49]],
      ['弦和还边',[140,1,17,1],[7,24,25,1]],
      ['弦和还边',[450,196,9,18],[5,12,13,14]],
      ['弦和还边',[1107,128,9,16],[27,36,45,16]],
      ['弦和还边',[8,1,1,1],[]],
      ['弦和还边',[37,2,1,1],[]],
      ['弦和还边',[18,1,0,1],[]],
      ['弦和还边',[6000000084000000000,49,1000000000,7],[3000000000,4000000000,5000000000,7]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['弦和回题',[4,3,1],'句不可大于股'],
      ['弦和还边',[140,1,17,0],'各母须正'],
      ['弦和还边',[18,1,-1,1],'较不可负']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 混积第二问。核书率与开方余积、同余两面、整题分面及两端。
  def self.check_fangxie(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['方斜回题',[15,1],[2775,1,21,1,21,1,9]],
      ['方斜回题',[100,1],[973900,1,140,1,141,1,119]],
      ['方斜回题',[90,32],[-4635,4096,63,16,63,16,81]],
      ['方斜还面',[2775,1],[15,1]],
      ['方斜还面',[-26,10],[1,1,13,5]],
      ['方斜还面',[-627187,148955],[253,155,67,31]],
      ['方斜还面',[1575,1],[63,5]],
      ['方斜还面',[1576,1],[]],
      ['方斜还面',[0,1],[]],
      ['方斜还面',[9223334213699659350,1],[2097150,1]],
      ['方斜还面',[-11434946883191,9223358842721533951],[13,10485755]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['方斜回题',[0,1],'方面须正'],
      ['方斜还面',[2775,0],'母须正'],
      ['方斜回题',[2097152,1],'相乘越界']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  # 直段十三至十五。给首不喂平，给平不喂长。负首照查谷的两侧。
  def self.check_pingmi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['平幂回题',[13,10,6],[10360,729,15,25,9]],
      ['平幂回题',[14,2,3],[70642,729,6,10,9]],
      ['平幂回题',[15,8,3],[233608,729,24,40,9]],
      ['平幂求源',[13,20720,1458],[15,25,9]],
      ['平幂求源',[14,70642,729],[6,10,9]],
      ['平幂求源',[15,233608,729],[24,40,9]],
      ['平幂求源',[14,-244213542612,1061520150601],[404,420,10201]],
      ['平幂求源',[14,-252953213670,1061520150601],[606,642,10201]],
      ['平幂求源',[15,233609,729],[]],
      ['平幂求源',[13,1,27],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['平幂回题',[15,3,2],'平不大于长'],
      ['平幂回题',[14,1,1449],'六次母越界'],
      ['平幂求源',[12,1,1],'只收第十三至十五问'],
      ['平幂求源',[14,1,0],'母须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_huiyuan(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['直段分黄',[10,1,7,1],[3,4,5,2,1]],
      ['直段分黄',[70,1,35,2],[15,20,25,10,2]],
      ['直段分黄',[2,25,7,5],[3,4,5,2,5]],
      ['直段分黄',[119,1936,119,88],[51,68,85,34,88,35,84,91,28,88]],
      ['直段分黄',[1,2,2,1],[]],
      ['直段分黄',[32768,32768,32768,32768],[]],
      ['会元分边',[1,1],[3,4,5,2,1,14]],
      ['会元分边',[5,6],[15,20,25,10,2,70]],
      ['会元分边',[42,1],[147,196,245,98,8,686]],
      ['会元分边',[2,1],[]],
      ['会元分边',[250,13],[375,500,625,250,8,1750]],
      ['会元验余',[1,1],[15,0,105,0,0]],
      ['会元验余',[2,1],[21,8,148,97,1]],
      ['会元验余',[100000000,100000000],[100000111,199987679,700000783,1399386911,6]],
      ['会元带率',[1,64,1,8],[3,4,5,2,8,14]],
      ['会元带率',[1,9,1,3],[3,4,5,2,3,14]],
      ['会元带率',[25,4,5,2],[15,20,25,10,2,70]],
      ['会元带率',[7,2,3,4],[]],
      ['会元带率',[4096,4096,4096,4096],[3,4,5,2,1,14]],
      ['会元列率',[125,8],[125,69,125,56,2]],
      ['会元列率',[7,8],[]],
      ['会元列率',[294,48],[7,41,7,8,6]],
      ['会元列率',[1,3],[]],
      ['会元取率',[7,1,55],[55,1]],
      ['会元取率',[125,8,2],[250,13]],
      ['会元取率',[125,8,3],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['直段分黄',[32769,1,7,1],'四项各至'],
      ['直段分黄',[10,1,7,0],'子母须正'],
      ['会元分边',[0,1],'率与分子母须正'],
      ['会元验余',[1,100000001],'整率各至一亿'],
      ['会元带率',[1,0,1,8],'率与分子母须正'],
      ['会元列率',[1,4097],'分子母各至四千零九十六'],
      ['会元取率',[7,4,0],'序号须正'],
      ['会元取率',[4097,8,1],'分子母各至四千零九十六']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_wujiao(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['半黄还周',[91,47],[1120,320,336,464,16,1,1404,675,52,677,16,-1]],
      ['半黄还周',[35,13],[380,19,180,181,16,1,672,384,-112,400,16,-2]],
      ['半黄还周',[3,2],[]],
      ['五较回率',[3,4,5,1,2],[1,1,1,1,26,1]],
      ['五较回率',[20,21,29,1,1],[91,1,47,1,1074,1]],
      ['五较回率',[3,4,5,4000000,1024],[1,274877906944000000,1,536870912000000,13,8000000000000]],
      ['五较求元',[3,1,1,2,1,1],[2,3,4,5,0]],
      ['五较求元',[3,1,1,25,16,8],[1,3,4,5,0]],
      ['五较求元',[4,1,4,27,1,2],[4,48,64,80,0]],
      ['五较求元',[3,1,1,2,9999999999,1],[]],
      ['五较配数',[1,1,32],[2,3,4,5,26,4076]],
      ['五较配数',[16,8,32],[1,3,4,5,26,8999]],
      ['五较配数',[1,2,32],[4,48,64,80,6656,360]],
      ['五较取题',[1,1,32,1],[11,1,1,1,1,1]],
      ['五较取题',[1,1,32,4076],[5,32,32,25,1,1]],
      ['五较取题',[16,8,32,8999],[32,6,32,32,16,8]],
      ['五较取题',[1,2,32,361],[]],
      ['五较求序',[3,1,1,2,1,1,32],[37,4076]],
      ['五较求序',[3,1,1,25,16,8,32],[4461,8999]],
      ['五较求序',[4,1,1,2,1,1,32],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['半黄还周',[0,1],'两和须正'],
      ['五较回率',[3,4,5,1,1025],'回率元数'],
      ['五较求元',[3,1,1,2,0,1],'四次倍与三次倍须正'],
      ['五较配数',[1,1,33],'四项及上限各至三十二'],
      ['五较取题',[1,1,32,0],'题序从一开始'],
      ['五较求序',[3,1,1,2,1,1,0],'四项及上限须正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_shisanshi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['十三事还边',[1,1,2,1],[3,4,5,2,1,64]],
      ['十三事还边',[1,1,2,-1],[]],
      ['十三事还边',[1,1,1,1],[]],
      ['十三事还边',[5,9,1,-1],[15,20,25,10,9,320]],
      ['十三事还边',[506,1024,1,1],[72,135,153,54,64,1962]],
      ['十三事回份',[15,8,17,1],[253,65,204,1,0]],
      ['十三事回份',[3,4,5,3],[1,3,64,3,1]],
      ['十三事辨幂',[3,4,5,1,1,1],[0,1,-12,1,0,1,-8,1,4,1]],
      ['十三事辨幂',[3,4,5,3,1,3],[0,1,0,1,0,1,4,3,4,3]],
      ['十三事开积',[1,3,1,1],[64,3,8,3,64,153]],
      ['十三事开积',[1,1,2,1],[64,1,4,1,0,61]],
      ['十三事开积',[1,1,1,-1],[]],
      ['十三事分枝',[9,16],[36,1,3,1,9,27,1,3,1,0,1]],
      ['十三事分枝',[36,1],[2304,1,13,1,107,1728,1,12,1,0,0]],
      ['十三事补列',[1,1,1,0],[3072,-112,0,-41]],
      ['十三事补列',[9,16,0,0],[972,-63,0,-29]],
      ['十三事补列',[1,1,1,128],[3072,-128,0,-40]],
      ['十三事补列',[1,1,1,768],[]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['十三事还边',[1,1,1,0],'负一为少'],
      ['十三事回份',[3,4,6,1],'句股幂并须为弦幂'],
      ['十三事辨幂',[3,4,5,1,0,1],'份数须正'],
      ['十三事开积',[1,1,3,1],'幂读一只股'],
      ['十三事分枝',[1,4097],'份子母各至四千零九十六'],
      ['十三事补列',[1,3,1,0],'须两积皆整']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_wushi(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['五事还边',[4,1,1,1,2],[3,4,5,2,1,20]],
      ['五事还边',[4,1,1,1,1],[]],
      ['五事还边',[52,5,24,5,1],[5,12,13,4,1,54]],
      ['五事还边',[156,19,72,19,2],[5,12,13,4,1,54]],
      ['五事还边',[312,38,1,1,2],[95,228,247,76,72,1026]],
      ['五事回题',[5,12,13,1,1],[52,5,24,5,54,1]],
      ['五事回题',[5,12,13,1,2],[156,19,72,19,54,1]],
      ['五事辨差',[3,4,5,1,1,1],[42,1,10,1,2,1,-2,1,2,1]],
      ['五事辨差',[3,4,5,2,1,2],[21,1,5,1,1,2,-1,2,1,2]],
      ['五事求比',[52,5,1],[2,3]],
      ['五事求比',[33,16,2],[]],
      ['五事留余',[4,1,1],[4,1,5,0,5,8,0]],
      ['五事留余',[11,4,1],[11,4,22,2,0,43,-1]],
      ['五事留余',[156,19,2],[156,19,78,2,0,124297,1]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['五事还边',[4,1,1,0,2],'子母须正'],
      ['五事回题',[3,4,6,1,2],'句股幂并须为弦幂'],
      ['五事辨差',[3,4,5,1,4097,1],'尺子母各至四千零九十六'],
      ['五事求比',[8193,1,1],'倍子母各至八千一百九十二'],
      ['五事留余',[4,1,3],'读一顺减，二反差']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_lianglv(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['两率分边',[3,8,1,4],[3,4,5,2,1,30]],
      ['两率分边',[3,4,1,4],[3,4,5,2,2,30]],
      ['两率分边',[10,147,16,49],[20,21,29,12,1,180]],
      ['两率分边',[2,9,4,9],[]],
      ['两率分边',[3,8,1,3],[]],
      ['两率回题',[8,15,17,1],[8,75,4,25,96,1]],
      ['两率回题',[3,4,5,2],[3,4,1,4,15,1]],
      ['两率回题',[6,8,10,2],[3,8,1,4,30,1]],
      ['两率辨根',[24,64,16,64],[30,1,50,3,-40,3]],
      ['两率辨根',[5,36,1,9],[70,1,49,1,-35,3]],
      ['两率辨根',[3,8,2,9],[]],
      ['两率整形',[7],[]],
      ['两率整形',[8],[1,8,1,4,90,9,12,15,3,8,1,4,30,3,4,5]]
    ].each do |fn,values,expected|
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected.map(&:to_s)
    end
    # 逐边卷以股、句排，试算以率排。只换整行次序，每题八格原位对读。
    rows = File.foreach(File.join(ROOT,'验用','两率逐边.应'), encoding: 'UTF-8')
               .select { |line| line.start_with?('[') }.map { |line| JSON.parse(line).map(&:to_s) }
    abort '逐边参照缺题、重题或每题非八格' unless rows.uniq.size==93 && rows.size==93 && rows.all? { |row| row.size==8 }
    total = machine.answer('fn'=>'两率整形','values'=>[256],'mode'=>'both')
    abort '两率整形上限交答与逐边不合' unless total[:ok] && total[:same] &&
      total[:result]['base'].each_slice(8).sort == rows.sort
    [
      ['两率分边',[3,257,1,4],'率母至二百五十六'],
      ['两率辨根',[3,8,0,4],'率子须正'],
      ['两率回题',[3,4,6,1],'句股幂并须为弦幂'],
      ['两率整形',[257],'限至二百五十六']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_pingchang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    book = [5,3,1,3,4,2]
    [
      ['百鸡',[100,100],[4,18,78,20,54,26,8,11,81,40,33,27,12,4,84,60,12,28]],
      ['百鸡',[80,20],[14,3,3,70,9,1]],
      ['百鸡',[1,1],[]],
      ['百鸡补草',[33,33],[3,6,3,3,27,0,1]],
      ['百鸡补草',[101,101],[11,2,7,11,83,-16,0]],
      ['两率换份',[14,8,200,100],[4,18,8,11,12,4]],
      ['两率换份',[3,4,27,16],[1,6,5,3]],
      ['平长换份',[3,4,1,2],[1,6,1,2,11,2,1,6,1,3,4,2,5,3,1,2,11,2,*book]],
      ['平长还形',[book],[3,4,5,2,1]],
      ['平长还形',[[1,2,1,1,4,1]],[]],
      ['平长三开',[3,4,book],[3,0,3,5,0,5,5,0,1]],
      ['平长三开',[2,3,[1,2,1,1,4,1]],[2,0,2,3,0,3,3,4,0]]
    ].each do |fn,values,expected|
      mode = fn == '百鸡补草' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode == 'base' || r[:same]) && r[:result]['base']==expected.map(&:to_s)
    end
    [
      ['两率换份',[0,4,27,16],'各量须正'],
      ['平长换份',[2,3,1,1],'弦开不尽'],
      ['平长还形',[[5,3,1,3,4]],'须给平长'],
      ['百鸡补草',[20481,100],'超过所列上限']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
  end

  def self.check_huangfen(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    book = [3560,760,-7698,-1134,6522,720,-2829,-233,670,36,-82,-2,4]
    [
      ['分根逐商',[5,2,book,'实起'],%w[0 1 2184 5 436 4]],
      ['分根逐商',[-2,4,[-1,-1,2],'隅起'],%w[1 0 0 0 0 0]],
      ['黄方分候',[2,2],%w[2 1]],
      ['黄方分候',[1,5],[]],
      ['黄方还边',[2,2],[]],
      ['黄方还边',[1,3],%w[3 4 5 2 1]],
      ['黄方还边',[5,95],%w[15 20 25 10 1]],
      ['黄方两开',[3,4,5,1,5,1],%w[5 0 5 1 0 -1 0]],
      ['黄方两开',[5,12,13,1,3,1],%w[14 21 13 2 3 13 0]],
      ['黄方回题',[3,4,5,3],%w[9 12 15 3 1 9]]
    ].each do |fn,values,expected|
      mode = fn == '分根逐商' ? 'base' : 'both'
      r = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} #{values} 交答有异 #{r}" unless r[:ok] && (mode == 'base' || r[:same]) && r[:result]['base']==expected
      if fn == '黄方回题'
        check = machine.answer('fn'=>'黄方两开','values'=>r[:result]['base'],'mode'=>'both')
        abort "回题之后 #{check}" unless check[:ok] && check[:same] && check[:result]['base']==%w[15 0 15 27 0 27 1]
      end
    end
    [
      ['分根逐商',[1,0,[0,1],'实起'],'母须正'],
      ['黄方还边',[9,1],'多收一至八'],
      ['黄方两开',[3,4,5,2,1,1],'次实为负'],
      ['黄方回题',[3,4,5,4],'所得少须为正']
    ].each do |fn,values,why|
      r = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 应停于 #{why} #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  分根逐商与黄方四益，十一答四停'
  end

  def self.check_zexing(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      [[12,42,10,69,1],%w[3 4 5 1]],
      [[13,210,50,316,5],%w[7 24 25 5]],
      [[12,315,75,440,54],%w[15 20 25 36]],
      [[13,105,25,158,18],%w[7 24 25 36]]
    ].each do |values,expected|
      r = machine.answer('fn'=>'两总择形','values'=>values,'mode'=>'both')
      abort "两总择形 #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['alt']==expected
    end
    r = machine.answer('fn'=>'两总择形','values'=>[12,42,10,64,1],'mode'=>'alt')
    abort "两总择形 混入十三事 #{r}" unless r[:status]=='stopped' && r[:output].include?('不能还原正句股形')
    puts '过  两总择形，四答一停'
  end

  def self.check_liuwen(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['两总还形',[42,10,1],%w[3 4 5 1 7 24 25 5]],
      ['两总还形',[930,226,1],%w[15 112 113 1]],
      ['六问取形',[1,2],%w[3 4 5 1 15 20 25 36]],
      ['连环四商',[3,4,5,1,1,2,1],%w[1 1 12 1 3 1 2 1 0 1 -3 1]],
      ['连环四商',[15,20,25,36,1,2,2],%w[-13 18 5 3 25 108 25 36 0 1 0 1]],
      ['连环四商',[7,24,25,5,1,2,2],%w[-27 50 3996 175 168 25 41 5 1476 175 16 5]],
      ['连环并数',[7,24,25,5],%w[42 1 10 1 1593 25 316 5]],
      ['六问连环',[3,4,5,1],%w[69 1 48 1 24 1 420 1 6 1 9 1]],
      ['六问连环',[15,20,25,36],%w[220 27 125 972 25 54 875 108 5 6 625 186624]]
    ].each do |name,values,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'both')
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['alt']==expected
    end
    [
      ['两总还形',[41,10,1],'alt','无正有理形'],
      ['六问取形',[2,1],'base','没有正有理根'],
      ['连环四商',[3,4,5,1,1,2,3],'base','一为股，二为股幂'],
      ['连环并数',[3,4,6,1],'alt','三边不合句股'],
      ['六问连环',[4,3,5,1],'base','句须短于股']
    ].each do |name,values,mode,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  两总还形、六问取形、连环四商、连环并数、六问连环，九答五停'
  end

  def self.check_jiuyu(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      [[321,1,1,1,100], %w[330 430 331 431 100 40390000 228820921 100000000]],
      [[248,1,1,1,1], %w[3 4 3 4 1 0 0 1]]
    ].each do |values,expected|
      r = machine.answer('fn'=>'九事余缺','values'=>values,'mode'=>'both')
      abort "九事余缺 #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['alt']==expected
    end
    r = machine.answer('fn'=>'九事余缺','values'=>[169,4,1,2,3],'mode'=>'alt')
    abort "九事余缺 错尺 #{r}" unless r[:status]=='stopped' && r[:output].include?('不能整量两边之较')
    puts '过  九事余缺，两答一停'
  end

  def self.check_lianhuan(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['六九连环',[3,4,1],'both',%w[94 1 248 1]],
      ['六九连环',[3,4,2],'both',%w[101 4 169 4]],
      ['六九连环',[3000000000,4000000000,1000000000],'alt',%w[94 1 248 1]],
      ['九事三商',[3,4,1,2,2,2],'both',%w[14 4 2 0 0 0 0 0]],
      ['九事三商',[3,4,1,2,3,2],'both',%w[14 4 2 0 1 0 0 0]],
      ['九事三商',[2,3,16,1,16,1],'both',%w[-247 3 1 0 0 0 0 0]],
      ['九事还田',[169,4,1,2],'both',%w[3 2 2 1]],
      ['九事还田',[313,16,1,1],'both',%w[1 2 3 2]],
      ['六事还田',[94,1,1,1],'both',%w[3 1 4 1]],
      ['六事还田',[38,7,1,1],'both',%w[1 7 8 7]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result]['alt']==expected
    end
    [
      ['六九连环',[4,4,1],'base','长须大于平'],
      ['九事三商',[3,4,0,2,2,2],'alt','给数和母须正'],
      ['九事还田',[321,1,1,1],'alt','无正有理边'],
      ['九事还田',[249,1,1,1],'base','无正有理边'],
      ['九事还田',[497,2,1,1],'alt','换尺后母非四次幂'],
      ['六事还田',[2,1,1,1],'alt','和须大于较']
    ].each do |name,values,mode,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  六九连环、九事三商、六事还田、九事还田，十答六停'
  end

  def self.check_xianfen(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['茭草还方',[1485],'both',%w[54 0 55 109 0]],
      ['茭草还方',[9223372036854775807],'alt',%w[4294967295 2147483647 2147483649 8589934591 17179869176]],
      ['弦份余缺',[3],'both',%w[6 6 1 14 21]],
      ['弦份余缺',[1000000000000],'alt',%w[2449489742782 1660994578847 788495163936 4898979485566 3489997659645]],
      ['弦份相生',[980],'both',%w[1 5 10 49 99 485 980 4801]],
      ['黄率取份',[27,11],'both',%w[99 1]],
      ['黄率取份',[3000000000,1000000000],'alt',%w[1 1]],
      ['变通求边',[1,2,5],'both',%w[4 1 48 5 52 5]],
      ['变通求边',[1,980,1],'both',%w[6762 1 213689 20 252889 20]],
      ['变通求边',[2,5,2],'both',%w[15 2 10 1 25 2]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result]['alt']==expected
    end
    [
      ['茭草还方',[0],'alt','给积须正'],
      ['弦份余缺',[1000000000000],'base','相乘越界'],
      ['弦份相生',[0],'base','上限须正'],
      ['黄率取份',[12,5],'alt','首句不能定正尺'],
      ['变通求边',[1,4,2],'alt','句无正有理根'],
      ['变通求边',[3,1,1],'base','只取一、二问']
    ].each do |name,values,mode,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  茭草还方、弦份余缺与相生、黄率取份、变通求边，十答六停'
  end

  def self.check_xiaoping(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['分实从方',[1,1,15,4],'both',%w[1 4 0]],
      ['分实从方',[1,2,1,2],'both',%w[1 2 0]],
      ['分实从方',[1,1,1,2],'both',%w[1 2 2]],
      ['分实从方',[5,8,3,4],'both',%w[1 2 0]],
      ['分实从方',[4000000001,4000000000,1,4000000000],'alt',%w[1 1 0]],
      ['小平还田',[9,1],'both',%w[3 6 1 2 8 1]],
      ['小平还田',[89,49],'both',%w[1 7 1 7 8 1]],
      ['小平还田',[217,25],'both',%w[3 5 3 5 36 5]],
      ['小平还田',[16,1],'both',%w[4 8 1 2 21 2]],
      ['小平还田',[9000000000000000000,1],'alt',%w[3000000000 6000000000 1 2 15000000001 2]],
      ['平幂加较',[8,1],'both',%w[1 7 89 49 3 6 9 1]],
      ['平幂加较',[72,10],'both',%w[3 5 217 25]],
      ['平幂加较',[21,2],'both',%w[4 8 16 1]],
      ['平幂加较',[275,4],'both',%w[16 64 2053 8]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result]['alt']==expected
    end
    [
      ['分实从方',[1,0,1,1],'alt','实母须正'],
      ['分实从方',[4000000001,4000000000,1,4000000000],'base','相乘越界'],
      ['小平还田',[8,1],'base','从方未尽'],
      ['小平还田',[10,1],'alt','首数整而非平方'],
      ['小平还田',[76,9],'alt','长非整步'],
      ['小平还田',[9000000000000000000,1],'base','相乘越界'],
      ['平幂加较',[7,2],'alt','次句无合题整田'],
      ['平幂加较',[2001,2],'base','次数至多一千']
    ].each do |name,values,mode,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  分实从方、小平还田、平幂加较，十四答八停'
  end

  def self.check_zaikai(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['再开如法',[256,4],%w[16 0 4 0 0 1 0]],
      ['再开如法',[257,4],%w[16 1 4 0 1 1 0]],
      ['再开如法',[289,4],%w[17 0 4 1 33 1 0]],
      ['再开如法',[625,4],%w[25 0 5 0 0 1 1]],
      ['较分求率',['大',1,2],%w[2 1]],
      ['较分求率',['小',1,2],%w[3 2]],
      ['较分求率',['大',7,8],%w[8 1]],
      ['较分求率',['小',7,8],%w[15 8]],
      ['四根还田',[18,3,2,1],%w[4 1 64 1]],
      ['四根还田',[19,3,8,1],%w[4 1 64 1]],
      ['四根还田',[18,1,75,32],%w[9 4 455625 16384]],
      ['四根还田',[19,1,6750,1280],%w[9 4 455625 16384]],
      ['四根还田',[19,20,729,128],%w[81 4 531441 16384]],
      ['四根还田',[18,120,11,1],%w[121 1 1771561 1]]
    ].each do |name,values,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'both')
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    [['再开如法',[256,0],'法须正'],['较分求率',['大',1,1],'不能尽占'],
     ['四根还田',[18,3,3,2],'率母不能'],['四根还田',[19,3,15,8],'率母不能'],
     ['四根还田',[18,1,77,32],'率子无合题正根'],['四根还田',[19,12,343,128],'长须大于平']].each do |name,values,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'alt')
      abort "#{name} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  再开如法、较分求率、四根还田，十四答六停'
  end

  def self.check_guibian(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['和较归边',[0,0,2,1],'both',%w[3 1]],
      ['和较归边',[120,-24,-48,-64],'both',%w[8 -8]],
      ['和较归边',[0,-429,208,-99],'both',%w[109 -122]],
      ['和较归边',[9223372036854775807,0,1,-1],'alt',%w[9223372036854775807 2]],
      ['两积取份',[3,5],'both',%w[5 0 3 0 8]],
      ['两积取份',[6,10],'both',%w[21 14 6 10 16]],
      ['两积取份',[27,45],'both',%w[455 0 32 0 72]],
      ['两积取份',[999999999,1000000000],'alt',%w[499999999249999999 1249999999 499999999 1500000000 1999999999]],
      ['直田分取',['少二长',4704,[3,4,1,4,1,2,2,3],7,3],'both',%w[56 84]],
      ['左右逢元',[16,[1]],'both',%w[3 4 7 1]],
      ['左右逢元',[17,[455,32]],'both',%w[27 45]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [['和较归边',[9223372036854775807,0,1,0],'相并越界'],['两积取份',[3,3],'长须大于平']].each do |name,values,reason|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'alt')
      abort "#{name} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  和较归边、两积取份、直田分取与左右逢元，十一答两停'
  end

  def self.check_jucha(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['句差求股弦',[3,1],'both',%w[4 1 5 1]],
      ['句差求股弦',[4,1],'both',%w[15 2 17 2]],
      ['句差求股弦',[8,3],'both',%w[55 6 73 6]],
      ['句差求股弦',[6000000000000000000,3000000000000000000],'alt',%w[4500000000000000000 1 7500000000000000000 1]],
      ['股弦',['倚木',3000000001,2000000001],'alt',%w[6500000005000000001 2000000001]],
      ['左右逢元',[14,[3,3]],'both',%w[9 16]],
      ['左右逢元',[15,[8,1]],'both',%w[9 16]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    r = machine.answer('fn'=>'句差求股弦','values'=>[2,2],'mode'=>'alt')
    abort '句差等长须停' unless r[:status]=='stopped' && r[:output].include?('不能成正股')
    puts '过  句差求股弦、倚木与左右逢元，七答一停'
  end

  def self.check_quxiao(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    entry = catalog.find { |i| i[:fn]=='长平取小' }
    abort '长平取小分篇或出处有异' unless entry && entry[:alt] && entry[:entry]=='启蒙/长平取小.dao' && entry[:book].include?('算学启蒙')
    [
      ['长平取小',['小平',3,6],'both',%w[1 2]],
      ['长平取小',['小长',3,6],'both',%w[2 1]],
      ['长平取小',['小和',3,6],'both',%w[5 2]],
      ['长平取小',['小较',3,6],'both',%w[3 2]],
      ['长平取小',['小积',3,6],'both',%w[1 1]],
      ['长平取小',['小和',2000000000,4000000000],'alt',%w[5 2]],
      ['长平取小',['小较',1000000001,3100000000],'alt',%w[8609999997999999999 3100000003100000000]],
      ['直田两商',['两商并',8000000000000000000,5,2],'alt',%w[2000000000 4000000000 1 2 2 1]],
      ['直田两商',['两商减',10002200057,3200352,10002200057],'alt',%w[100003 100019 100003 100019 100019 100003]],
      ['连枝同体',[-4000000001,-1,4000000000],'alt',%w[4000000001 4000000000]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    puts '过  长平取小、直田两商、连枝异号，十笔'
  end

  def self.check_dinghe(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['定和留余',[59,17],'both',%w[4 13 7 1]],
      ['定和留余',[60,17],'both',%w[5 12 0 6]],
      ['定和留余',[61,17],'both',%w[5 12 1 5]],
      ['定和留余',[72,17],'both',%w[8 9 0 0]],
      ['定和留余',[1,17],'both',%w[0 17 1 15]],
      ['定和留余',[9000000000000000001,6100000000],'alt',%w[2500000000 3600000000 1 1099999998]],
      ['直田和较',['和求平',9999999999,10000000000],'alt',%w[1 9999999999 10000000000 9999999998]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort '未按益召分篇' unless r[:code].include?("术/启蒙/#{name}.dao")
    end
    [
      ['定和留余',[73,17],'积过和所容'],
      ['直田和较',['和求平',59,17],'开不尽']
    ].each do |name,values,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>'alt')
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  定和留余与直田和较，七笔两停'
  end

  def self.check_congfang(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['两因从方',[8,6,3],'both',%w[5 1 8]],
      ['两因从方',[5200000000000000000,5200000000000000000,7799999999999999999],'alt',%w[2600000000000000000 1 2600000000000000000]],
      ['折西',[2000000000,2000000000,4000000000],'alt',%w[2472135954 1 8940509884]],
      ['还源余缺',[9,270,1],'both',%w[8 48 53 1]],
      ['还源余缺',[10,4000000004000000000,1],'alt',%w[1999999999 7999999996 4000000000 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    puts '过  两因从方、折西还余与还源余缺，五笔'
  end

  def self.check_duiji(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    shells, gold, form, back = %w[金毬虚实 金毬求重 还源立式 还源求底]
    [shells,gold,form,back].each do |name|
      item = catalog.find { |i| i[:fn]==name }
      abort "#{name} 先约或出处有异" unless item && !!item[:alt]==[gold,back].include?(name) && item[:book].include?('算学启蒙')
    end
    [
      [shells,[360,4],'base',%w[12 1 56 5 972 1 98784 125 22716 125]],
      [gold,[360,4],'both',%w[22716 125]],
      [gold,[30,5],'both',%w[9 16]],
      [gold,[47,1],'both',%w[5817 8000]],
      [gold,[200000003,1],'alt',%w[120000000000000009 8000]],
      [form,[12,29370,1],'base',%w[176220 1 3 2]],
      [form,[13,9,128],'base',%w[1 0 0 8]],
      [back,[8,2970,2],'both',%w[54 1]],
      [back,[9,271,1],'both',%w[54 1]],
      [back,[10,4,1],'both',%w[4 1]],
      [back,[11,680,1],'both',%w[15 1]],
      [back,[12,2109,1],'both',%w[18 1]],
      [back,[13,9,128],'both',%w[1 2]],
      [back,[12,2666668666667000000,1],'alt',%w[2000000 1]]
    ].each do |name,values,mode,expected|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      key = mode=='alt' ? 'alt' : 'base'
      abort "#{name} #{values} 交答有异 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
    end
    [
      [shells,[0,4],'base','外周须正'],
      [gold,[30,0],'alt','单边厚须正'],
      [gold,[30,6],'base','上下厚超过外径'],
      [gold,[30,6],'alt','上下厚超过外径'],
      [gold,[200000003,1],'base','整数乘溢出'],
      [form,[7,36,1],'base','问次限八至十三'],
      [form,[8,1,0],'base','积母须正'],
      [back,[9,1,1],'base','未成正底或正周'],
      [back,[9,1,1],'alt','配不成正整底或整圈'],
      [back,[10,143,1],'base','开不尽'],
      [back,[10,143,1],'alt','配不成正整底或整圈'],
      [back,[11,5,2],'alt','须为整积'],
      [back,[12,2666668666667000000,1],'base','相乘越界'],
      [back,[13,1,1],'base','开不尽'],
      [back,[13,1,1],'alt','开不尽']
    ].each do |name,values,mode,why|
      r = machine.answer('fn'=>name,'values'=>values,'mode'=>mode)
      abort "#{name} #{values} 停因有异 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  金毬虚实与求重、还源立式与求底，十四笔十五停'
  end

  def self.check_piles(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['茭草形段', [5,[9]], '2'],
      ['茭草逐层', [5,[2]], '9'],
      ['茭草立式', [7,[42846,6,5]], %w[-257076 13 18 5]],
      ['茭草逐层', [6,[3,1,2]], '22'],
      ['茭草逐层', [7,[3,1,2]], '14']
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 两路有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    [
      ['茭草形段',[5,[8]],'不能还整底'],
      ['茭草形段',[1,[4500004500001000000]],'相乘越界'],
      ['茭草逐层',[1,[3000000]],'逐层限']
    ].each do |fn,values,why|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'base')
      abort "#{fn} 停因有异" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    v=machine.answer('fn'=>'茭草形段','values'=>[1,[4500004500001000000]],'mode'=>'alt')
    abort '茭草大底未复原' unless v[:ok] && v[:result]['alt']=='3000000'
    puts '过  茭草七问的形段、立式、逐层三入口，另验两束底、两种层价与三百万底'
  end

  def self.check_rows(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      [2,[107,42],%w[12 30 36 6]],
      [2,[86,42],%w[24 18]],
      [5,[62,2,3,3,4],%w[16 18]],
      [6,[281,100000000000000001,4,500000000000000005,7,800000000000000008],%w[28 48]],
      [7,[208,2],%w[32 36]]
    ].each do |q,values,expected|
      r=machine.answer('fn'=>'箭积交参','values'=>[q,values],'mode'=>'both')
      abort "箭积第#{q}问周数有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    row=machine.answer('fn'=>'箭积立式','values'=>[4,[97,5,6]],'mode'=>'both')
    # 同乘三不改根，机读仍应如实报告两行印文不同。
    abort '箭积第四问同约三不合' unless row[:status]=='different' && !row[:ok] && row[:same]==false &&
      row[:result]=={'base'=>%w[-114000 1320 219],'alt'=>%w[-38000 440 73]}
    [[2,[85,42]],[7,[208,0]],[7,[11,4]],
     [3,[9223372034853777405]],[6,[281,1,70000000000000001,20000000000000002,70000000000000001,7]]].each do |q,values|
      r=machine.answer('fn'=>'箭积交参','values'=>[q,values],'mode'=>'alt')
      abort '箭积应拒无整排' unless r[:status]=='stopped' && r[:output].include?('无合题的整排')
    end
    big=[1,[4000000005000000002,2000000000]]
    a=machine.answer('fn'=>'箭积交参','values'=>big)
    b=machine.answer('fn'=>'箭积交参','values'=>big,'mode'=>'alt')
    abort '箭积通法与先约界限有异' unless a[:status]=='stopped' && a[:output].include?('相乘越界') &&
      b[:ok] && b[:result]['alt']==%w[4000000000 6000000000]
    [
      [3,[9223372034853777408],%w[21040956672 21040956672]],
      [6,[281,1,70000000000000001,20000000000000002,70000000000000001,8],%w[28 48]]
    ].each do |q,values,expected|
      r=machine.answer('fn'=>'箭积交参','values'=>[q,values],'mode'=>'alt')
      abort "箭积第#{q}问先约有异 #{r[:output]}" unless r[:ok] && r[:result]['alt']==expected
    end
    puts '过  箭积同和两解、重根、无解、同约三、第二圈、同周验差与两率先约'
  end

  def self.check_qifen(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    f='齐分入行'
    wide=[9,16,27,64,9,4]
    [
      [[1,3,5,8,1,2],87,'both',%w[8 15 12 2088]],
      [[0,5,1,-2],-3,'both',%w[0 -1 -6]],
      [[2,3,4,3],-4000000000000000000,'alt',%w[1 2 -6000000000000000000]],
      [wide,984377250000000000,'alt',%w[4 3 16 7000016000000000000]],
      [[3,12,1500,1200],1124188,'alt',%w[1 5 4496752]]
    ].each do |cols,rhs,mode,expected|
      r=machine.answer('fn'=>f,'values'=>[cols,rhs],'mode'=>mode)
      key=mode=='both' ? 'base' : 'alt'
      abort "齐分入行 #{cols} 算出 #{r}" unless r[:ok] && (mode!='both' || r[:same]) && r[:result][key]==expected
      abort "齐分入行未直召" unless r[:code].include?("术/玉鉴/齐分入行.dao")
    end
    [
      [wide,984377250000000000,'base','相乘越界'],
      [[2,3,4,3],4000000000000000001,'alt','相乘越界'],
      [[1,0,2,3],8,'alt','母为零'],
      [[1,2,1,3,1,4,1,5,1,6],3,'alt','超出本问范围'],
      [[1,2,1],3,'alt','子母不成对']
    ].each do |cols,rhs,mode,why|
      r=machine.answer('fn'=>f,'values'=>[cols,rhs],'mode'=>mode)
      abort "齐分入行 #{cols} 未按因停下 #{r}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  齐分入行，五笔带号通实与五笔停因'
  end

  def self.check_system(lu)
    check_qifen(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    grain=[28,32,37,3408,87,110,8]
    [
      ['方程正负',[2,grain],%w[16 72 18 64 24 46],'both'],
      ['正负立式',[2,grain,2],%w[768 -12],'base'],
      ['正负立式',[2,grain,2],%w[64 -1],'alt'],
      ['方程正负',[7,[520,152,110,56]],%w[24 70 74],'both'],
      ['正负立式',[8,[2,-2,2,-2,1,1],4],%w[-348 29 14 5],'both']
    ].each do |fn,values,expected,mode|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      names=mode=='both' ? %w[base alt] : [mode]
      abort "#{fn} 入行或还题有异 #{r[:output]}" unless r[:ok] && names.all?{|n|r[:result][n]==expected}
    end
    r=machine.answer('fn'=>'方程正负','values'=>[2,[28,32,37,3409,87,110,8]],'mode'=>'alt')
    abort "未拒差一文 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('原条件不合')
    puts '过  方程正负，齐分入行、斗价与共钱、四和较、四形末列'
  end

  def self.check_triple(lu)
    machine = Machine.new(lu)
    [
      ['三才变通',[1,[10]],%w[265 2]],
      ['三才立式',[2,[1]],%w[-144 780 -892 69]],
      ['三才变通',[3,[8]],%w[152 1]],
      ['三才变通',[4,[1,2,2]],%w[169 4]],
      ['三才变通',[5,[1,2]],%w[69 1 220 27]],
      ['三才变通',[7,[1,1,1]],%w[3 2]],
      ['三才变通',[7,[1,2,2]],%w[24 1 25 54]],
      ['三才立式',[7,[1,2,1]],%w[-3 12 -26 26 -8]],
      ['三才变通',[10,[6,14]],%w[5625 1 625 186624]],
      ['三才变通',[11,[2,14]],%w[4 1]],
      ['三才立式',[11,[1,3]],%w[3560 760 -7698 -1134 6522 720 -2829 -233 670 36 -82 -2 4]]
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 问 #{values.first} 有异 #{r[:output]}" unless r[:ok] && r[:same] &&
        r[:result]['base']==expected && r[:result]['alt']==expected
    end
    %w[base alt].each do |mode|
      r=machine.answer('fn'=>'三才变通','values'=>[7,[1,2,1]],'mode'=>mode)
      abort "七问选择字本无幂不应暗换夹行 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('七问按字本无幂读无正有理边')
    end
    puts '过  三才变通，字本与夹行、换数双根、十二次式'
  end

  def self.check_meeting(lu)
    machine = Machine.new(lu)
    [
      ['四象朝元',[1,[8,2,4,4,4,2]],%w[12 6 8 10 0]],
      ['四象朝元',[2,[3,16,1,4]],%w[60 6 8 10 0]],
      ['四象朝元',[2,[6,16,4,16]],%w[30 3 4 5 0]],
      ['四象朝元',[3,[2,2,2]],%w[24 6 8 10 0]],
      ['四象朝元',[3,[8,8,2]],%w[96 24 32 40 0]],
      ['四象朝元',[4,[4,2,2]],%w[40 6 8 10 0]],
      ['四象朝元',[5,[2,2]],%w[5 6 8 10 3]],
      ['四象朝元',[5,[64,2]],%w[16 192 256 320 0]],
      ['四象朝元',[6,[4,1,4,27,1,2]],%w[4 48 64 80 0]],
      ['四象立式',[4,[4,1,1]],%w[23 -73 4]],
      ['四象立式',[6,[3,1,1,2,1,1]],%w[1152 -768 -640 1792 -384 -9008 19112 -8799 -8795 12637 2030 -19168 22292 -11112 2006]]
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 问 #{values.first} 有异 #{r[:output]}" unless r[:ok] && r[:same] &&
        r[:result]['base']==expected && r[:result]['alt']==expected
    end
    %w[base alt].each do |mode|
      r=machine.answer('fn'=>'四象朝元','values'=>[5,[1,1]],'mode'=>mode)
      abort "五问不应暗换幂的范围 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('单取股幂不能成正整边')
    end
    puts '过  四象朝元，六问换数、读法、余积与十四次式'
  end

  def self.check_sides(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      ['左右逢元',[1,[6,4,1]],%w[3 4 5]],
      ['左右逢元',[1,[48,90,4]],%w[8 15 17]],
      ['左右逢元',[1,[240,63,4]],%w[20 21 29]],
      ['左右逢元',[2,[16,34]],%w[8 15 17]],
      ['左右逢元',[3,[46,3]],%w[3 4]],
      ['左右逢元',[3,[966,63]],%w[3 4]],
      ['左右逢元',[4,[1]],%w[3 4]],
      ['左右逢元',[5,[24]],%w[80 4 20]],
      ['左右逢元',[5,[549]],%w[810 9 90]],
      ['左右逢元',[6,[15,1]],%w[4 6]],
      ['左右逢元',[8,[38,36]],%w[1 18 4 6]],
      ['左右逢元',[9,[28,11,18]],%w[4 8]],
      ['左右逢元',[16,[2]],%w[5 6 11 1]],
      ['左右立式',[17,[5,3],2],%w[5 -76 55 2 8 -2]],
      ['左右逢元',[18,[8,3]],%w[9 729]],
      ['左右逢元',[19,[8,27]],%w[9 729]],
      ['左右逢元',[20,[25,13]],%w[5 10]],
      ['左右逢元',[21,[1]],%w[3 4 5]],
      ['左右立式',[20,[9,8],1],%w[-50688 1728 17152 -1776 -1208 491 -170 -53 27 2 -1],%w[792 -27 -70 21 -11 -2 1]],
      ['左右立式',[21,[1],1],%w[-6 14 110 -620 1520 -2446 2747 -1932 671 22 -60 8],%w[6 22 -50 104 -120 78 -7 -6 1]]
    ].each do |fn,values,base,alt|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      # 立式若已去因子，两路的列宽与系数确有不同，保留机读的 different。
      state = alt ? (!r[:ok] && r[:status]=='different' && r[:same]==false) :
        (r[:ok] && r[:status]=='ok' && r[:same]==true)
      abort "#{fn} 问 #{values.first} 有异 #{r[:output]}" unless state &&
        r[:result]['base']==base && r[:result]['alt']==(alt || base)
    end
    %w[base alt].each do |mode|
      r=machine.answer('fn'=>'左右逢元','values'=>[5,[780]],'mode'=>mode)
      abort "五问直积越界未分报 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('有合题整田，直积超出本问天元范围')
      r=machine.answer('fn'=>'左右逢元','values'=>[20,[10,8]],'mode'=>mode)
      abort "二十问不应接受空因子根 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('界内无合题正整解')
    end
    puts '过  左右逢元，换数、两列、同题异次与空因子根'
  end

  def self.check_paired(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      ['两仪合辙',[11,30,17],%w[144 5],'both'],
      ['两仪合辙',[10,120,32],%w[144 12],'both'],
      ['两仪合辙',[11,120,32],%w[400 12],'both'],
      ['两仪合辙',[12,120,32],%w[544 20],'both'],
      ['两仪合辙',[5,210,47],%w[23 12],'both'],
      ['两仪合辙',[5,120,32],%w[8 12],'both'],
      ['两仪合辙',[5,3,5],%w[1 2],'both'],
      ['两仪合辙',[5,210,41],%w[1 20],'both'],
      ['两仪十二答',[30,17],%w[18 25 30 20 7 8 1 4 6 25 144 169],'both'],
      ['两仪立式',[4,30,17],%w[-14400 0 436 0 -1],'both'],
      ['两仪立式',[12,30,17],%w[2873 -17],'both'],
      ['两仪立式',[2,750000000,85000],%w[2250000000000000000 463250000000000 1775000000 -170000 1],'alt'],
      ['两仪合辙',[2,3000000000,170000],%w[250000 120000],'alt']
    ].each do |fn,values,expected,mode|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      names=mode=='both' ? %w[base alt] : [mode]
      abort "#{fn} 天地配合有异 #{r[:output]}" unless r[:ok] && names.all?{|n|r[:result][n]==expected}
    end
    r=machine.answer('fn'=>'两仪立式','values'=>[2,750000000,85000],'mode'=>'base')
    abort "两仪原列应报乘积越界 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('相乘越界')
    puts '过  两仪合辙，两元分取、明积两组、十二答、空位与无隅、先消大数'
  end

  def self.check_varied(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      ['杂范类会',[4,[9850,5690,13,124,30]],%w[5625 3380 93 620 4225]],
      ['杂范立式',[3,[12000,4,7,740,9],2],%w[-432000 -740 63]],
      ['杂范类会',[7,[5,74]],%w[14882 173 14982 173]],
      ['弧田补积',[60,10,157,50],%w[350 1 63 1 413 1]],
      ['弧田补积',[28,7,22,7],%w[245 2 14 1 273 2]]
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 还题有异 #{r[:output]}" unless r[:ok] && %w[base alt].all?{|n|r[:result][n]==expected}
    end
    r=machine.answer('fn'=>'杂范类会','values'=>[10,[55,40,1]],'mode'=>'alt')
    abort "四群漏判两解 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('四群有两解')
    puts '过  杂范类会，借钱换日、珠价次列、两种斜幂、弧田补积、四群两解'
  end

  def self.check_lock(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      ['八角田',[28],%w[16 1],'both'],
      ['八角田积',[22],%w[116160 49],'both'],
      ['八角田',[210000000],%w[900000000000000 1],'alt'],
      ['锁套吞容',[9,[194880,49,17]],%w[36 22],'both'],
      ['锁套立式',[10,[24,18],2],%w[81 -30 1],'both'],
      ['锁套吞容',[19,[48,6]],%w[82971 97],'both'],
      ['三池校积',[42],%w[5672 291 8042896 9409 82971 97],'base']
    ].each do |fn,values,expected,mode|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      names=mode=='both' ? %w[base alt] : [mode]
      abort "#{fn} 田池还积有异 #{r[:output]}" unless r[:ok] && names.all?{|n|r[:result][n]==expected}
    end
    [['八角田',[0],'面阔须正'],['锁套吞容',[1,[72,3]],'原题不合']].each do |fn,v,why|
      r=machine.answer('fn'=>fn,'values'=>v,'mode'=>'alt')
      abort "#{fn} 未拒错量 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  启蒙八角田入锁套，验环宽、双弧后列、三池命分与校积'
  end


  def self.check_fruit(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    [
      ['合垛三位',[7],%w[15 8 7],'base'],
      ['合垛求底',[685,7],%w[5 12],'both'],
      ['合垛立式',[111,-1],%w[-666 3 0 3],'base'],
      ['合垛立式',[111,-1],%w[-222 1 0 1],'alt'],
      ['果垛叠藏',[14,[111,-1]],%w[6 5],'both'],
      ['果垛叠藏',[15,[20,15]],%w[7 8],'both'],
      ['果垛叠藏',[13,[590,446,204]],%w[3 4 8],'both'],
      ['果垛立式',[13,[590,446,204],3],%w[-3900 1 3 2],'both'],
      ['果垛叠藏',[14,[7812506250001250000,0]],%w[2500000 2500000],'alt']
    ].each do |fn,values,expected,mode|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      names=mode=='both' ? %w[base alt] : [mode]
      abort "#{fn} 两垛或分层有异 #{r[:output]}" unless r[:ok] && names.all?{|n|r[:result][n]==expected}
    end
    [['合垛求底',[112,-1],'无合题的两正整底'],['果垛叠藏',[5,[458]],'无合题'],
     ['果垛叠藏',[20,[65]],'无合题'],['果垛立式',[13,[590,446,204],4],'各三列']].each do |fn,v,why|
      r=machine.answer('fn'=>fn,'values'=>v,'mode'=>'alt')
      abort "#{fn} 未拒错量 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  启蒙末问张三位，果垛底差换号、底和移元、分层、旁校、拒平方伪根及大数先约'
  end

  def self.check_days(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['如像招数', [1,[64,7,3,1864,40392]], '16'],
      ['如像求日', [3,[12,6,4905],'人数'], '15'],
      ['如像求日', [3,[12,6,4,93120],'支用'], '15'],
      ['如像还原', [5,[3,1,250,15]], %w[23400 23462000]],
      ['如像招数', [4,[3,2,2,5,679,44296]], '7']
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>'both')
      abort "#{fn} 日账有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    row=machine.answer('fn'=>'如像立式','values'=>[4,[5,1,3,3,447732],'支用'],'mode'=>'both')
    abort '第四问支米列有异' unless row[:status]=='different' && !row[:ok] && row[:same]==false &&
      row[:result]['base']==%w[-53674920 73386 36735 7950 705 24] &&
      row[:result]['alt']==%w[-17891640 24462 12245 2650 235 8]
    %w[base alt].each do |mode|
      bad=machine.answer('fn'=>'如像招数','values'=>[1,[64,7,3,1864,46512]],'mode'=>mode)
      abort '十六日人数与十七日支用混收' unless bad[:status]=='stopped' && bad[:output].include?('两账日数不同')
    end
    puts '过  如像招数两账、第三问每人日、第四问同约、第五问还原和两账异日'
  end

  def self.check_rods(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['一气立式',[240,25,3],%w[0 0 15625 -625 -25 1]],
      ['一气立式',[240,25,4],%w[-300000 0 15625 -625 -25 1]],
      ['化元立式',[14,2,5],%w[0 0 0 1 0 28 2 0 -28 -1 0 0]],
      ['化元立式',[14,2,9],%w[-1344 -272 20 1]],
      ['化元按草',[3,24],%w[80 84 116 48]],
      ['化元带率',[105,10,72,24],%w[8 15 17 6]],
      ['化元带率',[4200000000000000000,400000000000000000,6000000000000000000,2000000000000000000],%w[8 15 17 6]],
      ['运元立式',[2,2,15],%w[-80 -68 -20 2 68 20 -2 0]],
      ['运元立式',[2,2,19],%w[-3328 1920 704 -480 32]],
      ['运元按草',[6,3],%w[8 15 17 6]],
      ['三才运元',[10000,100],%w[300 400 500 200]]
    ].each do |fn,v,expected|
      mode=fn=='一气立式' ? 'both' : 'base'
      r=machine.answer('fn'=>fn,'values'=>v,'mode'=>mode)
      keys=mode=='both' ? %w[base alt] : [mode]
      abort "#{fn} #{v} 有异 #{r[:output]}" unless r[:ok] && keys.all?{|key| r[:result][key]==expected}
    end
    [
      ['一气立式',[24,9,2],'式次只取三或四'],
      ['化元立式',[1,1,4],'式次从五起'],
      ['化元立式',[1,1,10],'式次到九止'],
      ['化元按草',[2,1],'无合题整股'],
      ['化元按草',[7,1],'还原两元有余'],
      ['化元带率',[1,0,1,1],'较较母须正'],
      ['化元带率',[1,1,1,-1],'较和母须正'],
      ['化元带率',[1,2,1,2],'还原步数有余'],
      ['运元立式',[1,1,9],'式次从十起'],
      ['运元立式',[1,1,20],'式次到十九止'],
      ['运元按草',[3,1],'弦有余'],
      ['运元按草',[2,1],'句长于股'],
      ['运元按草',[10000,100],'相乘越界']
    ].each do |fn,v,reason|
      r=machine.answer('fn'=>fn,'values'=>v)
      abort "#{fn} #{v} 未停在#{reason} #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    big={'fn'=>'一气立式','values'=>[1,50000,3]}
    a=machine.answer(big)
    b=machine.answer(big.merge('mode'=>'alt'))
    abort '一气三母通乘与先约界限有异' unless a[:status]=='stopped' && a[:output].include?('相乘越界') &&
      b[:ok] && b[:result]['alt']==%w[0 0 125000000000000 -2500000000 -50000 1]
    puts '过  卷首三母先约、带率还尺、三才易位、按草反求、错式次及有余与越界'
  end

  def self.check_four(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    [
      ['会元立式',[1,1,20],%w[0 -1 2 -1 0 0 0 0 0 0]],
      ['会元立式',[4,2,24],%w[0 -8 -2 112 12 0 -16 -1 0 2 0 0]],
      ['会元立式',[4,2,26],%w[1176 6 -4 0 8 0]],
      ['会元立式',[2,9,29],%w[-1372 -63 4]],
      ['会元按草',[1,1],%w[3 4 5 2 14]],
      ['会元按草',[2,9],%w[6 8 10 4 28]],
      ['会元按草',[6,10],%w[9 12 15 6 42]],
      ['四象会元',[60000000,479999993],%w[180000000 240000000 300000000 120000000 840000000]]
    ].each do |fn,v,expected|
      r=machine.answer('fn'=>fn,'values'=>v)
      abort "#{fn} #{v} 有异 #{r[:output]}" unless r[:ok] && r[:result]['base']==expected
    end
    [
      ['会元立式',[1,1,19],'式次从二十起'],
      ['会元立式',[1,1,30],'式次到二十九止'],
      ['会元立式',[0,1,20],'首率须正'],
      ['会元按草',[1,0],'次率须正'],
      ['会元按草',[2,1],'开方有余'],
      ['会元按草',[42,1],'开数有余'],
      ['会元按草',[5,6],'开数折半有余'],
      ['会元按草',[60000000,479999993],'相乘越界']
    ].each do |fn,v,reason|
      r=machine.answer('fn'=>fn,'values'=>v)
      abort "#{fn} #{v} 未停在#{reason} #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(reason)
    end
    puts '过  四象会元改率立式、求开数、整步还边、三处留余与巧算边界，共 16 笔'
  end

  def self.check_mixed(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    ask = ->(q,t,mode) { machine.answer('fn'=>'混积问元','values'=>[q,t],'mode'=>mode) }
    [
      [2,[7999989599998000000],%w[2000000]],
      [4,[8000060000044000000,9,4],%w[2000004 2000000 2000013]],
      [5,[9000000025500000000],%w[3000000008 6000000017]]
    ].each do |q,t,expected|
      a = ask.call(q,t,'base')
      abort "混积#{q} 原列应越界 #{a[:output]}" unless a[:status]=='stopped' && a[:output].include?('相乘越界')
      b = ask.call(q,t,'alt')
      abort "混积#{q} 折半有异 #{b[:output]}" unless b[:ok] && b[:result]['alt']==expected
      [-1,1].each do |d|
        r = ask.call(q,[t.first+d,*t.drop(1)],'alt')
        abort "混积#{q} 邻数未拒 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
      end
    end
    # 田积恰为 2^63，减阔差才放得下。取回原形时也不能先还成整积。
    edge = ask.call(4,[9223372036854775806,4611686018427387901,2],'alt')
    abort "梯田还积越界 #{edge[:output]}" unless edge[:ok] && edge[:result]['alt']==%w[3 1 4611686018427387904]
    top = 9223372036854775807
    r = ask.call(4,[top,top,top],'alt')
    abort "梯田两差应先拦 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
    # 小阔二、大阔三、长五，田积 25/2。两差各一而小阔一时，给数 7/2 的两邻都不能冒充整解。
    half = ask.call(4,[23,2,1],'both')
    abort "梯田失半步 #{half[:output]}" unless half[:ok] && half[:same] && half[:result]['alt']==%w[3 2 5]
    [3,4].each do |n|
      r = ask.call(4,[n,1,1],'alt')
      abort "梯田不应取整 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
    end
    puts '过  混积二、四、五问原列越界、折半还形、邻数不合、梯田两端和半步，共 17 笔'
  end

  def self.check_mixed_lengths(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    ask = ->(q,t,mode) { machine.answer('fn'=>'混积问元','values'=>[q,t],'mode'=>mode) }
    # 种金第一笔须分倍求商余，第二笔内高为零。宛田分别取升段、降段。
    [
      [10,[16004008000000001,4000004000000,4000001],%w[4000000000001]],
      [10,[7680000002400000000,4000000000,3200000000],%w[2400000000]],
      [11,[7289352018000000000],%w[60000]],
      [12,[8670000010199999997,1700000010],%w[9 2890000003400000001]],
      [12,[3074457345618258604,9223372036854775805],%w[9223372036854775803 4]]
    ].each do |q,t,expected|
      a = ask.call(q,t,'base')
      abort "混积#{q} 原列应越界 #{a[:output]}" unless a[:status]=='stopped' && a[:output].include?('相乘越界')
      b = ask.call(q,t,'alt')
      abort "混积#{q} 较量有异 #{b[:output]}" unless b[:ok] && b[:result]['alt']==expected
      [-1,1].each do |d|
        r = ask.call(q,[t.first+d,*t.drop(1)],'alt')
        abort "混积#{q} 邻数未拒 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
      end
    end
    [[10,[189,17,10]],[12,[132,32]],[13,[212305,1]]].each do |q,t|
      r = ask.call(q,t,'alt')
      abort "混积#{q} 不合题形 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
    end
    puts '过  种金、圆、上周五组大数及邻数，异侧、错和、下周过峰各一，共 23 笔'
  end

  def self.check_mixed_arcs(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    ask = ->(q,t,mode) { machine.answer('fn'=>'混积问元','values'=>[q,t],'mode'=>mode) }
    # 两笔矢等于弦率，另两笔先消去半周差。原列只倍给数便越界。
    [
      [15,[8640000001200000000,2400000000],%w[2400000000 5760000000000000000]],
      [15,[7935000008050000002,2300000001],%w[2300000001 5290000004600000001]],
      [16,[5695307437500000000,1,3374999999999],%w[2250000 1687500000000 5062499999999]],
      [16,[7999996000000000000,3999999999996,2],%w[2000000 2 4]]
    ].each do |q,t,expected|
      a = ask.call(q,t,'base')
      abort "混积#{q} 原列应越界 #{a[:output]}" unless a[:status]=='stopped' && a[:output].include?('相乘越界')
      b = ask.call(q,t,'alt')
      abort "混积#{q} 较量有异 #{b[:output]}" unless b[:ok] && b[:result]['alt']==expected
      [-1,1].each do |d|
        r = ask.call(q,[t.first+d,*t.drop(1)],'alt')
        abort "混积#{q} 邻数未拒 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
      end
    end
    # 矢五弦二十应得 165/2，径三内六外七应得 279/2，邻整皆不可交。
    [[15,[82,4]],[15,[83,4]],[16,[139,2,1]],[16,[140,2,1]]].each do |q,t|
      r = ask.call(q,t,'alt')
      abort "混积#{q} 半数错收 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?('没有合题的正整步解')
    end
    puts '过  弧田、车辋四组大数及邻数，半数两旁各二，共 20 笔'
  end

  def self.check_silks(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    ask = ->(q,t,mode) { machine.answer('fn'=>'端匹互隐','values'=>[q,t],'mode'=>mode) }
    [
      [1,[4000000001,8000000001,4000000000],%w[4000000000 1 4000000001 4000000000 4000000001 1 1 1]],
      [3,[400000000,800020000],%w[20000 1 20000 1]],
      [8,[999999998400000000,1,65000],%w[625000000 1 1600000000 1]],
      [9,[8000000002,8000000004000000000,4000000001],%w[4000000000 1 2000000001 1 4000000002 1 2000000000 1 4000000002 1 2000000000 1 4000000000 1 2000000001 1]],
      [9,[8000000001,8000000001,4],%w[8000000001 2 2 1 8000000001 2 2 1]]
    ].each do |q,t,want|
      old=ask.call(q,t,'base')
      why=[3,8].include?(q) ? '整候超过' : '相乘越界'
      abort "端匹#{q} 原路停处有异 #{old[:output]}" unless old[:status]=='stopped' && old[:output].include?(why)
      new_result=ask.call(q,t,'alt')
      abort "端匹#{q} 先约有异 #{new_result[:output]}" unless new_result[:ok] && new_result[:result]['alt']==want
    end
    [
      [1,[4000000002,8000000001,4000000000],'没有正有理根'],
      [3,[1,268468228],'没有合题的正有理解'],
      [8,[1,1,16386],'没有合题的正有理解'],
      [8,[145474193,9223372036854775807,3037000501],'相乘越界'],
      [9,[7,1,4],'两份之和不能开尽'],
      [9,[8,1,8],'没有正有理根']
    ].each do |q,t,why|
      r=ask.call(q,t,'alt')
      abort "端匹#{q} 先约停处有异 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    puts '过  端匹五笔大数各验两路，另核无解、开不尽与交答越界六笔，共 16 笔'
  end

  def self.check_fields(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    # 东、南求高 24，西、北求高 48。两边各自能开尽，不能据此合成一块田。
    %w[base alt].each do |mode|
      r=machine.answer('fn'=>'拨换截田','values'=>[2,[26,50,14,34,5,7]],'mode'=>mode)
      abort '拨换截田两侧异高仍获放行' unless r[:status]=='stopped' && r[:output].include?('尺寸或积不合原题')
    end
    [
      [1,[50,10,15,4],%w[25 16]],
      [2,[26,25,14,17,5,7],%w[31 12]],
      [9,[174,116,675,2],%w[15 45 1]],
      [13,[210,50,92,12705,10075,4325,2715,2],%w[105 71 65 84 25 89 15 92]],
      [14,[70,25,26,1],%w[24 2]],
      [19,[8,3,4,20,538],%w[6 36 186 5 352 5 14 10]]
    ].each do |q,values,expected|
      r=machine.answer('fn'=>'拨换截田','values'=>[q,values],'mode'=>'both')
      abort "拨换截田第#{q}问有异 #{r[:output]}" unless r[:ok] && r[:same] && r[:result]['base']==expected
    end
    row=machine.answer('fn'=>'截田立式','values'=>[13,[210,50,92,12705,10075,4325,2715,2],2])
    abort '拨换截田未承甲段末广' unless row[:ok] && row[:result]['base']==%w[-50375 710 1]
    missing=machine.answer('fn'=>'截田立式','values'=>[17,[63,180,2,3],2])
    abort '拨换截田错收代验列' unless missing[:status]=='stopped' && missing[:output].include?('次列仅据书代验')
    check_chords(lu)
    puts '过  拨换截田两侧求高、半广、四人承接、锯圆材、车辋及代验边界'
  end

  def self.check_chords(lu)
    require_relative '机读'
    machine = Machine.new(lu)
    eq=machine.answer('fn'=>'截田同径式','values'=>[[63,180,2,3]],'mode'=>'both')
    abort "截田另列有异 #{eq[:output]}" unless eq[:ok] && eq[:same] &&
      eq[:result]['base']==%w[-291600 291600 -93960 6480 963 -123 5]
    big=machine.answer('fn'=>'拨换截田','values'=>[17,[63000000,180000000,2,3000]],'mode'=>'alt')
    abort "截田按径夹矢有异 #{big[:output]}" unless big[:ok] && big[:result]['alt']==%w[3000 18000 6000 24000]
    puts '过  截田十七另立乙矢式、千倍长度夹矢'
  end

  def self.check_machine(lu)
    require_relative '机读'
    require 'stringio'
    machine = Machine.new(lu)
    abort '术篇未列齐。' unless machine.list('约分术')[:items].map { |i| i[:fn] }.sort == %w[约分 等数].sort

    ancient = machine.list('古术')[:items]
    modern = machine.list('今术')[:items]
    abort '分类未分清。' unless ancient.all? { |x| x[:category]=='古术' } &&
      modern.all? { |x| x[:category]=='今术' } && (ancient+modern).size==machine.list(nil)[:items].size &&
      modern.any? { |x| x[:fn]=='挂谷' } && ancient.any? { |x| x[:fn]=='今有' }
    # 按来路与按篇性检索，必须得到同一批入口，每个入口只出现一次。
    by_kind = KINDS.flat_map do |kind|
      group = machine.list(kind)[:items]
      abort "#{kind} 混入别类。" unless group.all? { |i| i[:kind] == kind && !i.key?(:formula) }
      group
    end
    abort '术法合计与古今清单有异。' unless by_kind.sort_by { |i| i[:fn] } == (ancient+modern).sort_by { |i| i[:fn] }
    ancient.group_by { |i| i[:file] }.each do |file, entries|
      heading = File.open(File.join(__dir__,'..','术',file+'.md'), 'r:UTF-8', &:gets)
      abort "#{file} 篇名不合。" unless heading.to_s.chomp == "# #{file}" && entries.all? { |i| file.end_with?(i[:kind]) }
    end
    {'筹乘'=>'筹算乘除法','进退位'=>'进退位法','正负'=>'正负术','天元验式'=>'一气混元术'}.each do |fn,file|
      entry = machine.list(fn)[:items].first
      abort "#{fn} 未归入 #{file}。" unless entry[:file] == file && entry[:kind] == file[-1]
    end
    puts "过  按术、法查篇，#{by_kind.size} 个入口无重无漏"
    modern.group_by { |i| i[:file] }.each do |file, entries|
      item = entries.first
      title = item.fetch(:title)
      heading = File.open(File.join(__dir__,'..','今术',file+'.md'), 'r:UTF-8', &:gets)
      abort "#{file} 术解和术篇双名不合。" unless heading.to_s.chomp == "# #{title}"
      by_file = machine.list(file)[:items]
      abort "#{file} 两名未归同篇。" unless by_file.map { |i| i[:fn] } == entries.map { |i| i[:fn] } &&
        [item.fetch(:purpose), title].all? { |key| machine.list(key)[:items] == by_file }
      puts "过  #{title} 两名同篇，#{entries.size} 益的输入、公式与停算条件一致"
    end
    # 玉鉴两路的对照。整商命中而有余，仍须拒收。
    [
      ['连枝同体',[-2,0,1],'alt','没有正有理根'],
      ['端匹互隐',[7,[3,4,1]],'base','共布不成整匹'],
      ['端匹立式',[6,[2975,3,47],3],'base','本问无此式'],
      ['端匹互隐',[8,[1,1,3]],'alt','没有合题的正有理解'],
      ['廪粟回求',[3,[383,1,12,48]],'alt','没有合题的整尺解'],
      ['廪粟回求',[5,[4768,1,4,5,7,3,3]],'base','方径之差须为偶数'],
      ['廪粟立式',[6,[5484,5,7,20,3,48],7],'base','本问无此式'],
      ['商功回求',[3,[74,3,2,27]],'alt','台斜长未开尽'],
      ['商功回求',[6,[19,12,256]],'alt','尺寸、积或余条件不合'],
      ['商功立式',[4,[2,96,29,1840],2],'base','本问无此式'],
      ['补圆较积',[[74,3,2,27]],'alt','台斜长未开尽'],
      ['商功回求',[1,[4885344,108,42,60,6,6,11,16224,9000000001]],'alt','逐因相乘越界'],
      ['和分索隐',[7,[2,1,1,1,1,1]],'base','无正长平合题'],
      ['和分索隐',[13,[477,1,2,1]],'alt','没有合题的有理余分'],
      ['和分立式',[5,[221,2,257,12],2],'base','本问无此式'],
      ['和分设问',[12,3,1,6,1],'alt','所得题数须正'],
      ['和分设问',[5,4,1,3,1],'base','长不及平'],
      ['堆积还源',[2,8],'alt','不成六边整圈'],
      ['如意混和',[1,[1779479,55264,136543324,13816,1,1,7,9,168,168]],'base','总重不合'],
      ['如意混和',[2,[118721,6,33,1,1]],'alt','没有能排成整圈的正底'],
      ['混和立式',[2,[10589,1,33,1,1],10],'base','本问无此式'],
      ['方圆交错',[2,[853,314,5]],'base','合式却不能还成'],
      ['方圆交错',[8,[1699,157,4]],'alt','没有合题的正整步解'],
      ['方圆交错',[9,[2304,1,18,3]],'base','没有合题的正整步解'],
      ['交错立式',[3,[2190,11,1284],2],'base','本问无此式'],
      ['交错设问',[8,[12,35]],'base','开立方的余积不合'],
      ['交错设问',[9,[42,126,2]],'alt','题中余量不得为负'],
      ['交错设问',[6,[1,13]],'alt','题给积或余须正'],
      ['交错立式',[1,[5467500000000000000,1,1],1],'alt','逐因相乘越界'],
      ['三率究圆',[4,502,11],'base','周径开不尽'],
      ['三率究圆',[5,1,1],'alt','周径开不尽'],
      ['三率究圆',[13,574,0],'alt','题母须为正'],
      ['究圆立式',[15,1,1],'base','问次限一至十四'],
      ['明积演段',[1,12,9],'alt','无合题'],
      ['明积立式',[20,108,3781,1],'base','不得四归'],
      ['明积立式',[17,120,288,2],'alt','本问无此式'],
      ['明积还边',[1,42000000000,490000],'base','循句超出'],
      ['明积设问',[1,3,5],'alt','弦开不尽'],
      ['明积同黄',[5796],'base','两差超出'],
      ['明积十给',[119,6],'base','无合题'],
      ['明积十给',[119,6],'alt','无合题'],
      ['明积十给',[126,6],'base','无合题'],
      ['明积十给',[126,6],'alt','无合题'],
      ['句股测望',[1,[2,3,4]],'alt','无合题的正整步半长半阔'],
      ['测望同路',[5,0,3,4],'alt','纵横须正'],
      ['测望同路',[5,12,2,3],'base','不为整步'],
      ['测望同路',[6,8,3,4],'alt','不能唯定'],
      ['测望同门',[[300,500,480,360,144,120]],'alt','平距不合'],
      ['测望双门',[12,8],'base','须有两组'],
      ['句股测望',[8,[300,500,288,240,480,360]],'base','门阈须深于门额'],
      ['或问歌彖',[8,[64,1,110,15,18,17,15,6,7,2]],'alt','砖较开不尽'],
      ['或问歌彖',[10,[20,1,1,5]],'base','须有且仅有一组'],
      ['或问歌彖',[10,[11712,1,167,65]],'alt','须有且仅有一组'],
      ['或问歌彖',[10,[241,6,4,15]],'alt','须有且仅有一组'],
      ['斜田各解',[240,6,0,15],'alt','题量须正'],
      ['茭草截层',[3,[4,3]],'base','起层在末层之后'],
      ['茭草截层',[7,[1,4,3,1,2]],'alt','末层过底'],
      ['茭草截层',[1,[1,129]],'base','逐点限一百二十八层'],
      ['银盘命分',[3600000000],'alt','相乘越界'],
      ['歌彖立式',[11,[4000000000],1],'alt','相乘越界'],
      ['或问歌彖',[12,[9223372036854775807,5]],'alt','相乘越界'],
      ['蒲葭相接',[5,3,1],'alt','水深非有理数'],
      ['酒果齐整',[[120,40,3,1,1,3]],'alt','两物须各有所得'],
      ['或问歌彖',[5,[1000,998,11,9,4,7]],'base','梨果须整件整文'],
      ['游春逐店',[[19,0,19]],'alt','每店饮数须正'],
      ['歌彖立式',[4,[6,63],1],'alt','约后实越界'],
      ['或问歌彖',[9,[4001,40]],'alt','除之有余'],
      ['或问歌彖',[9,[3998,40]],'alt','应开尽而有余'],
      ['歌彖立式',[9,[5000000000000000000,1000000000],1],'alt','相乘越界'],
      ['八角校积',[0],'base','面阔须正'],
      ['混积问元',[1,[58,12]],'alt','没有合题的正整步解'],
      ['混积问元',[18,[360,23,1]],'base','合题正整步不止一解'],
      ['混积问元',[13,[11181,5]],'alt','所给题数不能整分'],
      ['长平求源',[5,[8461,3]],'base','没有合题的正整步解'],
      ['长平求源',[8,[11655,33,0]],'alt','题数须为正整数'],
      ['长平求源',[8,[11655,33,5]],'base','题数不能整分'],
      ['长平求源',[8,[11655,34,2]],'alt','没有合题的正整步解'],
      ['长平求源',[10,[1080,3]],'base','没有合题的正整步解'],
      ['长平求源',[12,[279630,1]],'base','题数项数不合'],
      ['长平求源',[19,[1]],'alt','只收第五至十八问'],
      ['直段求源',['句',29,15],'base','没有合题的正整步解'],
      ['直段求源',['句',29,15],'alt','没有合题的正整步解'],
      ['直段求源',['股',71,72],'alt','两积须能折半'],
      ['直段求源',['股',70,71],'base','两积须能折半'],
      ['直段求源',['弦',40,0],'base','次数须正'],
      ['直段求源',['弦',16785409,1],'alt','超出四千零九十六个试位'],
      ['直段求源',['黄方',9,7],'alt','没有合题的正整步解'],
      ['两仪化元',[2,1],'base','开方有余'],
      ['两仪化元',[7,1],'base','还句有余'],
      ['三才运元',[1,2],'base','股弦较有余'],
      ['三才运元',[3,1],'base','句弦较有余'],
      ['三才运元',[2,1],'base','句长于股'],
      ['四象会元',[5,6],'base','尺度有余'],
      ['一气混元',[4,6],'alt','黄方有余'],
      ['一气混元',[25,9],'base','没有整步句'],
      ['一气混元',[0,9],'base','元积须正'],
      ['五和',[3,5],'base','弦开不尽'],
      ['五较',[4,3],'base','短边为句'],
      ['天元验式',[2,[0,9223372036854775807]],'base','相乘越界']
    ].each do |fn,values,mode,why|
      r=machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
      abort "#{fn} 停因未合 #{why}，实得 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why)
    end
    [
      ['连枝同体',[-341900000000,57800000000,-800000000],%w[263 4 13 2]],
      ['端匹互隐',[4,[3516,1000000000,4000000000]],%w[48 1 36 1]],
      ['端匹互隐',[5,[10000000000,10000000000,10000000000]],%w[100000 1 100000 1]],
      ['廪粟回求',[1,[48000000036,5,4000000000]],%w[4000000003 3 2]],
      ['廪粟回求',[2,[5700000000000000000,1]],%w[6000000 9000000 3000000]],
      ['廪粟回求',[3,[1200000000000000000,1,2,6000000000]],%w[1]],
      ['商功回求',[1,[4885344,108,42,60,6,6,11,16224,3000000000]],%w[16350 16242 18 16290 16248 7 24 16963 70312627734375000]],
      ['商功回求',[2,[45417600,10,65,3546,4,6,3,26,3500000000,3000000000,24000000,100,50,25,24,30,50000]],%w[18050 18000 25 18030 18010 10 36 9837 4960975997265625 57848 1125]],
      ['商功回求',[2,[45417600,10,65,3546,4,6,3,26,35,30,3000000000000000000,100,100,500,24,30,50000]],%w[18050 18000 25 18030 18010 10 36 60000000000302784 12335 2500000000037848 1125]],
      ['商功回求',[7,[1803360000000000000,7000000000000,10,38,28,3,17340,7,4]],%w[16 22 24 104 5 120224 7 208 5 240448 7 416 5 480896 7 832 5 961792 7]],
      ['和分索隐',[1,[39000000000,10000000000,26000000000,5000000000]],%w[13 2]],
      ['和分索隐',[4,[18,1,1,1,4000000000,4000000001,6000000001,4000000001]],%w[6 1 3 1]],
      ['和分索隐',[7,[5,3,8000000000000000000,4000000000000000000,4000000000000000000,3]],%w[1 1 5 3]],
      ['和分索隐',[8,[6,1,4,5000000003,1,5000000003,11,5000000003]],%w[3 4 8 1 2 1 3 1]],
      ['和分索隐',[9,[1,75,2000000000000000000,2000000000000000000,2000000000000000000,2000000000000000000,4000000000000000000,3]],%w[1 15 1 5]],
      ['和分索隐',[10,[338,3,1,4,999999999999999999,4999999999999999995,3999999999999999996,2999999999999999997,2999999999999999997,2]],%w[26 3 51 4]],
      ['和分索隐',[11,[1381,12,6000000000000000003,4000000000000000002,4000000000000000002,6000000000000000003,2000000000000000001,2]],%w[26 3 51 4],'相并越界'],
      ['和分索隐',[12,[23,1,2000000000000000000,1000000000000000000,3000000000000000000,5000000000000000000,1000000000000000000,3]],%w[2 1 23 6]],
      ['和分设问',[13,100001,50000,100001,50000],%w[2000050000400001 6250000000000000000 100001 50000]],
      ['和分索隐',[13,[2000050000400001,6250000000000000000,100001,50000]],%w[100001 50000 100001 50000]],
      ['和分索隐',[13,[230852021,4000000,1001,1000]],%w[5 2 3999 1000]],
      ['如意混和',[1,[7117916000000000000,221056000000000000,136543323,13816,1,1,7,9,168,168]],%w[9 8 7 243 16 1600 157 2401 352 45927 8 470400 157 50421 44]],
      ['如意混和',[2,[1058900000000000000,100000000000000,33,1,1]],%w[15 1 18 1 24 1 12 1 42 1 16 1 35 1 14 1 16 1 680 1 2109 1 49 1 19 1 1323 1 2304 1 1225 1 2744 1 136 1]],
      ['方圆交错',[5,[92275200000000000,15700000000000,3]],%w[12 36]],
      ['方圆交错',[6,[88560000000000000,10000000000000,24]],%w[12 36]],
      ['方圆交错',[1,[5467500000000000000,1,1]],%w[90000 90000]],
      ['方圆交错',[5,[4408582105600000000,1,3]],%w[62800 188400]],
      ['三率究圆',[12,17900000000,1100000000],%w[265 1 24 121]],
      ['三率究圆',[14,5800000,700000],%w[574 1 1770 343]],
      ['明积演段',[14,1080000,180000],%w[900]],
      ['明积演段',[20,10800,378000],%w[150]],
      ['明积还边',[1,4200000000000000000,4900000000],%w[1200000000 3500000000 3700000000 2000000000 2100000000 2900000000],'循句超出'],
      ['明积演段',[6,4200000000000000000,4900000000],%w[-1100000000 1900000000],'循句超出'],
      ['明积设问',[1,1200000000,3500000000],%w[4200000000000000000 4900000000]],
      ['句股测望',[2,[15000000000,40000000000]],%w[360000000000 1]],
      ['测望同路',[8000000000,15000000000,9000000000,12000000000],%w[168 660 1105]],
      ['测望补股',[0,360000000000,288000000000,240000000000],%w[480000000000 1]],
      ['蒲葭相接',[8508500,4004001,1],%w[224969985 32 224970017 32 353098017 32 34019001 4 14999 4]],
      ['歌彖立式',[5,[1000,999,11000000000,9000000000,4000000000,7000000000],1],%w[-657 1 0]],
      ['歌彖立式',[4,[4,62],1],%w[-4611686018427387903 1152921504606846976]],
      ['或问歌彖',[4,[2,63]],%w[9223372036854775807 4611686018427387904],'游春原列至多六十二回'],
      ['或问歌彖',[9,[5000000000000000000,1000000000]],%w[4000000000000000000 1 1 400000 3000000000 1 1000000000000000000 1]],
      ['或问歌彖',[10,[2400000000000000000,600000000,400000000,1500000000]],%w[1600000000 1 1500000000 1],'试长超过四千零九十六位'],
      ['斜田各解',[5400000005100000001,1,1,3900000000],%w[2 1500000001 3600000001 3600000001 1500000001],'试长超过四千零九十六位'],
      ['或问歌彖',[11,[3000000000]],%w[3712812921490290160 6928203231 3215390309509709840 6928203231]],
      ['或问歌彖',[11,[3600000000]],%w[5346450606817402218 8313843877 4630162045582597782 8313843877]],
      ['或问歌彖',[12,[1500000000000000003,5]],%w[800000000000000008 1 1500000000000000015 1 1700000000000000017 1]],
      ['茭草立式',[6,[2557800000000000000,900000000000000,300000000000000]],%w[-51156 7 9 2]],
      ['茭草立式',[7,[4284600000000000000,600000000000000,500000000000000]],%w[-257076 13 18 5]],
      ['游春逐店',[[9223372036854775807,9223372036854775802]],%w[6917529027641081854 1 4611686018427387901 1 0 1],'相并越界'],
      ['混积问元',[7,[27072,162,36]],%w[144]],
      ['长平求源',[10,[4032377250,3]],%w[250 253 63250]],
      ['直段求源',['句',1690000,150000],%w[300 400 500 200]],
      ['自乘演段',[[4000000000,-4000000000,3]],%w[9 3 9]],
      ['一气混元',[192000000000,18000],%w[6000 8000 10000 4000]]
    ].each do |fn,values,expected,why|
      r=machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 未见展开越界 #{r[:output]}" unless r[:status]=='stopped' && r[:output].include?(why || '相乘越界')
      v=machine.answer('fn'=>fn,'values'=>values,'mode'=>'alt')
      abort "#{fn} 先约后还原有异" unless v[:ok] && v[:result]['alt']==expected
    end
    puts '过  玉鉴与启蒙九十九笔停因、五十五笔原路到界而先约成'
    skew = machine.answer('fn'=>'移盖积方','values'=>[[[-1,0,0,3,0,0,1],[0,-2,1,0,2,1,1]]])
    abort '移盖未拦下异面两轴。' unless skew[:status]=='stopped' && skew[:output].include?('两轴异面')
    too_short = machine.answer('fn'=>'并囷','values'=>[3,8,[[1,0],[4,3],[0,1]]])
    abort '交囷未拦下柱端截交。' unless too_short[:status]=='stopped' && too_short[:output].include?('半长不足')
    abort '今术应拦下零向量。' unless machine.answer('fn'=>'寻针','values'=>[5,0,0,5])[:status]=='stopped'
    [
      ['从开立方',[0,0,0,3],'隅廉方不可全空'],
      ['仰观台',[1,1,5,1,0,0,0,0],'整数下界 2，本式余实 2'],
      ['羡道',[1,1,1,12,104,40],'积不足以开出正广'],
      ['分台',[1,1,1,1,2,3],'所给积已超全体'],
      ['分道',[4,4,4,5,1],'道实未整']
    ].each do |fn, values, reason|
      stopped = machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 未在所期之处停算" unless stopped[:status]=='stopped' &&
        stopped[:output].include?(reason) && stopped[:output].include?('断不立')
    end
    puts '过  仰观台五个入口均在所期之处停算'
    [
      [[[21,15979],1,1000,3,7,1],'分界不合整寸'],
      [[[1],2,1,3,1,2],'主量按所用单位开不尽'],
      [[[0,1],1,1,3,1,2],'本县人数须正'],
      [[[1],1,3,3,1,2],'本县积未合整立方寸'],
      [[[10_000_000_000_000_000],6,10_000_000_000_000_000,3,1,2],'逐因相乘越界'],
      [[[2375,2378,5247],1980000,1,600,1200,4800],'逐因相乘越界']
    ].each do |values,reason|
      stopped = machine.answer('fn'=>'龙尾堤','values'=>values)
      abort "龙尾堤停算未合 #{reason}，实得 #{stopped.inspect}" unless stopped[:status]=='stopped' &&
        stopped[:output].include?(reason) && stopped[:output].include?('断不立')
      if reason=='逐因相乘越界'
        alt = machine.answer('fn'=>'龙尾堤','values'=>values,'mode'=>'alt')
        abort '龙尾堤先约未能承接大数' unless alt[:ok]
      end
    end
    puts '过  龙尾堤拦下零人、积不合整立方寸、主量与分界不合整寸，两笔大数原术停、先约成'
    [
      ['方仓圆窖',[1,1,0,1,0,0,0],'粟、座数和各长须正'],
      ['方仓圆窖',[1,1,1,1,0,0,0],'主量按所用单位开不尽'],
      ['方圆窖',[1,11,1,1,1,1],'依权所得有分'],
      ['方圆窖',[1,1,1,1,140,70],'总粟不足以开出正长'],
      ['方圆窖',[1,1,1,1,0,0],'口底相等'],
      ['方圆窖还元',[2,1,2],'口须小于底']
    ].each do |fn,values,reason|
      %w[base alt].each do |mode|
        res = machine.answer('fn'=>fn,'values'=>values,'mode'=>mode)
        abort "#{fn} #{mode} 停算未合 #{reason}" unless res[:status]=='stopped' &&
          res[:output].include?(reason) && res[:output].include?('断不立')
      end
    end
    [
      ['方仓圆窖',%w[3080000000000000077 3500 1100000000000000011 1400000000000000056 0 0 0],%w[1 1 1 1]],
      ['方仓圆窖',%w[5000000000000000000 7 1000000000000000000 1000000000000000000 0 0 0],%w[10 10 10 10]],
      ['方圆窖',%w[1300000000000000000 2100 100000000000000000 100000000000000000 1 1],%w[1 3 2]],
      ['仓窖还元',%w[3000000 3500000 3000000 3500000],%w[10800000000000000 1 13475000000000000 1]],
      ['方圆窖还元',%w[1000000 3000000 2000000],%w[10400000000000000 3 57200000000000000 21]]
    ].each do |fn,values,expected|
      base = machine.answer('fn'=>fn,'values'=>values)
      alt = machine.answer('fn'=>fn,'values'=>values,'mode'=>'alt')
      abort "#{fn} 未见直乘越界" unless base[:status]=='stopped' &&
        base[:output].include?('逐因相乘越界') && base[:output].include?('断不立')
      abort "#{fn} 先约实得有异" unless alt[:ok] && alt[:result]['alt']==expected
    end
    puts '过  方圆仓窖两路各拒六笔，四个入口五笔原术越界、先约得数'
    root = machine.list('开立方')[:items].first
    abort '机读公式与术解不合。' unless root[:formula] == Formula.read('开立方术')
    # 首尾各一笔，中间的坏行都只能影响本行。整数越过常用浮点的连续整数范围。
    lines = [
      '{"id":"甲","fn":"约分","values":{"分母":2,"分子":"9007199254740993"}}',
      '{"id":"乙","fn":"约分","values":[17,0]}',
      '{"fn":"约分","values":[1.5,3]}',
      '{"fn":"正负","fn":"约分","values":[1,2]}',
      '{"fn":"约分","values":{"分子":3,"分母":4,"多余":0}}',
      '{"fn":"合分","values":[["\udc00",2]]}',
      'x' * 70_000,
      '{"id":"丙","fn":"合分","mode":"both","values":[[1,2,1,7]]}'
    ]
    output = StringIO.new
    rc = machine.execute(['--jsonl'],StringIO.new(lines.join("\n")),output)
    rows = output.string.lines.map { |s| JSON.parse(s) }
    statuses = %w[ok stopped invalid invalid invalid invalid invalid ok]
    abort '逐行收发有异。' unless rc == 1 && rows.map { |r| r['status'] } == statuses
    abort '回单有异。' unless rows.map { |r| r['id'] }.compact == %w[甲 乙 丙] &&
      rows[0].dig('result','base') == %w[9007199254740993 2] && rows[0]['code'].include?('9007199254740993 2') &&
      !rows[1].key?('result') && rows[1]['output'].include?('母为零') &&
      rows.last['same'] && rows.last['result'] == {'base'=>%w[9 14], 'alt'=>%w[9 14]}

    first = machine.answer('fn'=>'逐等商余', 'values'=>[35983,437,[10,10]])
    back = machine.answer('fn'=>'逐等还实', 'values'=>[first.dig(:result,'base'),437,[10,10]])
    abort '逐等未能还实。' unless first.dig(:result,'base') == %w[82 3 4 42] && back.dig(:result,'base') == '35983'
    puts '过  机读逐行回单、长整数、坏题续算、同算与逐等还实'
  end
end
