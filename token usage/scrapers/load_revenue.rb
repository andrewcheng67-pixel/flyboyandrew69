# Loads the harmonized OpenAI/Anthropic revenue figures (inputs/lab_revenue_*.csv) into Token-Tracker_Dec-2026.xlsx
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
sh = 'Monthly Total Token_Lab'
before = osa(tell("return {value of range \"CS17:CS27\" of worksheet #{q(sh)} of wb, value of range \"CW17:CW27\" of worksheet #{q(sh)} of wb}"), 'before')
# Row map: 17=Jan-26 ... 22=Jun, 23=Jul, 24=Aug, 25=Sep, 26=Oct, 27=Nov.  CS=OpenAI ARR ($B, net), CW=Anthropic run-rate ($B, as reported gross)
{ 'CS22' => 28.2, 'CS25' => 50.0, 'CW23' => 65.0, 'CW25' => 71.0, 'CW26' => 81.0 }.each { |c, v| write_block(sh, c[/\d+/].to_i, c[/[A-Z]+/], [[v]]) }
[22, 25].each { |r| set_formula(sh, "CU#{r}", "=+CS#{r}/(CT#{r}/1000)") }
[23, 25, 26].each { |r| set_formula(sh, "CY#{r}", "=+CW#{r}/(CX#{r}/1000)") }
LOG << [sh, 'CS22, CS25, CW23, CW25, CW26 (+ CU/CY ratios)', "Revenue inputs updated (see inputs/lab_revenue_methodology.md). OpenAI Jun-26 changed from $40B to $28.2B net (implied from end-Sep $50B and the reported +77% Q3 growth; the $40B appears to include Azure resale revenue). OpenAI Sep-26 $50B net (FT/CNBC). Anthropic Jul-26 $65B (CNBC/Bloomberg), Sep-30 $71B and Oct-31 $81B (S-1/A-3, verified on EDGAR). Anthropic figures are gross, as Anthropic reports. Before: #{before[0, 200]}"]

# New tab: Data_Lab_Revenue
name = 'Data_Lab_Revenue'
add_data_tab(name, %w[lab period_end reported_usd_bn reported_basis how_derived net_of_channel_usd_bn qoq_growth_net_basis verification],
             TU.read_csv('../inputs/lab_revenue_harmonized').map(&:values),
             'OpenAI vs Anthropic revenue on a comparable basis (net of cloud-partner fees; Anthropic x0.930 = 1 - 44% marketplace share x ~16% fee). Method: inputs/lab_revenue_methodology.md.')

sec = TU.read_csv('../inputs/anthropic_quarterly_revenue_sec')
write_block(name, 13, 'A', [['Anthropic quarterly GAAP revenue (SEC S-1/A-3, unaudited; $M)']] + [%w[quarter_end revenue_usd_m qoq_growth source]] + sec.map(&:values))
r0 = 13 + 2 + sec.size + 2
write_block(name, r0, 'A', [['Exhibits 2/3: QoQ growth in OpenRouter tokens vs. revenue (token growth links to Monthly Total Token_Lab quarterly block)']])
write_block(name, r0 + 1, 'A', [['Quarter', 'Anthropic tokens QoQ', 'Anthropic revenue QoQ (GAAP)', 'OpenAI tokens QoQ', 'OpenAI revenue QoQ (net run-rate)']])
rows = [["Q2'26", 18, 1.44, 0.13], ["Q3'26", 19, 0.47, 0.77]]
rows.each_with_index do |(q, mr, arev, orev), i|
  r = r0 + 2 + i
  write_block(name, r, 'A', [[q]])
  set_formula(name, "B#{r}", "='#{sh}'!DE#{mr}")
  write_block(name, r, 'C', [[arev]])
  set_formula(name, "D#{r}", "='#{sh}'!DC#{mr}")
  write_block(name, r, 'E', [[orev]])
end
write_block(name, r0 + 4, 'A', [['Notes: Anthropic revenue = recognized quarterly revenue (EDGAR). OpenAI = quarter-end run-rate, net basis; Q2 implied from Sep $50B / 1.77 (press-reported, NOT verified - check FT/Bloomberg). Token QoQ = OpenRouter per-lab tokens (Monthly Total Token_Lab DC/DE).']])
cl = sheet_info('Change Log', 'A', 24, 300)
write_block('Change Log', cl + 1, 'A', LOG.each_with_index.map { |(s, rng, w), i| ["R#{i + 1}", s, rng, 'Revenue inputs', w, ''] })
osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'save')
puts osa(tell("return {value of range \"CS17:CY27\" of worksheet #{q(sh)} of wb, value of range \"A#{r0 + 1}:E#{r0 + 3}\" of worksheet #{q(name)} of wb}"), 'chk')
