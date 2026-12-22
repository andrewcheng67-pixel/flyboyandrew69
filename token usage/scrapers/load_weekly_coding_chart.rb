# Peter's "Token Usage for Coding Tasks vs. Agent PR Commits" chart, weekly from Jan-2026, Bernstein format.
#   Left axis:  OpenRouter tokens of apps in OpenRouter's "Coding" app category (sum of ranked apps, up to 100/week),
#               clean/or_coding_apps_weekly.csv (keyed app-rankings dataset, category=coding), billions.
#   Right axis: GitHub pull requests attributed to AI coding agents (~31 agents), Amplifying
#               (amplifying.ai/coding-agents/trends), clean/amplifying_agent_prs_weekly.csv, thousands.
#   Weeks: OpenRouter week starting Monday; PRs for the Mon-Sun week ending the following Sunday.
# Writes/rebuilds the tab "Weekly Coding vs Agent PRs" in Token-Tracker_Dec-2026.xlsx and exports
# exports/weekly_coding_vs_agent_prs.png. Mac only (Excel via AppleScript). Back up the workbook first.
# Usage: ruby scrapers/load_weekly_coding_chart.rb   (re-run after a refresh to update it; not part of --build)
require_relative 'common'
require 'shellwords'
require 'date'

WB = 'Token-Tracker_Dec-2026.xlsx'
SHEET = 'Weekly Coding vs Agent PRs'
START = '2026-01-05'
PNG = File.join(TU::ROOT, 'exports', 'weekly_coding_vs_agent_prs.png')

def osa(script)
  f = File.join(TU::RAW, 'weekly_coding_chart.applescript')
  File.write(f, script)
  out = `osascript #{Shellwords.escape(f)} 2>&1`
  raise "AppleScript failed: #{out[0, 300]}" unless $?.success?
  out.strip
end
def q(s) '"' + s.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"') + '"' end

tok = Hash.new(0.0); TU.read_csv('or_coding_apps_weekly').each { |r| tok[r['week_start']] += r['total_tokens'].to_f }
pr = Hash.new(0.0); TU.read_csv('amplifying_agent_prs_weekly').each { |r| pr[r['week_ending']] += r['prs'].to_f }
last_complete = TU::TODAY - TU::TODAY.cwday - 6
weeks = tok.keys.sort.select { |k| k >= START && Date.parse(k) <= last_complete }
rows = weeks.map { |k| ["'" + Date.parse(k).strftime('%-m/%-d/%Y'), (tok[k] / 1e9).round(0), (p = pr[(Date.parse(k) + 6).iso8601]) > 0 ? (p / 1e3).round(0) : nil] } # PRs blank until Amplifying publishes that week
list = '{' + ([['Week starting', 'OpenRouter Token (B) - left', 'Agent PR (K) - right']] + rows).map { |r| '{' + r.map { |v| v.nil? ? q("") : (v.is_a?(Numeric) ? v.to_s : q(v)) }.join(', ') + '}' }.join(', ') + '}'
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
  end tell
AS
osa(<<~AS)
  tell application "Microsoft Excel"
    set wb to workbook #{q(WB)}
    set ws to worksheet #{q(SHEET)} of wb
    activate object ws
    set value of range "A1" of ws to "Weekly tokens of coding apps on OpenRouter (billions, left) vs GitHub pull requests by AI coding agents (thousands, right). OpenRouter week starting Monday; PRs for the same Mon-Sun week."
    set value of range "A2" of ws to "Source: OpenRouter (app rankings, Coding category), Amplifying (amplifying.ai), Bernstein analysis. Tokens = sum of ranked coding apps, not all coding usage. Built by scrapers/load_weekly_coding_chart.rb through week of #{weeks.last}."
    set value of range "A4:C#{last}" of ws to #{list}
    set bold of font object of range "A4:C4" of ws to true
    set number format of range "B5:C#{last}" of ws to "#,##0"
    set column width of range "A:A" of ws to 14
    set lp to (left position of range "E4" of ws)
    set tp to (top of range "E4" of ws)
    set co to make new chart object at end of ws with properties {left position:lp, top:tp, width:420, height:360}
    set ch to chart of co
    set source data ch source (range "A4:C#{last}" of ws) plot by by columns
    set chart type of ch to line chart
    set axis group of series 2 of ch to secondary axis
    set has title of ch to true
    set caption of chart title of ch to "Token Usage for Coding Tasks vs. Agent PR Commits"
    set has legend of ch to true
    set position of legend object of ch to legend position bottom
    try
      set has major gridlines of (get axis ch axis type value axis which axis primary axis) to false
    end try
    set weight of border of series 1 of ch to border weight medium
    set color of border of series 1 of ch to {30, 155, 215}
    set weight of border of series 2 of ch to border weight thick
    set color of border of series 2 of ch to {31, 73, 125}
    set name of font object of chart area object of ch to "Arial"
    set font size of font object of chart area object of ch to 8
    set font size of font object of chart title of ch to 11
    set bold of font object of chart title of ch to false
    try
      set number format of tick labels of (get axis ch axis type value axis which axis primary axis) to "#,##0"
      set number format of tick labels of (get axis ch axis type value axis which axis secondary axis) to "#,##0"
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
puts "#{SHEET}: #{rows.size} weeks #{weeks.first}..#{weeks.last}; last week #{rows.last[1]}B tokens, #{rows.last[2] || "n/a"}K PRs -> #{File.basename(PNG)}"
# numbers become links to the data tabs, and the new tab goes back to its place at the front
system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'link_workbook.rb')) && system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'organize_workbook.rb'))
