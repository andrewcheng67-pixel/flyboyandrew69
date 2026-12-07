# Extends chart series ranges after build_workbook.rb appended rows.
# For each [sheet, old_last_row, new_last_row] in raw/<date>/build_log.json, any chart range on that sheet
# that ends exactly at old_last_row is pointed at new_last_row. Edits the saved .xlsx (Excel must have it closed),
# then Excel re-opens and re-saves it so chart caches refresh.
require_relative 'common'
require 'shellwords'
require 'tmpdir'

xlsx = File.join(TU::ROOT, 'Token-Tracker_Dec-2026.xlsx')
# every loader writes its chart extensions to raw/<date>/build_log*.json
ext = Dir[File.join(TU::RAW, 'build_log*.json')].flat_map { |f| JSON.parse(File.read(f))['charts'] || [] }.uniq
changed = 0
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
    File.write(path, xml) if xml != orig
  end
  tmp = xlsx.sub('.xlsx', '.tmp.xlsx')
  File.delete(tmp) if File.exist?(tmp)
  Dir.chdir(dir) { system("zip -q -X -r #{Shellwords.escape(tmp)} '[Content_Types].xml' . -x '.*'") or abort 'zip failed' }
  File.rename(tmp, xlsx)
end
puts "chart range references extended: #{changed}"
