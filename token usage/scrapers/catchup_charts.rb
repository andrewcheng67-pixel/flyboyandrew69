# Catch-up for charts that were already behind their data (extend_charts.rb only moves ranges that end exactly at the
# row a loader appended after, so charts left short in the original workbook never move).
# For each chart: every vertical series range (>3 rows) is checked for how many rows of data continue directly below
# its end in the same column (contiguous filled cells). The chart moves by the smallest such amount over all its
# ranges, so every series stays aligned and nothing runs into a blank or into another block.
# Default = dry run (prints the plan, with the label in column A at the old and new end). --apply edits the .xlsx
# (Excel must have it closed). --skip=chartN,chartM leaves those charts as they are. --force=chartN:rows moves a chart
# by a set number of rows (for charts whose series have gaps, e.g. a lab with no data for some days).
require_relative 'common'
require 'shellwords'
require 'tmpdir'

xlsx = File.join(TU::ROOT, (ARGV.find { |a| a.start_with?('--file=') } || '--file=Token-Tracker_Dec-2026.xlsx').sub('--file=', ''))
apply = ARGV.include?('--apply')
force = (ARGV.find { |a| a.start_with?('--force=') } || '--force=').sub('--force=', '').split(',').map { |x| c, n = x.split(':'); [c, n.to_i] }.to_h
skip = (ARGV.find { |a| a.start_with?('--skip=') } || '--skip=').sub('--skip=', '').split(',')
plan = []
Dir.mktmpdir do |dir|
  system('unzip', '-q', xlsx, '-d', dir) or abort 'unzip failed'
  wb = File.read(File.join(dir, 'xl/workbook.xml')); rels = File.read(File.join(dir, 'xl/_rels/workbook.xml.rels'))
  rid = rels.scan(/<Relationship [^>]*>/).map { |r| [r[/Id="([^"]+)"/, 1], r[/Target="([^"]+)"/, 1]] }.to_h
  sheets = wb.scan(/<sheet [^>]*>/).map { |s| [s[/name="([^"]+)"/, 1].gsub('&amp;', '&').gsub('&apos;', "'"), rid[s[/r:id="([^"]+)"/, 1]].sub(%r{^/?xl/}, '')] }.to_h
  ss = File.read(File.join(dir, 'xl/sharedStrings.xml')).scan(%r{<si>(.*?)</si>}m).map { |x| x[0].scan(%r{<t[^>]*>([^<]*)</t>}).join }
  cells = Hash.new do |h, sh|
    h[sh] = File.read(File.join(dir, 'xl', sheets[sh])).scan(/<c r="([A-Z]+\d+)"([^>]*?)(?:\/>|>(.*?)<\/c>)/m).map do |r, a, b|
      v = b && b[%r{<v>([^<]*)</v>}, 1]
      v = ss[v.to_i] if v && a.include?('t="s"')
      v = nil if ['', 'n/a'].include?(v.to_s.strip) || a.include?('t="e"')
      [r, v]
    end.to_h
  end
  Dir[File.join(dir, 'xl/charts/chart*.xml')].sort_by { |p| p[/\d+/].to_i }.each do |path|
    cname = File.basename(path, '.xml')
    xml = File.read(path)
    next if xml[%r{<c:title>.*?</c:title>}m].to_s.scan(%r{<a:t>([^<]*)}).join.start_with?("H1'26") # Peter's first-half chart ends in June on purpose
    refs = xml.scan(%r{<c:f>([^<]+)</c:f>}).flatten.uniq.map do |f|
      m = f.gsub('&apos;', "'").gsub('&amp;', '&').match(/\A'?(.+?)'?!\$([A-Z]+)\$(\d+):\$([A-Z]+)\$(\d+)\z/)
      m && m[2] == m[4] && m[5].to_i - m[3].to_i > 3 && sheets[m[1]] ? [f, m[1], m[2], m[5].to_i] : nil
    end
    refs.compact!
    next if refs.empty?
    next if ["Model Launches", "Heavy-Mid-Light Mix", "Share by use case", "Tokens vs Revenue", "Data_SoAI_Coding_Labs"].include?(refs[0][1]) # their loaders set their own chart ranges; the row below is a total
    room = refs.map { |_, sh, col, e| n = 0; n += 1 while cells[sh]["#{col}#{e + n + 1}"]; n }
    delta = force[cname] || room.min
    next if delta.zero?
    _, sh0, _, e0 = refs.first
    plan << { chart: cname, delta: delta, refs: refs.size, sheet: sh0, from: cells[sh0]["A#{e0}"], to: cells[sh0]["A#{e0 + delta}"], skip: skip.include?(cname) }
    next if !apply || skip.include?(cname)
    refs.each do |f, _, col, e|
      xml = xml.gsub("<c:f>#{f}</c:f>", "<c:f>#{f.sub(/\$#{col}\$#{e}\z/, "$#{col}$#{e + delta}")}</c:f>")
      # Filtered charts keep the full range in <c15:fullRef><c15:sqref>; Excel rebuilds <c:f> from it on save, so move it too.
      sheet_part = f[/\A.*!/]
      xml = xml.gsub(%r{<c15:sqref>(#{Regexp.escape(sheet_part)}\$#{col}\$\d+:\$#{col}\$)#{e}</c15:sqref>}) { "<c15:sqref>#{Regexp.last_match(1)}#{e + delta}</c15:sqref>" }
    end
    File.write(path, xml)
  end
  if apply && plan.any? { |p| !p[:skip] }
    tmp = xlsx.sub('.xlsx', '.tmp.xlsx')
    File.delete(tmp) if File.exist?(tmp)
    Dir.chdir(dir) { system("zip -q -X -r #{Shellwords.escape(tmp)} '[Content_Types].xml' . -x '.*'") or abort 'zip failed' }
    File.rename(tmp, xlsx)
  end
end
xd = ->(v) { v.to_s =~ /\A\d{5}(\.0+)?\z/ ? (Date.new(1899, 12, 30) + v.to_i).iso8601 : v.to_s[0, 20] }
plan.each { |p| puts "#{p[:skip] ? 'SKIP ' : ''}#{p[:chart]}: +#{p[:delta]} rows on #{p[:sheet]} (#{p[:refs]} ranges), col A #{xd.(p[:from])} -> #{xd.(p[:to])}" }
puts "#{apply ? 'applied' : 'dry run'}: #{plan.count { |p| !p[:skip] }} charts"
