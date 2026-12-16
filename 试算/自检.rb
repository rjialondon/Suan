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

  def self.check(lu)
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
      ['廪粟回求',['6','2813076 90 2 120 1 185'],'both',"[6, 3, 4, 126, 59, 12, 3, 8, 4, 6, 128, 57, 30, 5]\n[6, 3, 4, 126, 59, 12, 3, 8, 4, 6, 128, 57, 30, 5]"],
      ['廪粟立式',['6','5484 5 7 20 3 48','3'],'base','[-18264, 11115, -4496, 936, -96, 4]'],
      ['商功回求',['4','2 96 46 1160'],'both',"[10, 18, 12, 580]\n[10, 18, 12, 580]"],
      ['商功回求',['6','38 6 32'],'both',"[48, 72, 24]\n[48, 72, 24]"],
      ['商功立式',['7','1803360 7 10 38 28 3 17340 7 4','2'],'base','[-1638, 1805, -741, 156, -16]'],
      ['和分索隐',['8','6 1 4 5 1 5 11 5'],'both',"[3, 4, 8, 1, 2, 1, 3, 1]\n[3, 4, 8, 1, 2, 1, 3, 1]"],
      ['和分索隐',['12','280 9 2 1 3 5 4 3'],'both',"[7, 3, 4, 1]\n[7, 3, 4, 1]"],
      ['和分立式',['13','1692227 144 55 12','3'],'base','[-104208452812800, 233700360192, 91902528, 15792, 1]'],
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
    stop = run(lu,script(by_name.fetch('约分'),%w[17 0],'base'))
    abort '未见原术拒绝零母。' if stop[:ok] || !stop[:output].include?('约分术：母为零')
    puts '过  零母交约分术停算'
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
    check_machine(lu)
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
      ['和分索隐',[7,[2,1,1,1,1,1]],'base','无正长平合题'],
      ['和分索隐',[13,[477,1,2,1]],'alt','没有合题的有理余分'],
      ['和分立式',[5,[221,2,257,12],2],'base','本问无此式'],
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
      ['商功回求',[7,[1803360000000000000,7000000000000,10,38,28,3,17340,7,4]],%w[16 22 24 104 5 120224 7 208 5 240448 7 416 5 480896 7 832 5 961792 7]],
      ['和分索隐',[1,[39000000000,10000000000,26000000000,5000000000]],%w[13 2]],
      ['和分索隐',[13,[230852021,4000000,1001,1000]],%w[5 2 3999 1000]],
      ['混积问元',[7,[27072,162,36]],%w[144]],
      ['长平求源',[10,[4032377250,3]],%w[250 253 63250]],
      ['直段求源',['句',1690000,150000],%w[300 400 500 200]],
      ['自乘演段',[[4000000000,-4000000000,3]],%w[9 3 9]],
      ['一气混元',[192000000000,18000],%w[6000 8000 10000 4000]]
    ].each do |fn,values,expected|
      r=machine.answer('fn'=>fn,'values'=>values)
      abort "#{fn} 未见展开越界" unless r[:status]=='stopped' && r[:output].include?('相乘越界')
      v=machine.answer('fn'=>fn,'values'=>values,'mode'=>'alt')
      abort "#{fn} 先约后还原有异" unless v[:ok] && v[:result]['alt']==expected
    end
    puts '过  玉鉴四十三笔停因、十二笔大数展开越界而先约成'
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
