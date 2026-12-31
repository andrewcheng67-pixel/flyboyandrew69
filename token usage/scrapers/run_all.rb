# One-command refresh. Run from Terminal (so OPENROUTER_API_KEY from ~/.zshrc is loaded):
#   ruby scrapers/run_all.rb            # scrape (raw/ + clean/), revenue checks, findings numbers, dashboard
#   ruby scrapers/run_all.rb --build    # also load new data into Token-Tracker_Dec-2026.xlsx and extend its charts
require_relative 'common'

# vercel.rb: cleared by compliance (2026-12-07). Set DISABLE_VERCEL=1 to skip.
SCRIPTS = (%w[or_rankings.rb or_request_categories.rb or_model_activity.rb or_providers.rb or_keyed.rb] + (ENV['DISABLE_VERCEL'] == '1' ? [] : %w[vercel.rb]) +
           %w[ramp.rb coding_agents.rb web_misc.rb similarweb.rb sensortower.rb aws_sso.rb ddog_segments.rb or_hyperscalers.rb users_intensity.rb weekly_drivers.rb anthropic_or_price.rb model_launches.rb revenue_checks.rb]).freeze
failed = []
run = lambda do |s|
  puts "\n=== #{s}"
  ok = system('ruby', File.join(__dir__, s))
  failed << s unless ok
  ok
end
SCRIPTS.each { |s| run.(s) }
system('ruby', File.join(__dir__, 'analysis.rb'), out: File::NULL)
if ARGV.include?('--build')
  run.('build_workbook.rb')                                          # appends rows; leaves the workbook open and saved
  run.('load_keyed.rb') unless ENV['OPENROUTER_API_KEY'].to_s.empty? # official totals, coding agents
  run.('load_amplifying_agents.rb')                                  # rebuilds the Amplifying tab, then closes the workbook
  run.('load_similarweb.rb')                                         # OpenAI/Anthropic web-traffic tabs + Data_Similarweb (from inputs/similarweb exports)
  run.('load_history_tabs.rb')                                       # Datadog segment tables + long lab/open-closed history (Data_DDOG_*, Data_OR_*_Long)
  run.('keep_peter_soai.rb')                                         # Peter's own formulas and chart on Data_SoAI_Coding_Labs
  run.('format_workbook.rb')                                         # readable headers, number formats, frozen panes on supporting tabs
  run.('load_weekly_tabs.rb')                                        # Weekly Summary, Open vs Closed Drivers, Coding Split, Price and Spend: adds new weeks
  run.('load_model_launches.rb')                                     # Model Launches: launch pace, time to peak, other closed-weight labs
  run.('load_closed_share_labs.rb')                                  # Weekly Total Token BH:BM: closed-weight share with Meta and TypeSafe separate
  run.('load_model_mix.rb')                                          # Heavy-Mid-Light Mix: token split by model tier
  run.('load_model_replacement.rb')                                  # Model Replacement: each lab's tokens by model
  run.('load_model_prices.rb')                                       # Model Replacement: list price per model over time (inputs/model_list_prices.csv)
  run.(%q(load_jevons.rb))                                             # Price and Spend AC on: Jevons multiplier (Robin Zhu method)
  run.('load_revenue_signal.rb')                                     # Tokens vs Revenue: lab revenue vs. tokens, tokens x price, web and app
  run.('link_workbook.rb')                                           # typed numbers -> formulas pointing at the data tabs; checks the note exhibits
  run.('organize_workbook.rb')                                       # Contents tab, tab order and colours (workbook_layout.rb)
  %w[Token-Tracker_Dec-2026.xlsx Token-Tracker_Raw-Data_Dec-2026.xlsx].each { |x| system('osascript', '-e', "tell application \"Microsoft Excel\" to close (every workbook whose name is \"#{x}\") saving yes") }
  run.('extend_charts.rb')                                           # charts follow the new last rows (file must be closed)
  %w[Token-Tracker_Dec-2026.xlsx Token-Tracker_Raw-Data_Dec-2026.xlsx].each { |x| system('ruby', File.join(__dir__, 'catchup_charts.rb'), '--apply', "--file=#{x}") }  # charts that were already behind their data catch up (contiguous data only)
end
run.('dashboard.rb') if File.exist?(File.join(__dir__, 'dashboard.rb'))

qa = TU.read_csv('_qa_log').select { |r| r['run_date'] == TU::TODAY.iso8601 }
fails = qa.select { |r| r['result'] == 'FAIL' }
puts "\nRun #{TU::TODAY}: #{qa.size} checks, #{fails.size} failed; scripts failed: #{failed.empty? ? 'none' : failed.join(', ')}"
fails.each { |r| puts "  FAIL #{r['source']}: #{r['check']} #{r['detail']}" }
