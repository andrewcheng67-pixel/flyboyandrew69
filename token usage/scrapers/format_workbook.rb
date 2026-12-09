# Formats the supporting tabs of Token-Tracker_Dec-2026.xlsx (Data_* tabs, Data Status, Change Log, External Link Register):
# readable headers, header styling, frozen panes, number formats (tokens in billions, % shares, $ prices), column widths.
# Safe to re-run; called by run_all.rb after the data is loaded.
require_relative 'build_workbook'

osa(<<~AS, 'fmt_open')
  tell application "Microsoft Excel"
    set display alerts to false
    try
      set wb to workbook "#{WB}"
    on error
      open (POSIX file "#{OUT_XLSX}")
    end try
  end tell
AS
sleep 2
osa('tell application "Microsoft Excel" to set calculation to calculation manual', 'fmt_cm')

NICE = { 'Others' => 'Others', 'anthropic' => 'Anthropic', 'deepseek' => 'DeepSeek', 'google' => 'Google', 'minimax' => 'MiniMax',
         'mistralai' => 'Mistral', 'openai' => 'OpenAI', 'tencent' => 'Tencent', 'z-ai' => 'Z.ai', 'x-ai' => 'xAI', 'xiaomi' => 'Xiaomi',
         'nvidia' => 'NVIDIA', 'moonshotai' => 'Moonshot', 'stepfun' => 'StepFun', 'qwen' => 'Qwen', 'stealth' => 'Stealth (unnamed)',
         'typesafe' => 'Typesafe', 'meta-llama' => 'Meta', 'arcee-ai' => 'Arcee', 'inclusionai' => 'InclusionAI', 'openrouter' => 'OpenRouter',
         'open' => 'Open-weight', 'closed' => 'Closed-weight' }.freeze
RENAME = {
  'period_start' => 'Week start', 'period_end' => 'Week end', 'token_type' => 'Token type', 'token_volume_index' => 'Volume index',
  'token_volume_share' => 'Share of volume', 'token_spend_index' => 'Spend index', 'token_spend_share' => 'Share of spend',
  'usage_date' => 'Date', 'series_key' => 'Series', 'price_per_million' => 'Price per 1M tokens ($)', 'model_maker' => 'Model maker',
  'average_discount_7d' => 'Avg discount (7d)', 'discounted_business_share_7d' => 'Share of businesses discounted (7d)',
  'date_month' => 'Month', 'median_pepm' => 'Median ($/employee/mo)', 'p90_pepm' => 'P90', 'p99_pepm' => 'P99',
  'top_10_percent_median_pepm' => 'Top-10% median', 'top_1_percent_median_pepm' => 'Top-1% median',
  'p99_winsorized_weighted_pepm' => 'Weighted (P99 winsorized)', 'raw_weighted_pepm' => 'Weighted (raw)',
  'snapshot_date' => 'Snapshot date', 'metric' => 'Metric', 'level' => 'Level', 'category' => 'Category', 'task' => 'Task',
  'share' => 'Share', 'window_days' => 'Window (days)', 'group' => 'Group', 'series' => 'Series', 'date' => 'Date',
  'tokens_per_day_trillions' => 'Tokens/day (T)', 'measured_point' => 'Measured?', 'series_is_estimate' => 'Estimated series?',
  'lab' => 'Lab', 'period_end ' => 'Period end', 'reported_usd_bn' => 'Reported ($B)', 'reported_basis' => 'Basis', 'how_derived' => 'How derived',
  'net_of_channel_usd_bn' => 'Net of channel ($B)', 'qoq_growth_net_basis' => 'QoQ (net basis)', 'verification' => 'Verification',
  'quarter_end' => 'Quarter end', 'revenue_usd_m' => 'Revenue ($M)', 'qoq_growth' => 'QoQ growth', 'source' => 'Source'
}.freeze

BILLIONS = '#,##0.0,,," B"'
TRILLIONS = '#,##0.0,,,," T"'
PCT = '0.0%'
INT = '#,##0'

# tab => { hdr: header row, fmt: { columns => number format }, width: { col => width }, wrap: [cols] }
SPEC = {
  'Data_OR_Author_Weekly' => { fmt: { 'B:Z' => TRILLIONS } },
  'Data_OR_OpenClosed_Weekly' => { fmt: { 'B:C' => TRILLIONS } },
  'Data_OR_Daily_Official' => { fmt: { 'B:C' => TRILLIONS } },
  'Data_OR_ContextLen_Weekly' => { fmt: { 'B:F' => TRILLIONS } },
  'Data_OR_Routing_v2' => { fmt: { 'B:D' => TRILLIONS, 'E:E' => PCT } },
  'Data_OR_UseCase_v2' => { fmt: { 'F:F' => PCT, 'G:G' => '0' } },
  'Data_OR_CodingApps_Weekly' => { fmt: { 'B:AE' => '#,##0.0' } },
  'Data_Ramp_TokenTypes' => { fmt: { 'D:D' => '0.00', 'E:E' => PCT, 'F:F' => '0.00', 'G:G' => PCT } },
  'Data_Ramp_TokenPrices' => { fmt: { 'D:D' => '$0.000' } },
  'Data_Ramp_Discounts' => { fmt: { 'C:D' => PCT } },
  'Data_Ramp_SpendPerEmployee' => { fmt: { 'B:L' => '$#,##0.0' } },
  'Data_Ramp_Adoption' => { fmt: { 'B:G' => '0.0' } },
  'Data_TokensPerDay' => { fmt: { 'D:D' => '0.0' } },
  'Data_Amplifying_AgentPRs' => { fmt: { 'B:AC' => INT } },
  'Data_Lab_Revenue' => { fmt: {} },
  'Data_Similarweb' => { fmt: {} },
  'Data_Gartner_IDC' => { fmt: {} }, # number formats set by load_industry.rb
  'Data_AWS_SSO' => { fmt: {} }, # number formats set by load_similarweb.rb # number formats (mmm-yy dates, #,##0.0) are set by load_similarweb.rb
  'Data_DDOG_Segments' => { fmt: {} }, 'Data_DDOG_Segments_Weekly' => { fmt: {} }, 'Data_OR_Hosting_Mix' => { fmt: {} },
  'Data_OR_Lab_Weekly_Long' => { fmt: {} }, 'Data_OR_OpenClosed_Long' => { fmt: {} }, # number formats set by load_history_tabs.rb
  'Data_SoAI_Weekly' => { fmt: {} }, 'Data_SoAI_Monthly' => { fmt: {} }, 'Data_SoAI_Coding_Labs' => { fmt: {} }, 'Data_OR_Hyperscalers' => { fmt: {} }, 'Data_SensorTower_Apps' => { fmt: {} }, 'Data_SensorTower_DAU' => { fmt: {} }, 'Data_Users_Intensity' => { fmt: {} },
  'Data Status' => { width: { 'A' => 46, 'B' => 26, 'C' => 22, 'D' => 70 } },
  'External Link Register' => { hdr: 3, width: { 'A' => 26, 'B' => 10, 'C' => 44, 'D' => 100, 'E' => 18 } },
  'Change Log' => { hdr: 4, width: { 'A' => 9, 'B' => 26, 'C' => 30, 'D' => 26, 'E' => 90, 'F' => 40 } }
}.freeze

def headers_of(sh, row, last_col)
  out = osa(tell("set v to value of range \"A#{row}:#{last_col}#{row}\" of worksheet #{q(sh)} of wb\nset res to \"\"\nrepeat with x in item 1 of v\nset res to res & (x as string) & \"<<C>>\"\nend repeat\nreturn res"), 'hdrs')
  out.split('<<C>>', -1)[0...-1]
end

SPEC.each do |sh, sp|
  begin
    used = osa(tell("return get address of (used range of worksheet #{q(sh)} of wb)"), 'used')
    last_col = used[/:\$([A-Z]+)\$/, 1] || 'Z'
    last_row = used[/\$(\d+)\z/, 1].to_i
    hdr = sp[:hdr] || 3
    # readable headers
    hs = headers_of(sh, hdr, last_col)
    nh = hs.map { |h| RENAME[h] || NICE[h] || h }
    write_block(sh, hdr, 'A', [nh]) if nh != hs
    body = []
    body << "set s to worksheet #{q(sh)} of wb"
    body << "set bold of font object of range \"A1\" of s to true"
    body << "set font size of font object of range \"A1\" of s to 12"
    body << "set italic of font object of range \"A1\" of s to false"
    body << "set hr to range \"A#{hdr}:#{last_col}#{hdr}\" of s"
    body << 'set bold of font object of hr to true'
    body << 'set color of interior object of hr to {231, 236, 245}'
    body << 'set wrap text of hr to true'
    body << 'set vertical alignment of hr to vertical alignment center'
    (sp[:fmt] || {}).each do |cols, f|
      a, b = cols.split(':')
      body << "set number format of range \"#{a}#{hdr + 1}:#{b}#{[last_row, hdr + 1].max}\" of s to #{q(f)}"
    end
    if sp[:width]
      sp[:width].each { |c, w| body << "set column width of range \"#{c}:#{c}\" of s to #{w}" }
      body << "set wrap text of range \"A#{hdr + 1}:#{last_col}#{last_row}\" of s to true"
      body << "set vertical alignment of range \"A#{hdr + 1}:#{last_col}#{last_row}\" of s to vertical alignment top"
    else
      body << 'set column width of range "A:A" of s to 13'
      body << "set column width of range \"B:#{last_col}\" of s to 13"
    end
    body << "set wrap text of range \"A1\" of s to false"
    osa(tell(body.join("\n")), "fmt_#{sh}")
    # freeze header rows (and first column for wide tables)
    osa(tell("activate object worksheet #{q(sh)} of wb\nset freeze panes of active window to false\nselect range \"#{sp[:width] ? 'A' : 'B'}#{hdr + 1}\" of worksheet #{q(sh)} of wb\nset freeze panes of active window to true\nselect range \"A1\" of worksheet #{q(sh)} of wb"), "frz_#{sh}") rescue warn("freeze skipped: #{sh}")
    puts "formatted #{sh} (#{used})"
  rescue => e
    warn "skip #{sh}: #{e.message[0, 160]}"
  end
end

# Data_Lab_Revenue has three blocks: bold each block's title and header row, % for growth columns
begin
  osa(tell(<<~AS), 'fmt_rev')
    set s to worksheet "Data_Lab_Revenue" of wb
    repeat with r from 1 to 40
      set v to value of range ("A" & r) of s as string
      if v is "Quarter" or v is "Quarter end" or v is "quarter_end" then
        set bold of font object of range ("A" & r & ":H" & r) of s to true
        set color of interior object of range ("A" & r & ":H" & r) of s to {231, 236, 245}
      end if
      if v starts with "Anthropic quarterly" or v starts with "Exhibits 2/3" or v starts with "Notes:" then set bold of font object of range ("A" & r) of s to true
    end repeat
    set column width of range "A:A" of s to 14
    set column width of range "B:H" of s to 18
  AS
rescue => e
  warn "rev block: #{e.message[0, 120]}"
end

osa(tell("activate object worksheet \"Change Log\" of wb\nset calculation to calculation automatic\nsave wb"), 'fmt_save')
puts 'format_workbook done'
