# encoding: utf-8
require_relative '起卷'
require 'json'
require 'securerandom'
lu = ARGV.shift
if %w[--list --run --jsonl].include?(ARGV.first)
  require_relative '机读'
  exit Suan::Machine.new(lu).execute(ARGV)
end
if ARGV == ['--自检']
  require_relative '自检'
  Suan.check(lu)
  exit
end
abort '用法：./试算.command [--不打开 | --自检 | --list [古术或今术或术或法或篇名或益名] | --run [--alt | --both] 益名 输入… | --jsonl]' unless ARGV.empty? || ARGV == ['--不打开']
begin
  require 'webrick'
rescue LoadError
  abort '本机 Ruby 缺 WEBrick。可用 gem install webrick --user-install 补齐。'
end

STDOUT.sync = true
require_relative '公式'
items = Suan.catalog
by_file = {}
list = JSON.generate(items.map do |item|
  blocks = by_file[item[:file]] ||= Suan::Formula.read(item[:file]).map do |b|
    b[:tex] ? b.merge(mathml: Suan::Formula::MathML.new(b[:tex]).render) : b
  end
  item.merge(formula: blocks)
end)
key = SecureRandom.hex(24)
html = File.read(File.join(__dir__, '界面.html'), encoding: 'UTF-8').sub('__KEY__',key)
gate = Mutex.new
server = WEBrick::HTTPServer.new(
  BindAddress: '127.0.0.1', Port: 0, MaxClients: 8, DoNotReverseLookup: true,
  RequestTimeout: 10, AccessLog: [], Logger: WEBrick::Log.new($stderr,WEBrick::Log::WARN))
host = "127.0.0.1:#{server.listeners.first.addr[1]}"
origin = "http://#{host}"

server.mount_proc('/') do |req,res|
  res['Content-Type'] = 'application/json; charset=utf-8'
  res['Cache-Control'] = 'no-store'
  res['X-Content-Type-Options'] = 'nosniff'
  res['Content-Security-Policy'] = "default-src 'none'; script-src 'nonce-#{key}'; style-src 'unsafe-inline'; connect-src 'self'; img-src data:; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
  post = req.request_method == 'POST'
  if req['Host'] != host || (post && (req['Origin'] != origin || req['X-Suan'] != key))
    res.status = 403
    res.body = JSON.generate(error: '请从本机试算页操作。')
    next
  end
  case [req.request_method,req.path]
  when ['GET','/']
    res['Content-Type'] = 'text/html; charset=utf-8'
    res.body = html
  when ['GET','/list']
    res.body = list
  when ['GET','/source']
    item = items.find { |x| x[:id].to_s == req.query['id'] }
    raise Suan::InputError,'未找到此术。' unless item
    src = File.read(File.join(Suan::ROOT,item[:folder],item[:file]+'.dao'), encoding: 'UTF-8')
    res.body = JSON.generate(source: src)
  when ['POST','/run']
    unless req.content_type == 'application/json' && !req['Transfer-Encoding'] && (1..32768).cover?(req.content_length)
      raise Suan::InputError,'请提交本页表单，输入合计不超过 32 KiB。'
    end
    data = JSON.parse(req.body)
    item = data.is_a?(Hash) && items.find { |x| x[:id].eql?(data['id']) }
    raise Suan::InputError,'请先选术。' unless item
    code = Suan.script(item,data['values'],data['mode'])
    unless gate.try_lock
      res.status = 409
      res.body = JSON.generate(error: '香炉正在试算，请稍后再试。')
      next
    end
    begin
      res.body = JSON.generate(Suan.run(lu,code))
    ensure
      gate.unlock
    end
  when ['POST','/stop']
    res.body = '{}'
    server.shutdown
  else
    res.status = 404
    res.body = '{}'
  end
rescue JSON::ParserError, Suan::InputError => e
  res.status = 422
  res.body = JSON.generate(error: e.is_a?(Suan::InputError) ? e.message : '输入格式有误。')
rescue StandardError => e
  warn "试算未成 #{e.class} #{e.message}"
  res.status = 500
  res.body = JSON.generate(error: '试算未成，请查看启动终端。')
end
%w[INT TERM HUP].each { |sig| trap(sig) { server.shutdown } }
puts "算 · 本机试算   #{origin}/"
puts '请保留这个终端。页面点「退出」或在此按 Ctrl+C 收工。'
if ARGV.empty?
  opener = RUBY_PLATFORM.include?('darwin') ? 'open' : 'xdg-open'
  system(opener,origin+'/') || puts('请在浏览器打开上面的网址。')
end
server.start
