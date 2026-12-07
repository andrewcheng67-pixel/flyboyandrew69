# Loads the last 6 months of Amplifying agent-marked PRs + commits (all agents) into Token-Tracker_Dec-2026.xlsx
require_relative 'build_workbook'
osa(<<~AS, 'open')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
    set calculation to calculation manual
  end tell
AS
rows = TU.read_csv('amplifying_agent_prs_weekly')
last = rows.map { |r| r['week_ending'] }.max
from = (Date.parse(last) << 6).iso8601
win = rows.select { |r| r['week_ending'] > from }
weeks = win.map { |r| r['week_ending'] }.uniq.sort
order = ->(f) { win.group_by { |r| r['agent'] }.map { |a, rs| [a, rs.sum { |r| r[f].to_f }] }.select { |_, v| v > 0 }.sort_by { |_, v| -v }.map(&:first) }
by = win.group_by { |r| [r['week_ending'], r['agent']] }
val = ->(w, a, f) { (x = (by[[w, a]] || []).first) && x[f] && x[f] != '' ? x[f].to_f : nil }
pr_agents = order.('prs')
cm_agents = order.('commits')
pr_m = weeks.map { |w| [w] + pr_agents.map { |a| val.(w, a, 'prs') } + [pr_agents.sum { |a| val.(w, a, 'prs').to_f }] }
cm_m = weeks.map { |w| [w] + cm_agents.map { |a| val.(w, a, 'commits') } }
name = 'Data_Amplifying_AgentPRs'
add_data_tab(name, ['Week ending (Sun)'] + pr_agents + ['Total'], pr_m,
             "Amplifying 'Agent-Marked PRs Over Time' - weekly PRs opened on public GitHub, by agent, last 6 months (#{weeks.first}..#{weeks.last}). Source: amplifying.ai/coding-agents/<agent> pages (all agents; the Trends chart shows only 6). Bot/workflow output is exact; declared attribution is an estimate. Sharp drops (e.g. GitHub Copilot, Jules) likely reflect attribution changes at Amplifying, not usage. Weeks ending 2026-10-18 and 10-25 have data for only 12 of 31 agents (source gap - blanks are not zeros).")
r0 = 3 + pr_m.size + 3
write_block(name, r0, 'A', [['Weekly commits by agent (same source; agents tracked mainly via commits, e.g. Codebuff, Gemini CLI, Mistral Vibe)']])
write_block(name, r0 + 1, 'A', [['Week ending (Sun)'] + cm_agents] + cm_m)
cl = sheet_info('Change Log', 'A', 24, 300)
write_block('Change Log', cl + 1, 'A', [['A1', name, "A1:#{cn(cm_agents.size + 1)}#{r0 + 1 + cm_m.size}", 'New data', "Added Amplifying agent-marked PRs and commits for all #{(pr_agents | cm_agents).size} active agents, weekly #{weeks.first}..#{weeks.last} (scrapers/coding_agents.rb). Claude Code matches the Trends-chart series for all 95 weeks.", '']])
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb\nclose wb saving yes"), 'save')
puts "loaded #{weeks.size} weeks; PR agents #{pr_agents.size}, commit agents #{cm_agents.size}"
