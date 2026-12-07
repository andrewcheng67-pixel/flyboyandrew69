# Standalone Excel export of the Amplifying coding-agent data (to share with the team).
# Output: exports/Amplifying_Coding_Agent_PRs_<date>.xlsx
require_relative 'common'
require 'shellwords'

OUT = File.join(TU::ROOT, 'exports', "Amplifying_Coding_Agent_PRs_#{TU::TODAY.iso8601}.xlsx")
FileUtils.mkdir_p(File.dirname(OUT))
NAME = File.basename(OUT)

def q(s) '"' + s.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"') + '"' end
def cn(n) s = ''; while n > 0; n, r = (n - 1).divmod(26); s = (65 + r).chr + s; end; s end
def v(x) x.nil? || x == '' ? '""' : (x.is_a?(Numeric) ? (x == x.to_i ? x.to_i.to_s : x.to_s) : (x.to_s =~ /\A\d+\z/ ? x.to_s : q(x))) end
def osa(script)
  f = File.join(TU::RAW, 'export_amp.applescript')
  File.write(f, script)
  out = `osascript #{Shellwords.escape(f)} 2>&1`
  raise out[0, 300] unless $?.success?
  out
end
def tell(body) osa("tell application \"Microsoft Excel\"\nset wb to workbook #{q(NAME)}\n#{body}\nend tell") end
def write(ws, row, matrix)
  w = matrix.map(&:size).max
  matrix.each_slice(40).with_index do |chunk, k|
    r0 = row + k * 40
    data = '{' + chunk.map { |r| '{' + (r + [nil] * (w - r.size)).map { |x| v(x) }.join(',') + '}' }.join(',') + '}'
    tell("set value of range #{q("A#{r0}:#{cn(w)}#{r0 + chunk.size - 1}")} of worksheet #{q(ws)} of wb to #{data}")
  end
end
def fmt(ws, hdr_row, ncols, nrows, date_col: true)
  last = hdr_row + nrows
  tell(<<~AS)
    set s to worksheet #{q(ws)} of wb
    set bold of font object of range #{q("A#{hdr_row}:#{cn(ncols)}#{hdr_row}")} of s to true
    set bold of font object of range "A1" of s to true
    set number format of range #{q("B#{hdr_row + 1}:#{cn(ncols)}#{last}")} of s to "#,##0"
    #{date_col ? "set number format of range #{q("A#{hdr_row + 1}:A#{last}")} of s to \"yyyy-mm-dd\"" : ''}
    set column width of range #{q("A:A")} of s to 14
    set column width of range #{q("B:#{cn(ncols)}")} of s to 14
    set wrap text of range #{q("A#{hdr_row}:#{cn(ncols)}#{hdr_row}")} of s to true
  AS
end

# ---- data ----
agents = TU.read_csv('amplifying_agent_prs_weekly')
last = agents.map { |r| r['week_ending'] }.max
from = (Date.parse(last) << 6).iso8601
win = agents.select { |r| r['week_ending'] > from }
weeks = win.map { |r| r['week_ending'] }.uniq.sort
by = win.group_by { |r| [r['week_ending'], r['agent']] }
val = ->(w, a, f) { (x = (by[[w, a]] || []).first) && x[f].to_s != '' ? x[f].to_i : nil }
rank = ->(f) { win.group_by { |r| r['agent'] }.map { |a, rs| [a, rs.sum { |r| r[f].to_f }] }.select { |_, s| s > 0 }.sort_by { |_, s| -s }.map(&:first) }
pr_a = rank.('prs')
cm_a = rank.('commits')
pr_m = weeks.map { |w| [w] + pr_a.map { |a| val.(w, a, 'prs') } + [pr_a.sum { |a| val.(w, a, 'prs').to_i }] }
cm_m = weeks.map { |w| [w] + cm_a.map { |a| val.(w, a, 'commits') } }
share_m = pr_m.map { |r| t = r[-1].to_f; [r[0]] + r[1...-1].map { |x| x && t > 0 ? (x / t).round(4) : nil } }

daily = TU.read_csv('amplifying_pr_daily').select { |r| r['date'] > from }
d_agents = ['Claude Code', 'Codex', 'Cursor agents', 'Copilot agent', 'Devin', 'Jules']
dby = daily.group_by { |r| r['date'] }
d_m = dby.keys.sort.map { |d| [d] + d_agents.map { |a| (x = dby[d].find { |r| r['agent'] == a }) && x['prs'].to_s != '' ? x['prs'].to_i : nil } }

long = agents.sort_by { |r| [r['week_ending'], r['agent']] }.map { |r| [r['week_ending'], r['agent'], r['agent_slug'], r['prs'] && r['prs'] != '' ? r['prs'].to_i : nil, r['commits'] && r['commits'] != '' ? r['commits'].to_i : nil, r['value_status']] }

readme = [
  ['Amplifying coding-agent activity on public GitHub'],
  [],
  ['Prepared', TU::TODAY.iso8601],
  ['Source', 'amplifying.ai/coding-agents: the "Agent-Marked PRs Over Time" chart (Trends page) and each agent\'s own page'],
  ['Coverage', "All tracked agents, weekly; last 6 months shown in the main tabs (week ending #{weeks.first} to #{weeks.last}). Full history from Feb-2025 is in 'All weeks (long)'."],
  ['Measure', 'Pull requests (and commits) on public GitHub attributed to each coding agent. Output visible through the agent\'s own bot or workflow is exact; output measured through declared attribution is an estimate (per Amplifying).'],
  ['Week convention', 'Weeks end on Sunday (Amplifying\'s labels).'],
  [],
  ['Tabs'],
  ['Weekly PRs by agent', 'Agent-marked PRs per week, all agents with any PRs in the window, plus total'],
  ['Weekly PR share', 'Each agent\'s share of that week\'s total PRs'],
  ['Weekly commits by agent', 'Commits per week; some agents are tracked mainly via commits (e.g. Codebuff, Gemini CLI, Mistral Vibe Code)'],
  ['Daily PRs (Trends chart)', 'Daily PRs for the 6 agents on the Trends chart (daily series starts 2026-05-11)'],
  ['All weeks (long)', 'Every agent, every week since Feb-2025, in long format (filter/pivot friendly)'],
  [],
  ['Caveats'],
  ['1', 'Weeks ending 2026-10-18 and 2026-10-25: Amplifying shows data for only 12 of 31 agents. Blank cells are missing data, not zero.'],
  ['2', 'GitHub Copilot (~30K -> 170 PRs/week) and Jules (~55K -> 9) dropped sharply mid-2026, most likely a change in how Amplifying attributes PRs rather than real usage. Check Amplifying\'s methodology page before using.'],
  ['3', 'ZCode published duplicate Monday-dated values for a few weeks in Jun-Jul 2026; the Sunday series (consistent with all other agents) is kept.'],
  ['4', 'DeepSeek Harness, Pi, Windsurf and Augment Code have Amplifying pages but no weekly PR series.'],
  ['5', 'Claude Code weekly PRs match the Trends-chart series exactly for all 95 weeks (cross-check).']
]

# ---- build workbook ----
File.delete(OUT) if File.exist?(OUT)
osa(<<~AS)
  tell application "Microsoft Excel"
    set display alerts to false
    set nb to make new workbook
    save workbook as nb filename (POSIX file #{q(OUT)} as text) file format Excel XML file format
  end tell
AS
tabs = ['README', 'Weekly PRs by agent', 'Weekly PR share', 'Weekly commits by agent', 'Daily PRs (Trends chart)', 'All weeks (long)']
tell("set name of worksheet 1 of wb to \"README\"")
tabs[1..-1].each { |t| tell("set ns to make new worksheet at end of wb\nset name of ns to #{q(t)}") }
# remove any default extra sheets
tell("repeat while (count of worksheets of wb) > #{tabs.size}\ndelete worksheet (#{tabs.size} + 1) of wb\nend repeat") rescue nil

write('README', 1, readme)
tell('set column width of range "A:A" of worksheet "README" of wb to 26
set column width of range "B:B" of worksheet "README" of wb to 120
set wrap text of range "B1:B30" of worksheet "README" of wb to true
set bold of font object of range "A1" of worksheet "README" of wb to true
set bold of font object of range "A9" of worksheet "README" of wb to true
set bold of font object of range "A16" of worksheet "README" of wb to true')

title = ->(t) { [[t], []] }
write('Weekly PRs by agent', 1, title.("Agent-marked PRs per week (public GitHub), by agent - week ending #{weeks.first} to #{weeks.last}") + [['Week ending'] + pr_a + ['Total']] + pr_m)
fmt('Weekly PRs by agent', 3, pr_a.size + 2, pr_m.size)
write('Weekly PR share', 1, title.('Share of weekly agent-marked PRs') + [['Week ending'] + pr_a] + share_m)
fmt('Weekly PR share', 3, pr_a.size + 1, share_m.size)
tell("set number format of range #{q("B4:#{cn(pr_a.size + 1)}#{3 + share_m.size}")} of worksheet \"Weekly PR share\" of wb to \"0.0%\"")
write('Weekly commits by agent', 1, title.('Agent-attributed commits per week (public GitHub), by agent') + [['Week ending'] + cm_a] + cm_m)
fmt('Weekly commits by agent', 3, cm_a.size + 1, cm_m.size)
write('Daily PRs (Trends chart)', 1, title.("Daily agent-marked PRs - 6 agents on Amplifying's Trends chart (#{d_m.first&.first} to #{d_m.last&.first})") + [['Date'] + d_agents] + d_m)
fmt('Daily PRs (Trends chart)', 3, d_agents.size + 1, d_m.size)
write('All weeks (long)', 1, title.('All agents, all weeks (Feb-2025 onward), long format') + [['Week ending', 'Agent', 'Agent slug', 'PRs', 'Commits', 'Value status']] + long)
fmt('All weeks (long)', 3, 6, long.size)
tell("set number format of range \"B4:C#{3 + long.size}\" of worksheet \"All weeks (long)\" of wb to \"@\"\nset number format of range \"F4:F#{3 + long.size}\" of worksheet \"All weeks (long)\" of wb to \"@\"")
# freeze header rows/first column
tabs[1..-1].each do |t|
  tell("activate object worksheet #{q(t)} of wb\nset freeze panes of active window to false\nselect range \"B4\" of worksheet #{q(t)} of wb\nset freeze panes of active window to true") rescue nil
end
tell("activate object worksheet \"README\" of wb\nsave wb\nclose wb saving yes")
puts "wrote #{OUT}: #{weeks.size} weeks, #{pr_a.size} PR agents, #{cm_a.size} commit agents, #{d_m.size} daily rows, #{long.size} long rows"
