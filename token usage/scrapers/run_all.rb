# One-command refresh. Run from Terminal (so OPENROUTER_API_KEY from ~/.zshrc is loaded):
#   ruby scrapers/run_all.rb            # scrape (raw/ + clean/), revenue checks, findings numbers, dashboard
#   ruby scrapers/run_all.rb --build    # also load new data into Token-Tracker_Dec-2026.xlsx and extend its charts
require_relative 'common'

# vercel.rb: cleared by compliance (2026-12-07). Set DISABLE_VERCEL=1 to skip.
SCRIPTS = (%w[or_rankings.rb or_model_activity.rb or_providers.rb or_keyed.rb] + (ENV['DISABLE_VERCEL'] == '1' ? [] : %w[vercel.rb]) +
           %w[ramp.rb coding_agents.rb web_misc.rb similarweb.rb sensortower.rb aws_sso.rb ddog_segments.rb or_hyperscalers.rb users_intensity.rb revenue_checks.rb]).freeze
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
  run.('format_workbook.rb')                                         # readable headers, number formats, frozen panes on supporting tabs
  system('osascript', '-e', 'tell application "Microsoft Excel" to close (every workbook whose name is "Token-Tracker_Dec-2026.xlsx") saving yes')
  run.('extend_charts.rb')                                           # charts follow the new last rows (file must be closed)
  system('ruby', File.join(__dir__, 'catchup_charts.rb'), '--apply')  # charts that were already behind their data catch up (contiguous data only)
end
run.('dashboard.rb') if File.exist?(File.join(__dir__, 'dashboard.rb'))

qa = TU.read_csv('_qa_log').select { |r| r['run_date'] == TU::TODAY.iso8601 }
fails = qa.select { |r| r['result'] == 'FAIL' }
puts "\nRun #{TU::TODAY}: #{qa.size} checks, #{fails.size} failed; scripts failed: #{failed.empty? ? 'none' : failed.join(', ')}"
fails.each { |r| puts "  FAIL #{r['source']}: #{r['check']} #{r['detail']}" }
