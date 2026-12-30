# Keeps the main workbook tidy: rebuilds the Contents tab, puts tabs in the order of workbook_layout.rb and colours them
# (dark blue = start here / analysis in use, light blue = supporting, grey = data, no colour = admin).
# Called at the end of run_all.rb --build. A tab not listed in workbook_layout.rb stays at the end and is reported.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nend tell), 'open_org')

names = osa(tell("set r to \"\"\nrepeat with s in (get worksheets of wb)\nset r to r & (name of s) & \"|\"\nend repeat\nreturn r"), 'org_names').split('|')
unless names.include?('Contents')
  osa(tell("set ws to make new worksheet at beginning of wb\nset name of ws to \"Contents\""), 'org_new')
  names.unshift('Contents')
end
missing = MAIN_TABS - names; extra = names - MAIN_TABS
warn "missing tabs: #{missing.join(', ')}" unless missing.empty?
warn "tabs not in workbook_layout.rb (left at the end): #{extra.join(', ')}" unless extra.empty?

# --- Contents ---
link = ->(t) { "=HYPERLINK(\"#'#{t}'!A1\",\"#{t}\")" }
rows = [['AI token usage tracker: contents'], ["Bernstein U.S. SMID-Cap Software. Click a tab name to open it. Data refreshed #{TU::TODAY.strftime('%-d %b %Y')}."], []]
heads = [] ; tabs = []
section = lambda do |title, list|
  rows << [title]; heads << rows.size
  rows << ['Tab', 'What it shows', 'Source', 'Note exhibit', 'Updates']; heads << -rows.size
  list.each { |t, w, s, e, u| rows << [t, w, s, e.to_s.empty? ? nil : (e =~ /\A\d+\z/ ? e.to_i : "'#{e}"), u]; tabs << [rows.size, t] }
  rows << []
end
section.('1. Start here', FRONT); section.('2. Supporting analysis', SUPPORT); section.('3. Data behind the tabs above', DATA); section.('4. Admin', ADMIN)
rows << ['Definitions']; heads << rows.size
[['Request', 'One round trip to a model: everything sent in, and one response back. An agent task can take many requests.'],
 ['Tokens', 'Fresh input + cached input + reasoning + visible output. Cached input is text re-read from earlier steps and is billed at a discount.'],
 ['Week', 'Monday to Sunday, labelled by its Monday unless a tab says otherwise. Complete weeks only.'],
 ['Total tokens', "OpenRouter's official daily totals, all models, from Jan-2025. 2023-24 weeks come from its model chart."],
 ['Scope', 'OpenRouter only, unless the source says otherwise: about 2% of global token use, not the whole market.']].each { |r| rows << r }
rows << []
rows << ['Moved out of this workbook on 22 Dec 2026']; heads << rows.size
rows << [RAW_XLSX, "Live sources that no tab here uses, still refreshed daily: #{RAW_TABS.map { |t| t.sub('Data_', '') }.join(', ')}."]
rows << [ARCHIVE_XLSX, "Full 76-tab version. Tabs that had stopped updating or were not used are only there: #{ARCHIVED.first(17).join(', ')}."]
C = 'Contents'
osa(tell("clear contents (used range of worksheet \"Contents\" of wb)"), 'org_clr') rescue nil
write_block(C, 1, 'A', rows)
b = ["set s to worksheet \"Contents\" of wb"]
tabs.each { |r, t| b << "set formula of range \"A#{r}\" of s to #{q(link.(t))}" }
b << "set name of font object of range \"A1:E#{rows.size}\" of s to \"Arial\"" << "set font size of font object of range \"A1:E#{rows.size}\" of s to 10"
b << "set bold of font object of range \"A1:E#{rows.size}\" of s to false" << "set wrap text of range \"A4:E#{rows.size}\" of s to true"
b << "set vertical alignment of range \"A1:E#{rows.size}\" of s to vertical alignment top" << "set horizontal alignment of range \"A1:E#{rows.size}\" of s to horizontal align left"
b << 'set bold of font object of range "A1" of s to true' << 'set font size of font object of range "A1" of s to 14' << 'set wrap text of range "A1:A2" of s to false'
tabs.each { |r, _| b << "set color of font object of range \"A#{r}\" of s to {31, 73, 125}" }
heads.each do |h|
  if h > 0
    b << "set bold of font object of range \"A#{h}\" of s to true" << "set font size of font object of range \"A#{h}\" of s to 11" << "set wrap text of range \"A#{h}\" of s to false"
  else
    b << "set bold of font object of range \"A#{-h}:E#{-h}\" of s to true" << "set color of interior object of range \"A#{-h}:E#{-h}\" of s to {231, 236, 245}"
  end
end
{ 'A' => 34, 'B' => 70, 'C' => 28, 'D' => 13, 'E' => 36 }.each { |c, w| b << "set column width of range \"#{c}:#{c}\" of s to #{w}" }
b << "autofit (rows of range \"A4:E#{rows.size}\" of s)"
osa(tell(b.join("\n")), 'org_fmt')

osa(tell("set number format of range \"A5:A1000\" of worksheet \"Open Closed\" of wb to \"m/d/yyyy\""), 'org_oc')

# --- order (colours are set by extend_charts.rb: Excel's AppleScript has no tab-colour property) ---
want = MAIN_TABS - missing
(names.reject { |n| extra.include?(n) } == want) || want.reverse_each { |t| osa(tell("move worksheet #{q(t)} of wb to before sheet 1 of wb"), 'org_mv') }
# Peter hid the Contents tab (29-Dec-2026): leave it hidden and open on Weekly Summary
osa(tell("activate object wb\ntry\nactivate object worksheet \"Contents\" of wb\nset display gridlines of active window to false\nselect range \"A1\" of worksheet \"Contents\" of wb\non error\nactivate object worksheet \"Weekly Summary\" of wb\nend try\nsave wb"), 'org_save')
puts "organized: #{want.size} tabs, #{extra.size} unlisted"
