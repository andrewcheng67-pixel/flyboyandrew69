# Weekly version of Peter's "OR: Tokens processed per month (B)" chart: OpenAI vs Anthropic tokens per week on
# OpenRouter, stacked area, Bernstein format. Writes/rebuilds the tab "Weekly OpenAI vs Anthropic" in
# Token-Tracker_Dec-2026.xlsx (static values from clean/lab_weekly_spliced.csv, complete weeks from Jan-2026) and
# exports exports/weekly_openai_anthropic.png. Mac only (Excel via AppleScript). Back up the workbook first.
# Usage: ruby scrapers/load_weekly_lab_chart.rb   (re-run after a refresh to update it; it is not part of --build)
require_relative 'common'
require 'shellwords'
require 'date'

WB = 'Token-Tracker_Dec-2026.xlsx'
SHEET = 'Weekly OpenAI vs Anthropic'
START = '2026-01-05'
PNG = File.join(TU::ROOT, 'exports', 'weekly_openai_anthropic.png')

def osa(script)
  f = File.join(TU::RAW, 'weekly_lab_chart.applescript')
  File.write(f, script)
  out = `osascript #{Shellwords.escape(f)} 2>&1`
  raise "AppleScript failed: #{out[0, 300]}" unless $?.success?
  out.strip
end
def q(s) '"' + s.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"') + '"' end

w = Hash.new { |h, k| h[k] = Hash.new(0.0) }
TU.read_csv('lab_weekly_spliced').each { |r| w[r['week_start']][r['author']] += r['tokens'].to_f if %w[openai anthropic].include?(r['author']) }
last_complete = TU::TODAY - TU::TODAY.cwday - 6 # Monday of the last full Mon-Sun week
weeks = w.keys.sort.select { |k| k >= START && Date.parse(k) <= last_complete }
rows = weeks.map { |k| ["'" + Date.parse(k).strftime('%-m/%-d/%Y'), (w[k]['openai'] / 1e9).round(0), (w[k]['anthropic'] / 1e9).round(0)] }
list = '{' + ([['Week starting', 'OpenAI', 'Anthropic']] + rows).map { |r| '{' + r.map { |v| v.is_a?(Numeric) ? v.to_s : q(v) }.join(', ') + '}' }.join(', ') + '}'
last = rows.size + 4

wb_path = File.join(TU::ROOT, WB)
osa(%(tell application "Microsoft Excel" to open POSIX file #{q(wb_path)})) unless osa(%(tell application "Microsoft Excel" to get name of every workbook)).include?(WB)
osa(<<~AS)
  tell application "Microsoft Excel"
    set display alerts to false
    set wb to workbook #{q(WB)}
    try
      delete worksheet #{q(SHEET)} of wb
    end try
    set ws to make new worksheet at end of wb
    set name of ws to #{q(SHEET)}
    set display alerts to true
    set value of range "A1" of ws to "OpenRouter tokens per week, OpenAI vs Anthropic (billions). Weekly version of the monthly 'OR: Tokens processed per month (B)' chart. Complete Mon-Sun weeks; week = OpenRouter week starting Monday."
    set value of range "A2" of ws to "Source: OpenRouter, Bernstein analysis. Data: clean/lab_weekly_spliced.csv (same as Data_OR_Lab_Weekly_Long, cols F-G). Built by scrapers/load_weekly_lab_chart.rb through week of #{weeks.last}."
    set value of range "A4:C#{last}" of ws to #{list}
    set bold of font object of range "A4:C4" of ws to true
    set number format of range "B5:C#{last}" of ws to "#,##0"
    set column width of range "A:A" of ws to 14
    set ws to worksheet #{q(SHEET)} of wb
    activate object ws
    set lp to (left position of range "E4" of ws)
    set tp to (top of range "E4" of ws)
    set co to make new chart object at end of ws with properties {left position:lp, top:tp, width:420, height:340}
    set ch to chart of co
    set source data ch source (range "A4:C#{last}" of ws) plot by by columns
    set chart type of ch to area stacked
    set has title of ch to true
    set caption of chart title of ch to "OR: Tokens processed per week (B)"
    set has legend of ch to true
    set position of legend object of ch to legend position bottom
    try
      set has major gridlines of (get axis ch axis type value axis which axis primary axis) to false
    end try
    set color of interior object of series 1 of ch to {31, 73, 125}
    set color of interior object of series 2 of ch to {30, 155, 215}
    set name of font object of chart area object of ch to "Arial"
    set font size of font object of chart area object of ch to 8
    set font size of font object of chart title of ch to 11
    set bold of font object of chart title of ch to true
    try
      set number format of tick labels of (get axis ch axis type value axis which axis primary axis) to "#,##0"
      set tick label spacing of (get axis ch axis type category axis which axis primary axis) to 4
    end try
    copy picture co appearance screen format picture
    save wb
  end tell
  set d to (the clipboard as «class PNGf»)
  set f to open for access (POSIX file #{q(PNG)}) with write permission
  set eof f to 0
  write d to f
  close access f
AS
puts "#{SHEET}: #{rows.size} weeks #{weeks.first}..#{weeks.last}; last week OpenAI #{rows.last[1]}B, Anthropic #{rows.last[2]}B -> #{File.basename(PNG)}"
# numbers become links to the data tabs, and the new tab goes back to its place at the front
system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'link_workbook.rb')) && system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'organize_workbook.rb'))
