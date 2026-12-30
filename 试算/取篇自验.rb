# encoding: utf-8
# 只查本卷能引到哪些篇。按路径展开时，同篇经两处引入记两次，不能当作实跑次数。
require_relative '起卷'

module Suan
  module SelectionCheck
    module_function

    # 外层与所引内篇不可用一个简称各指一篇，单取内篇时看不出这类错。
    def check_links
      imports = {}
      Dir[File.join(ROOT,'**','*.dao')].each do |path|
        imports[path] = []
        File.foreach(path,encoding: 'UTF-8') do |line|
          m = Selection::IMPORT.match(line)
          imports[path] << [m[1],File.expand_path(m[2],File.dirname(path))] if m
        end
      end
      imports.each do |path,refs|
        refs.each do |name,child|
          abort "#{path} 缺所引篇 #{child}" unless imports.key?(child)
          if imports[child].assoc(name)
            abort "#{path} 与所引 #{child} 重用简称「#{name}」。"
          end
        end
      end
      warn "过  #{imports.size} 份道码，内外篇引名无相撞"
    end

    # 同卷两次取一篇，一处要正反两枝，另一处只要一枝。
    def check_branches
      Dir.mktmpdir('suan-check-') do |root|
        dir = File.join(root,'副本')
        source = <<~DAO
          震 篇首 展
          益 "甲" { 乾 "果" 1 }
          益 "乙" { 乾 "果" 2 }
          益 "丙" "数" {
              艮 数 > 0 { 召 甲 = "果" } 不然 { 召 乙 = "果" }
              兑 "# 召 丁 }" # 召 丁 {
          }
          益 "丁" { 乾 "果" 3 }
          艮 篇终
        DAO
        File.write(File.join(root,'诸数.dao'),source)
        code = <<~DAO
          震 卷首 展
          家人 "两枝" "诸数.dao"
          离 "取" 两枝 "丙"
          家人 "一枝" "诸数.dao"
          离 "一" 一枝 "甲"
          艮 卷终
        DAO
        staged = Selection.new(root,dir).prepare(code)
        both,one = staged.lines.map do |line|
          m = Selection::IMPORT.match(line)
          File.readlines(File.join(dir,m[2])) if m
        end.compact
        raise '分支漏取或夹取旁益' unless both == source.lines.each_with_index.map { |l,i| i == 7 ? "\n" : l }
        raise '同篇两取混为一篇' unless one == source.lines.each_with_index.map { |l,i| (2..7).cover?(i) ? "\n" : l }
        begin
          Selection::Chapter.new(source.sub('益 "甲"', '兑 "甲"'))
          raise '未识篇式仍截取'
        rescue Selection::Unsupported
          # 篇首的独立语句不可随便略去。
        end
      end
    end

    def count(path, seen)
      seen[path] ||= 1 + File.readlines(path,encoding: 'UTF-8').sum do |line|
        m = Selection::IMPORT.match(line)
        m ? count(File.expand_path(m[2],File.dirname(path)),seen) : 0
      end
    end

    def check(item,mode,counts)
      code = Suan.script(item,item[:fields].map { |field| field[:sample] },mode)
      file = File.join(item[:folder],item[:entry])
      Dir.mktmpdir('suan-check-') do |dir|
        raise '调用卷有改动' unless Selection.new(ROOT,dir).prepare(code) == code
        before = count(File.join(ROOT,file),counts)
        after = count(File.join(dir,file),{})
        raise '取篇后引用增加' if after > before
        if item[:fn] == '自乘演段'
          names = Dir[File.join(dir,'**','*.dao')].map { |p| File.basename(p).split(/[·.]/).first }
          raise '演段带入求弦、还形或择形' if names.any? { |n| n.match?(/容圆|还形|择形/) }
          body = File.read(File.join(dir,file))
          raise '单跑先约仍带入列乘段' if mode == 'alt' && body.include?('益 "列乘段"')
          raise '漏了原术' if mode != 'alt' && !body.include?('益 "列乘段"')
        end
        [before,after]
      end
    rescue => e
      abort "#{item[:file]} #{item[:fn]} #{mode} 未能取篇。#{e.message}"
    end

    def all
      check_links
      check_branches
      entries = Suan.catalog
      counts = {}
      n = 0
      puts "篇名\t益名\t所取篇\t方式\t原展开\t按益展开"
      entries.each do |item|
        (item[:alt] ? %w[base alt both] : %w[base]).each do |mode|
          before, after = check(item,mode,counts)
          puts [item[:file],item[:fn],item[:entry],mode,before,after].join("\t")
          n += 1
        end
      end
      warn "过  #{entries.size} 个入口，共 #{n} 种起卷。只计静态引用，未交香炉。"
    end
  end
end

Suan::SelectionCheck.all if $PROGRAM_NAME == __FILE__
