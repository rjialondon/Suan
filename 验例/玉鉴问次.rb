# encoding: utf-8
# 仅核本地底稿的题、答、术位置。公式与数值交道码。
root=File.expand_path('..',__dir__)
book=File.readlines(File.join(root,"文本底稿/四元玉鉴.md"),encoding:"UTF-8")
gates = [
 [49,4,'四象細草假令'], [75,18,'直段求源'],[155,18,'混積問元'],[235,9,'端匹互隱'],
 [279,6,'廩粟回求'],[311,7,'商功修築'],[355,13,'和分索隱'],
 [413,2,'如意混和'],[427,9,'方圓交錯'],[481,14,'三率究圓'],[533,20,'明積演段'],
 [617,8,'句股測望'],[663,12,'或問歌彖'],[723,7,'茭草形段'],[751,7,'箭積交參'],
 [779,19,'撥換截田'],[877,5,'如像招數'],[913,20,'果垛疊藏'],[1003,19,'鎖套吞容'],
 [1093,8,'方程正負'],[1145,13,'雜範類會'],[1205,12,'兩儀合轍'],[1251,21,'左右逢元'],
 [1339,11,'三才變通'],[1399,6,'四象朝元']
]
# 一行会兼有前术末和后问首，逐个字符定位。歌题不强求“今有”。
song = [665,669,675,679,683,691,695,699,705,711,715,719]
items=[]
gates.each_with_index do |(first,n,title),i|
  head=book[(i==0 ? 47 : first)-1]
  raise "门名偏移 #{title}" unless head.include?(title)
  stop=gates[i+1] ? gates[i+1][0]-1 : book.size
  hits=[]
  (first..stop).each do |line|
    txt=book[line-1]
    if title=='或問歌彖'
      next unless song.include?(line)
      hits << [line,0]
    else
      txt.scan(/今有/){hits << [line,Regexp.last_match.begin(0)]}
    end
  end
  raise "#{title} #{hits.size}/#{n}" if hits.size!=n
  items << [title, hits, i]
end
starts=items.flat_map{|_,hits,_|hits}
raise '总数' unless starts.size==288 && book.join.scan("答曰").size==289
rows=[]
count=0
items.each do |title,hits,i|
  heading=i==0 ? "卷首 · 四象細草假令" : "#{i<=6 ? '上' : (i<=16 ? '中' : '下')} · #{title}"
  rows << "### #{heading}（#{hits.size} 问）" << "" << "| 总次 | 本门 | 问首摘字 | 问 | 答 | 草或术 |" << "|---:|---:|---|---:|---:|---:|"
  hits.each_with_index do |(start,off),j|
    limit,clip=starts[count+1] || [book.size+1,0]
    count+=1
    pairs=[]
    (start..[limit,book.size].min).each do |line|
      part=book[line-1]
      part=part[0...clip] if line==limit
      part=part[off..-1] if line==start
      # 907 行另有「或問還原」，并在本题下面。
      part=part.split("（或問還原",2).first.to_s if line==907
      pairs << [line,part]
    end
    words=pairs.map(&:last).join
    raise "答数有异 #{start}" unless words.scan("答曰").size==1
    answer=pairs.find{|l,t| t.include?("答曰")}.first
    method=pairs.find{|l,t| t.include?(i==0 ? "草曰" : "術曰")}
    raise "未见术 #{start}" unless method
    excerpt=words.split('答曰').first.delete("\n")[0,20]
    anchor=[start,answer,method.first].map{|l|"[#{l}](../文本底稿/四元玉鉴.md#L#{l})"}
    rows << "| #{count} | #{j+1} | #{excerpt} | #{anchor.join(' | ')} |"
  end
  rows << ""
end
raise '还原附答失位' unless book[906].include?("（或問還原") && book[906].include?("答曰：兵二萬三千四百人")
body=rows.join("\n").strip+"\n"
target=File.join(root,'验例/四元玉鉴问次.md')
if ARGV==['--列']
  print body
elsif ARGV.empty?
  source=File.read(target,encoding:'UTF-8').split(/^## 逐问定位\n\n/,2)
  raise '玉鉴问次与底稿不合' unless source.size==2 && source.last==body
  puts '四元玉鉴问次  卷首 4，正文 24 门 284，另有还原附答 1 条'
else
  abort '可用 --列 只印问次。'
end
