# encoding: utf-8
# 起卷时只抄这一卷能召到的益。算术、分支、停算和印答仍由香炉执行。
require 'fileutils'
require 'tmpdir'

module Suan
  class Selection
    class Unsupported < StandardError; end

    IMPORT = /\A\s*家人 "([^"]+)" "([^"]+\.dao)"\s*\z/
    BIND = /\A\s*离 "([^"]+)" (\S+) "([^"]+)"\s*\z/

    # 只认算仓现有的篇式。引号里的「召」、括号及注文均不算语句。
    # 益内也可有家人、离，同名只在本益中取义，不能拿别益的简称来查。
    class Chapter
      def initialize(source)
        @lines = source.lines
        @defs, @imports, @bindings = {}, {}, {}
        raise Unsupported unless @lines.first.to_s.strip == '震 篇首 展' && @lines.last.to_s.strip == '艮 篇终'
        depth = 0
        start = name = nil
        @lines.each_with_index do |raw, idx|
          next if idx == 0 || idx == @lines.size-1
          line = raw.gsub(/"[^"]*"|#.*/) { |s| s.start_with?('#') ? '' : s }.strip
          next if line.empty?
          if depth.zero?
            case line
            when IMPORT
              raise Unsupported if @imports.key?($1)
              @imports[$1] = idx
              next
            when BIND
              raise Unsupported if @bindings.key?($1)
              @bindings[$1] = [$2,idx]
              next
            when /\A益 "([^"]+)"(?: "[^"]+")*\s*\{/
              name, start = $1, idx
              raise Unsupported if @defs.key?(name)
            else
              raise Unsupported
            end
          end
          bare = line.gsub(/"[^"]*"/,'')
          raise Unsupported if bare.include?('"')
          depth += bare.count('{') - bare.count('}')
          raise Unsupported if depth.negative?
          @defs[name] = start..idx if depth.zero?
        end
        raise Unsupported unless depth.zero? && (@defs.keys & @bindings.keys).empty?
      end

      def select(names)
        keep = Array.new(@lines.size)
        keep[0], keep[-1] = @lines.first, @lines.last
        todo = names.dup
        until todo.empty?
          fn = todo.pop
          if (range = @defs[fn])
            next if keep[range.first]
            body = @lines[range]
            keep[range] = body
            locals = body.map { |l| (m = BIND.match(l)) && m[1] }.compact
            raise Unsupported if locals.any? { |id| @bindings.key?(id) || @defs.key?(id) }
            # 原术与先约各自追到头。遇条件句保留所有分支，不据试填数猜路径。
            text = body.join.gsub(/"[^"]*"|#.*/,'""')
            text.scan(/(?:\A|[\s{])召\s+([^\s"【}]+)/) { |call| todo << call.first unless locals.include?(call.first) }
          elsif (binding = @bindings[fn])
            owner, idx = binding
            at = @imports.fetch(owner) { raise Unsupported }
            keep[at], keep[idx] = @lines[at], @lines[idx]
          else
            raise Unsupported
          end
        end
        # 保留原行号，鸣停时仍能循行回到术篇。
        keep.map! { |line| line || "\n" }
      end
    end

    def initialize(root, dir)
      @root, @dir = root, dir
      @real_root = File.realpath(root)
      @chapters, @files, @active = {}, {}, {}
    end

    def prepare(code, parent = @root)
      follow(code.lines, parent).join
    end

    private

    def follow(lines, parent)
      wants = Hash.new { |h,k| h[k] = [] }
      paths = {}
      lines.each do |line|
        case line
        when BIND
          wants[$2] << $3
        when IMPORT
          raise Unsupported if paths.key?($1) && paths[$1] != $2
          paths[$1] = $2
        when /^\s*(?:离|家人)\s/
          raise Unsupported
        end
      end
      lines.map do |line|
        m = IMPORT.match(line)
        next line unless m
        raise Unsupported if m[2].start_with?('/','~')
        path = File.expand_path(m[2],parent)
        raise Unsupported unless path.start_with?(@root+'/') && File.file?(path)
        raise Unsupported unless File.realpath(path).start_with?(@real_root+'/')
        names = wants.fetch(m[1]) { raise Unsupported }.uniq.sort
        dest = write(path,names)
        next line if File.basename(dest) == File.basename(path)
        line.sub(%r{[^/"]+\.dao(?="\s*\z)}) { File.basename(dest) }
      end
    end

    # 同篇经不同上层引入，所求可不同。只在所求也相同时复用，免把几支又并成总篇。
    def write(path,names)
      key = [path,names]
      return @files[key] if @files.key?(key)
      raise Unsupported if @active[path]
      @active[path] = true
      chapter = @chapters[path] ||= Chapter.new(File.read(path,encoding: 'UTF-8'))
      lines = follow(chapter.select(names),File.dirname(path))
      dest = File.join(@dir,path.delete_prefix(@root+'/'))
      if File.exist?(dest)
        # 同卷再取他益，另记副本。避开本仓已有的同名篇。
        n = @files.size
        loop do
          extra = "·#{n}.dao"
          copy = dest.sub(/\.dao\z/,extra)
          unless File.exist?(copy) || File.exist?(path.sub(/\.dao\z/,extra))
            dest = copy
            break
          end
          n += 1
        end
      end
      FileUtils.mkdir_p(File.dirname(dest))
      File.open(dest,'wx') { |file| file.write(lines.join) }
      @active.delete(path)
      @files[key] = dest
    end
  end
end

# 手写卷和验卷选用。只在本仓内读篇，保留卷相对各篇的目录位置。
if $PROGRAM_NAME == __FILE__
  lu, file = ARGV
  root = File.realpath('..', __dir__)
  abort '请指定已有的道码卷。' unless file && File.file?(file)
  src = File.realpath(file)
  abort '请指定算仓内的道码卷。' unless src.start_with?(root+'/') && src.end_with?('.dao')
  Dir.mktmpdir('suan-') do |dir|
    text = File.read(src,encoding: 'UTF-8')
    begin
      staged = Suan::Selection.new(root,dir).prepare(text,File.dirname(src))
    rescue Suan::Selection::Unsupported
      abort '这卷未能按益取篇，请用原卷整篇复跑。'
    end
    dest = File.join(dir,src.delete_prefix(root+'/'))
    FileUtils.mkdir_p(File.dirname(dest))
    File.open(dest,'wx') { |f| f.write(staged) }
    system(lu,dest)
    exit($?.exitstatus || 1)
  end
end
