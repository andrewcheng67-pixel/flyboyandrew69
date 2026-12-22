# Extends chart series ranges after build_workbook.rb appended rows.
# For each [sheet, old_last_row, new_last_row] in raw/<date>/build_log.json, any chart range on that sheet
# that ends exactly at old_last_row is pointed at new_last_row. Edits the saved .xlsx (Excel must have it closed),
# then Excel re-opens and re-saves it so chart caches refresh.
require_relative 'common'
require 'shellwords'
require 'tmpdir'
require_relative 'workbook_layout'

# every loader writes its chart extensions to raw/<date>/build_log*.json
ext = Dir[File.join(TU::RAW, 'build_log*.json')].flat_map { |f| JSON.parse(File.read(f))['charts'] || [] }.uniq
changed = 0
[MAIN_XLSX, RAW_XLSX].map { |x| File.join(TU::ROOT, x) }.select { |x| File.exist?(x) }.each do |xlsx|
Dir.mktmpdir do |dir|
  system('unzip', '-q', xlsx, '-d', dir) or abort 'unzip failed'
  Dir[File.join(dir, 'xl', 'charts', 'chart*.xml')].each do |path|
    xml = File.read(path)
    orig = xml.dup
    ext.each do |sheet, old_last, new_last|
      next if old_last.to_i >= new_last.to_i
      name = Regexp.escape(sheet.gsub('&', '&amp;').gsub("'", "''"))
      xml = xml.gsub(/(<c:f>(?:'#{name}'|#{name})!\$[A-Z]{1,3}\$\d+:\$[A-Z]{1,3}\$)#{old_last}(<\/c:f>)/) do
        changed += 1
        "#{Regexp.last_match(1)}#{new_last}#{Regexp.last_match(2)}"
      end
    end
    # caption positions on the peaks-and-dips chart (Excel's scripting cannot set them): peaks above the line, dips below, last one left
    if xml.include?('with the models behind each peak and dip')
      { 6 => 't', 12 => 't', 16 => 'r', 22 => 't', 33 => 't', 42 => 'b', 45 => 't', 49 => 'l' }.each do |i, pos|
        xml = xml.sub(%r{<c:dLbl><c:idx val="#{i}"/>.*?</c:dLbl>}m) { |d| d =~ /<c:dLblPos/ ? d.sub(/<c:dLblPos val="\w+"\/>/, "<c:dLblPos val=\"#{pos}\"/>") : d.sub('<c:showLegendKey', "<c:dLblPos val=\"#{pos}\"/><c:showLegendKey") }
      end
    end
    File.write(path, xml) if xml != orig
  end
  if File.basename(xlsx) == MAIN_XLSX # tab colours: dark blue = in use, light blue = supporting, grey = data
    col = {}; (['Contents'] + FRONT.map(&:first)).each { |t| col[t] = 'FF1F497D' }; SUPPORT.each { |r| col[r[0]] = 'FF1E9BD7' }; DATA.each { |r| col[r[0]] = 'FFBFBFBF' }
    rel = File.read(File.join(dir, 'xl/_rels/workbook.xml.rels')).scan(/<Relationship [^>]*>/).map { |r| [r[/Id="([^"]+)"/, 1], r[/Target="([^"]+)"/, 1]] }.to_h
    File.read(File.join(dir, 'xl/workbook.xml')).scan(/<sheet [^>]*>/).each do |t|
      c = col[t[/name="([^"]+)"/, 1].gsub('&amp;', '&')] or next
      p = File.join(dir, 'xl', rel[t[/r:id="([^"]+)"/, 1]].sub(%r{^/?xl/}, '')); x = File.read(p)
      tag = "<tabColor rgb=\"#{c}\"/>"
      y = if x =~ /<tabColor[^>]*\/>/ then x.sub(/<tabColor[^>]*\/>/, tag)
          elsif x =~ /<sheetPr[^>]*\/>/ then x.sub(/<sheetPr([^>]*)\/>/) { "<sheetPr#{Regexp.last_match(1)}>#{tag}</sheetPr>" }
          elsif x =~ /<sheetPr[^>]*>/ then x.sub(/<sheetPr[^>]*>/) { "#{Regexp.last_match(0)}#{tag}" }
          else x.sub(/(<worksheet[^>]*>)/) { "#{Regexp.last_match(1)}<sheetPr>#{tag}</sheetPr>" } end
      File.write(p, y) if y != x
    end
  end
  tmp = xlsx.sub('.xlsx', '.tmp.xlsx')
  File.delete(tmp) if File.exist?(tmp)
  Dir.chdir(dir) { system("zip -q -X -r #{Shellwords.escape(tmp)} '[Content_Types].xml' . -x '.*'") or abort 'zip failed' }
  File.rename(tmp, xlsx)
end
end
puts "chart range references extended: #{changed}"
