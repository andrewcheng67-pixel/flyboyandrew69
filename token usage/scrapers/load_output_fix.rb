# One-off, 30-Dec-2026: writes corrected visible output and total tokens for 17-May to 24-Jul (output_fix.rb, via import_sra_history.rb) into "Open Closed" and "Daily Input vs. Output".
# Only the output and total columns are written, after checking that dates, input and requests on the tab match the data. Run note_cost_per_request.rb, note_exhibits.rb and link_workbook.rb too.
require_relative 'build_workbook'
osa(%(tell application "Microsoft Excel"\nset display alerts to false\ntry\nset wb to workbook "#{WB}"\non error\nopen (POSIX file "#{OUT_XLSX}")\nend try\nset calculation to calculation manual\nend tell), 'open_of')
by = TU.read_csv('or_daily_totals_sra').map { |r| [[r['date'], r['segment']], r] }.to_h
dates = (Date.parse('2026-05-17')..Date.parse('2026-07-24')).map(&:iso8601); n = dates.size
col = ->(sh, rng) { osa(tell("set o to \"\"\nrepeat with x in (get value of range \"#{rng}\" of worksheet #{q(sh)} of wb)\nset o to o & (item 1 of x as string) & \"|\"\nend repeat\nreturn o"), 'of_col').split('|') }
[['Open Closed', 5, 1.0, 1.0, [['closed_weight', 'B', 'C', 'F', 'G'], ['open_weight', 'J', 'K', 'N', 'O']]], ['Daily Input vs. Output', 4, 1e9, 1e6, [['text_models', 'B', 'C', 'F', 'G']]]].each do |sh, r0, u, ur, segs|
  z = r0 + n - 1
  ends = [r0, z].map { |r| osa(tell("set y to value of range \"A#{r}\" of worksheet #{q(sh)} of wb\nreturn (year of y as string) & \"-\" & ((month of y) as integer) & \"-\" & (day of y)"), 'of_d').strip }
  abort "stopped: #{sh} dates #{ends}" unless ends == ['2026-5-17', '2026-7-24']
  segs.each do |seg, ci, co, ct, cr|
    v = dates.map { |d| by[[d, seg]] }
    [[ci, 'input_tokens', u], [cr, 'requests', ur]].each do |c, k, un|
      t = col.(sh, "#{c}#{r0}:#{c}#{z}").map(&:to_f)
      bad = t.each_index.reject { |i| (t[i] - v[i][k].to_f / un).abs <= 1e-4 * t[i].abs }
      abort "stopped: #{sh} #{k} does not match on #{bad.size} days (#{dates[bad[0]]})" if bad.any?
    end
    write_block(sh, r0, co, v.map { |x| [x['output_visible_tokens'].to_f / u] }); write_block(sh, r0, ct, v.map { |x| [x['total_tokens'].to_f / u] })
    LOG << [sh, "#{co}#{r0}:#{co}#{z}, #{ct}#{r0}:#{ct}#{z}", 'Visible output before 25-Jul-2026 was overstated in the source file; corrected to OpenRouter official totals (total tokens 2-7% lower)']
  end
end
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'of_save')
puts "output fix loaded: #{n} days"
