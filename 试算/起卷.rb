# encoding: utf-8
# 只组织术单、核输入字形、写最小调用卷并启动香炉。题里的运算全在道码术篇。
require 'tmpdir'
require_relative '取篇'

module Suan
  class InputError < StandardError; end
  ROOT = File.expand_path('../道码', __dir__)
  DIRS = {'古术'=>'术', '今术'=>'今术'}.freeze
  KINDS = %w[术 法].freeze
  module_function

  def category(file)
    raise ArgumentError, '篇名有误' unless /\A\p{Han}+\z/.match?(file)
    found = DIRS.keys.select { |key| File.file?(File.join(ROOT, DIRS[key], file+'.dao')) }
    raise "#{file} 缺篇或古今重名" unless found.one?
    found.first
  end

  # 今术用现代对照名定位原件。两名取自同一行，术单仍按益登记。
  def modern_names(file, source)
    line = source.lines[1].to_s.chomp
    match = /\A# 术：(\p{Han}+术)（(\p{Han}+术)）\z/.match(line)
    unless match && match[2] == file && match[1] != file && !DIRS.key?(match[1]) && !DIRS.key?(file)
      raise "#{file} 第二行须写「# 术：题意名（现代对照名）」，两名须有别，括内与文件名相同"
    end
    {kind: '术', purpose: match[1], title: "#{match[1]}（#{file}）"}
  end

  # 古今看出处，术法看篇首。城垣、用徒等篇名之后还附有小注。
  def ancient_names(file, source)
    match = /\A# (术|法)：(\p{Han}+)(?:（[^）]+）)?\z/.match(source.lines[1].to_s.chomp)
    unless match && match[2] == file && file.end_with?(match[1])
      raise "#{file} 篇名和第二行的术、法标记不合"
    end
    {kind: match[1]}
  end

  def catalog
    rows = File.readlines(File.join(__dir__, '术单.tsv'), encoding: 'UTF-8', chomp: true).drop(1)
    owners = {}
    items = rows.map.with_index do |line,id|
      file, fn, names, values, returns = line.split("\t")
      raise "术单第#{id+2}行有异" unless [file,fn].all? { |x| /\A\p{Han}+\z/.match?(x) }
      kind_name = category(file)
      folder = DIRS.fetch(kind_name)
      source = File.read(File.join(ROOT,folder,file+'.dao'), encoding: 'UTF-8')
      nameset = kind_name == '今术' ? modern_names(file, source) : ancient_names(file, source)
      [file, nameset[:purpose]].compact.each do |name|
        raise "篇名相撞：#{name}" unless (owners[name] ||= file) == file
      end
      meta = source.scan(/^# ([^：\n]+)：(.*)$/).to_h
      # 一篇可收多法。标了益名的说明只给这一益看。
      source.scan(/^# #{Regexp.escape(fn)}·([^：\n]+)：(.*)$/) { |key, value| meta[key] = value }
      methods = source.scan(/^益 "([^"]+)"([^{}\n]*)\{/).to_h
      signature = methods.fetch(fn)
      # 按益分篇时，题目仍归原篇。只准直召原篇已经用「家人」引入的同名小篇。
      section = meta['分篇']
      if section
        unless /\A\p{Han}+\/#{Regexp.escape(fn)}\.dao\z/.match?(section) &&
               source.match?(/^家人 "[^"]+" "#{Regexp.escape(section)}"$/)
          raise "#{file} #{fn} 分篇须由本篇引入且与益同名"
        end
        part = File.read(File.join(ROOT,folder,section), encoding:'UTF-8')
        exports = part.scan(/^益 "([^"]+)"([^{}\n]*)\{/).to_h
        [fn,fn+'先约'].each do |name|
          raise "#{file} #{name} 分篇交数不合" unless methods[name] == exports[name]
        end
      end
      args = names.split
      vals = values.split('|')
      raise "#{file} #{fn} 入数有异" unless args.size == vals.size && signature.count('"') == args.size*2 && args.size <= 10
      fields = args.zip(vals).map do |title,raw|
        kind = case raw
               when /^\[\[/ then 'matrix'
               when /^\[/ then 'list'
               when /\// then 'choice'
               else 'number'
               end
        choices = kind == 'choice' ? raw.split('/') : []
        raise "选字有异" unless choices.all? { |w| /\A\p{Han}+\z/.match?(w) }
        { title: title, kind: kind, choices: choices, sample: choices.first || raw.delete('[]').gsub('; ', "\n") }
      end
      # 只有进率列可空。每加一级多一个量，分列还须带末余。
      if %w[逐等通末 逐等拆末 逐等商余 逐等还实 逐等纳分 逐等还列].include?(fn)
        fields.last[:allow_empty] = true
        fields.first[:max_items] = 257 if %w[逐等通末 逐等纳分].include?(fn)
        fields.first[:max_items] = 258 if %w[逐等还实 逐等还列].include?(fn)
      end
      {id: id, file: file, fn: fn, category: kind_name, folder: folder, fields: fields, returns: returns,
       entry: section || file+'.dao', alt: methods[fn+'先约'] == signature, meaning: meta['义'], limits: meta['停'],
       book: meta['出处'], rule: meta['原文'] || meta['命题'], units: meta['原制']}.merge(nameset)
    end
    items.each { |i| raise "益名与篇名或类别相撞：#{i[:fn]}" if owners.key?(i[:fn]) || KINDS.include?(i[:fn]) }
    items
  end

  def integer(s, label)
    raise InputError, "#{label}须填十进整数。分数请分填子、母。" unless /\A-?(?:0|[1-9][0-9]*)\z/.match?(s)
    digits = s.delete_prefix('-')
    if digits.size > 19 || (digits.size == 19 && digits > '9223372036854775807')
      raise InputError, "#{label}超过本入口的单整数范围。长数可用筹算乘除法，逐位输入。"
    end
    s
  end

  def row(s, label, limit = 256)
    raise InputError, "#{label}须用空格或逗号分开整数，不能缺项。" unless /\A-?[0-9]+(?:(?:[ \t]*[,，][ \t]*|[ \t]+)-?[0-9]+)*\z/.match?(s)
    parts = s.split(/[ \t,，]+/)
    raise InputError, "#{label}每行至多 #{limit} 项。" if parts.size > limit
    parts.map { |p| integer(p,label) }.join(' ')
  end

  def script(item, values, mode)
    fields = item[:fields]
    valid = values.is_a?(Array) && fields.size == values.size &&
      values.all? { |v| v.is_a?(String) && v.valid_encoding? && v.bytesize <= 8192 && !v.include?("\0") }
    raise InputError, '请按本术的输入项填写。' unless valid
    raise InputError, '本术没有这个入口。' unless mode == 'base' || (item[:alt] && %w[alt both].include?(mode))
    fn = item[:fn]
    code = ['震 卷首 展', %Q(家人 "本篇" "#{item[:folder]}/#{item[:entry]}")]
    calls = mode == 'base' ? [fn] : (mode == 'alt' ? [fn+'先约'] : [fn,fn+'先约'])
    calls.each { |name| code << %Q(离 "#{name}" 本篇 "#{name}") }
    args = fields.zip(values).map.with_index do |(field,raw),i|
      label = field[:title]
      s = raw.strip
      raise InputError, "请填写「#{label}」。" if s.empty?
      name = '入列' + '甲乙丙丁戊己庚辛壬癸'[i]
      case field[:kind]
      when 'number' then integer(s,label)
      when 'choice'
        raise InputError, "请重新选择#{label}。" unless field[:choices].include?(s)
        %Q("#{s}")
      when 'list'
        if field[:allow_empty] && s == '[]'
          code << %Q(小畜 "#{name}")
        else
          code << %Q(小畜 "#{name}" #{row(s,label,field.fetch(:max_items,256))})
        end
        name
      when 'matrix'
        lines = s.split(/\r?\n|[;；]/,-1)
        raise InputError, '本入口最多容纳 16 行。' if lines.size > 16
        code << %Q(小畜 "#{name}")
        lines.each_with_index do |line,j|
          key = '行'+'甲乙丙丁戊己庚辛壬癸子丑寅卯辰巳'[j]
          code << %Q(小畜 "#{key}" #{row(line.strip,label)})
          code << %Q(小畜 "#{name}" #{key})
        end
        name
      end
    end
    calls.each_with_index do |name,i|
      dest = i.zero? ? '实得' : '另得'
      code << %Q(召 #{name} #{args.join(' ')} = "#{dest}") << "兑 #{dest}"
    end
    (code << '艮 卷终').join("\n") + "\n"
  end

  def clock
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def run(lu, code)
    started = clock
    Dir.mktmpdir('suan-') do |dir|
      begin
        selected = File.join(dir,'按卷')
        Dir.mkdir(selected)
        staged = Selection.new(ROOT,selected).prepare(code)
        dir = selected
      rescue Selection::Unsupported
        # 遇到尚未识别的篇式，沿用原来的整篇调用，不省略语句。
        staged = code
        DIRS.each_value { |folder| File.symlink(File.join(ROOT,folder),File.join(dir,folder)) }
      end
      File.write(File.join(dir,'试算.dao'),staged)
      log = File.join(dir,'输出')
      pid = Process.spawn(lu, '试算.dao', chdir: dir, in: File::NULL, out: log, err: [:child,:out])
      stop = nil
      until (pair = Process.waitpid2(pid, Process::WNOHANG))
        stop = '本次超过 90 秒，已停止。' if clock-started > 90
        stop = '本次输出超过 256 KiB，已停止。' if File.size(log) > 262144
        if stop
          begin
            Process.kill('KILL',pid)
          rescue Errno::ESRCH
            # 子进程已经结束，仍要收取退出状态。
          end
          pair = Process.waitpid2(pid)
          break
        end
        sleep 0.04
      end
      # 指定长度读空文件会得到 nil。保留已判定的超时或限量，否则报无实得。
      output = (File.binread(log,262144) || String.new).force_encoding('UTF-8').scrub.gsub(/\e\[[0-9;]*m/,'').strip
      stop ||= '本次输出超过 256 KiB。' if File.size(log) > 262144
      ok = !stop && pair.last.success? && !output.empty?
      output = '香炉没有返回实得。' if output.empty?
      { ok: ok, output: stop || output, code: code, ms: ((clock-started)*1000).round }
    end
  end
end
