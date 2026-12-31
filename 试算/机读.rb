# encoding: utf-8
# 只管收发。机读与页面共用 Suan.catalog、Suan.script 和 Suan.run。
require_relative '起卷'
require_relative '公式'
require 'json'

module Suan
  class Machine
    MAX_LINE = 32_768

    # 一张题里同名两次，不能让后值暗中盖住前值。
    class UniqueKeys < Hash
      def []=(key,value)
        raise InputError, 'JSON 有重复字段。' if key?(key)
        super
      end
    end

    def initialize(lu)
      @lu = lu
      items = Suan.catalog
      @catalog = items.map { |item| [item[:fn],item] }.to_h
      raise '术单中有重名的益。' unless items.size == @catalog.size
    end

    def list(name)
      items = @catalog.values.select { |i| !name || [i[:category],i[:kind],i[:file],i[:purpose],i[:title],i[:fn]].include?(name) }
      raise InputError, '未找到这个类别、篇名或益名。' if items.empty?
      { ok: true, status: 'ok', items: items.map do |i|
        # 不对外使用网页的行号，术单增删时仍可按益名调用。
        entry = i.slice(:category,:kind,:file,:purpose,:title,:fn,:fields,:returns)
        entry[:modes] = i[:alt] ? %w[base alt both] : %w[base]
        if name && !DIRS.key?(name) && !KINDS.include?(name)
          entry.merge!(i.slice(:book,:units,:limits))
          entry[:formula] = Formula.read(i[:file])
        end
        entry
      end }
    end

    def scalar(v)
      return v if v.is_a?(String) && v.valid_encoding?
      return v.to_s if v.is_a?(Integer)
      raise InputError, '每项须用整数或字符串，不能传浮点数。'
    end

    def row(cells)
      raise InputError, '一行须为非空整数数组。' unless cells.is_a?(Array) && !cells.empty?
      cells.map { |n| Suan.integer(scalar(n),'数组元素') }.join(' ')
    end

    def arguments(fields,values)
      names = fields.map { |f| f[:title] }
      if values.is_a?(Hash)
        raise InputError, "输入名须为 #{names.join('、')}。" unless names.sort == values.keys.sort
        values = values.values_at(*names)
      end
      unless values.is_a?(Array) && fields.size == values.size
        raise InputError, "请依次给出 #{names.join('、')}。"
      end
      fields.zip(values).map do |f,v|
        next scalar(v) unless v.is_a?(Array)
        case f[:kind]
        when 'list' then v.empty? && f[:allow_empty] ? '[]' : row(v)
        when 'matrix' then v.map { |r| row(r) }.join("\n")
        else raise InputError, "#{f[:title]} 不收数组。"
        end
      end
    end

    # 只认香炉印出的整数、汉字与嵌套列。数字逐字保留，未识别的印法只交原文。
    def decode(line)
      return nil unless /\A[0-9\p{Han}\[\] ,\-]+\z/.match?(line)
      JSON.parse(line.gsub(/-?[0-9]+|\p{Han}+/) { |s| JSON.generate(s) })
    rescue JSON::ParserError
      nil
    end

    def answer(data)
      reply = { ok: false, status: 'invalid' }
      raise InputError, '每行须为一个 JSON 对象。' unless data.is_a?(Hash)
      if data.key?('id')
        raise InputError, 'id 请用字符串。' unless data['id'].is_a?(String) && data['id'].valid_encoding?
        reply[:id] = data['id']
      end
      raise InputError, '只收 id、fn、mode 和 values。' unless (data.keys - %w[id fn mode values]).empty?
      item = @catalog[data['fn']]
      raise InputError, '未知益名，请用 --list 查 fn。' unless item
      mode = data.fetch('mode','base')
      reply.merge!(item.slice(:category,:kind,:file,:purpose,:title,:fn,:returns))
      args = arguments(item[:fields],data['values'])
      code = Suan.script(item,args,mode)
      reply.merge!(mode: mode, values: args)
      run = Suan.run(@lu,code)
      reply.merge!(run)
      return reply.merge(status: 'stopped') unless run[:ok]

      keys = mode == 'both' ? %w[base alt] : [mode]
      lines = run[:output].split("\n")
      parts = lines.map { |s| decode(s) }
      if keys.size != parts.size || parts.include?(nil)
        return reply.merge(ok: false, status: 'unparsed', error: '输出形状未识别，请查 output。')
      end
      reply[:result] = keys.zip(parts).to_h
      if mode == 'both'
        reply[:same] = lines[0] == lines[1]
        return reply.merge(ok: false, status: 'different') unless reply[:same]
      end
      reply.merge(status: 'ok')
    rescue InputError => e
      reply.merge(ok: false, status: 'invalid', error: e.message)
    rescue SystemCallError => e
      reply.merge(ok: false, status: 'error', error: e.message)
    end

    def read_line(line)
      line = line.dup.force_encoding('UTF-8')
      unless line.valid_encoding? && line.bytesize <= MAX_LINE
        return {ok: false, status: 'invalid', error: '每行须为 UTF-8，最多 32 KiB。'}
      end
      answer(JSON.parse(line,object_class: UniqueKeys, max_nesting: 8))
    rescue JSON::ParserError, InputError
      {ok: false, status: 'invalid', error: '请检查 JSON 语法、层数和重复字段。'}
    end

    def execute(argv,input=$stdin,output=$stdout)
      output.sync = true
      case argv.shift
      when '--list'
        raise InputError, '用法：--list [古术或今术或术或法或篇名或益名]' if argv.size > 1
        output.puts JSON.generate(list(argv.first))
        0
      when '--run'
        mode = {'--both'=>'both','--alt'=>'alt'}[argv.first]
        argv.shift if mode
        reply = answer('fn'=>argv.shift,'values'=>argv,'mode'=>mode || 'base')
        output.puts JSON.generate(reply)
        reply[:ok] ? 0 : 1
      when '--jsonl'
        raise InputError, '--jsonl 从标准输入逐行收题。' unless argv.empty?
        input.binmode
        failed = false
        while (line = input.gets(MAX_LINE+2))
          # 过长的一行只回一次，不把后半行当成下一题。
          unless line.end_with?("\n") || line.bytesize <= MAX_LINE
            while (tail = input.gets(MAX_LINE+2))
              break if tail.end_with?("\n")
            end
          end
          reply = read_line(line.chomp)
          output.puts JSON.generate(reply)
          failed = true unless reply[:ok]
        end
        failed ? 1 : 0
      end
    rescue InputError => e
      output.puts JSON.generate(ok: false, status: 'invalid', error: e.message)
      1
    end
  end
end
