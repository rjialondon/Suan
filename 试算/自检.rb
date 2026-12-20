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

  def self.check_system(lu)
    require_relative '机读'
    machine=Machine.new(lu)
    grain=[28,32,37,3408,87,110,8]
    [
      ['齐分入行',[[1,3,5,8,1,2],87],%w[8 15 12 2088],'base'],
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
