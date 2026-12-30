# Builds Token-Tracker_Dec-2026.xlsx from the cleaned November model + clean/*.csv.
# Excel is driven through AppleScript so formulas recalculate and the file stays valid.
# Strategy per tab: append new dates below the existing rows (same columns), copy the
# last row's formula columns down, and extend formula ranges that stopped at the old last row.
# Usage: ruby scrapers/build_workbook.rb  [--src "<cleaned xlsx>"] [--out "<new xlsx>"]
require_relative 'common'
require_relative "workbook_layout"

SRC_XLSX = File.join(TU::ROOT, 'Token-Tracker_Nov-2026 - cleaned.xlsx')
OUT_XLSX = File.join(TU::ROOT, 'Token-Tracker_Dec-2026.xlsx')
WB = File.basename(OUT_XLSX)
LOG = [] # change-log rows: [sheet, range, what]
CHART_EXT = [] # [sheet, old_last_row, new_last_row] for chart range extension

def ci(c) c.chars.inject(0) { |a, ch| a * 26 + ch.ord - 64 } end
def cn(n) s = ''; while n > 0; n, r = (n - 1).divmod(26); s = (65 + r).chr + s; end; s end
def q(s) '"' + s.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"') + '"' end
def serial(d) (Date.parse(d.to_s) - Date.new(1899, 12, 30)).to_i end
def num(v) v.nil? || v == '' ? '""' : (v.is_a?(String) ? (v =~ /\A-?\d+(\.\d+)?(e-?\d+)?\z/i ? v : q(v)) : (v.to_f == v.to_i && v.abs < 1e15 ? v.to_i.to_s : format('%.10g', v))) end

def osa(script, label)
  path = File.join(TU::RAW, "build_#{label.gsub(/\W+/, '_')}.applescript")
  File.write(path, script)
  out = `osascript #{Shellwords.escape(path)} 2>&1`
  raise "AppleScript failed (#{label}): #{out[0, 400]}" unless $?.success?
  out.strip
end
require 'shellwords'

# Commands that name a tab kept in the raw-data workbook (workbook_layout.rb) go to that workbook; everything else to the main one.
# Excel silently ignores 'set formula' when the text is over 255 characters (the cell keeps its old content); 'set value' has no such limit.
def tell(body)
  body = body.gsub(/^set formula of (.+?) to ("=(?:[^"\\]|\\.){240,}")$/) { "set value of #{$1} to #{$2}" }
  raw = body.scan(/worksheet "([^"]+)"/).flatten.any? { |t| RAW_TABS.include?(t) }
  body += "\ntry\nsave workbook #{q(RAW_XLSX)}\nend try" if !raw && body =~ /^save wb$/
  open_raw = "try\nset wb to workbook #{q(RAW_XLSX)}\non error\nopen (POSIX file #{q(File.join(TU::ROOT, RAW_XLSX))})\nset wb to workbook #{q(RAW_XLSX)}\nend try"
  "tell application \"Microsoft Excel\"\n#{raw ? open_raw : "set wb to workbook #{q(WB)}"}\n#{body}\nend tell"
end

# Read the last row and formula columns of a sheet straight from Excel (current state of the copy)
def sheet_info(sheet, key_col, first_row, max_row = 2000)
  out = osa(tell(<<~AS), "info_#{sheet}")
    set ws to worksheet #{q(sheet)} of wb
    set v to value of range "#{key_col}#{first_row}:#{key_col}#{max_row}" of ws
    set lastR to #{first_row - 1}
    repeat with i from 1 to count of v
      if item 1 of item i of v is not "" then set lastR to #{first_row - 1} + i
    end repeat
    return lastR
  AS
  out.to_i
end

def formula_cols(sheet, row, from_col = 'A', to_col = 'DZ')
  out = osa(tell(<<~AS), "fcols_#{sheet}")
    set ws to worksheet #{q(sheet)} of wb
    set f to formula of range "#{from_col}#{row}:#{to_col}#{row}" of ws
    set res to ""
    set i to 0
    repeat with x in item 1 of f
      set i to i + 1
      if (x as string) starts with "=" then set res to res & i & ","
    end repeat
    return res
  AS
  out.split(',').map(&:to_i).map { |i| cn(ci(from_col) + i - 1) }
end

# Write a 2D block starting at (row, col). Rows written in chunks to keep scripts small.
def write_block(sheet, row, col, matrix)
  return if matrix.empty?
  width = matrix.map(&:size).max
  matrix.each_slice(40).with_index do |chunk, k|
    r0 = row + k * 40
    rng = "#{col}#{r0}:#{cn(ci(col) + width - 1)}#{r0 + chunk.size - 1}"
    data = '{' + chunk.map { |r| '{' + (r + [nil] * (width - r.size)).map { |v| num(v) }.join(',') + '}' }.join(',') + '}'
    osa(tell("set value of range #{q(rng)} of worksheet #{q(sheet)} of wb to #{data}"), "write_#{sheet}_#{r0}")
  end
end

def fill_down(sheet, cols, from_row, to_row)
  return if cols.empty? || to_row <= from_row
  body = cols.map { |c| "fill down range #{q("#{c}#{from_row}:#{c}#{to_row}")} of ws" }.join("\n")
  osa(tell("set ws to worksheet #{q(sheet)} of wb\n#{body}"), "fill_#{sheet}")
end

# Moves charts, arrows and text boxes that sit at or below first_row down by n rows, so new data rows do not run underneath them
# (Peter placed charts directly under the weekly tables, 29-Dec-2026).
def shift_shapes(sheet, first_row, n)
  osa(tell(<<~AS), "shift_#{sheet}")
    set ws to worksheet #{q(sheet)} of wb
    set t to top of range "A#{first_row}" of ws
    set d to (top of range "A#{first_row + n}" of ws) - t
    repeat with i from 1 to (count of shapes of ws)
      set sp to shape i of ws
      if (top of sp) >= t - 1 then set top of sp to (top of sp) + d
    end repeat
  AS
end

def copy_format(sheet, src_row, rows_rng)
  osa(tell("set ws to worksheet #{q(sheet)} of wb\ncopy range range #{q("A#{src_row}:DZ#{src_row}")} of ws\npaste special range #{q(rows_rng)} of ws what paste formats"), "fmt_#{sheet}")
rescue => e
  warn "format copy skipped for #{sheet}: #{e.message[0, 80]}"
end

# Replace row-number references inside formulas of a block (e.g. extend $A$3:$A$92 -> $A$3:$A$101)
# Bulk version: read every formula in the block in one call, edit in Ruby, write back in one call.
def extend_refs(sheet, rng, old_last, new_last)
  out = osa(tell(<<~AS), "readf_#{sheet}")
    set f to formula of range #{q(rng)} of worksheet #{q(sheet)} of wb
    set res to ""
    repeat with rw in f
      repeat with x in rw
        set res to res & (x as string) & "<<C>>"
      end repeat
      set res to res & "<<R>>"
    end repeat
    return res
  AS
  rows = out.split('<<R>>').map { |r| r.split('<<C>>', -1)[0...-1] }.reject(&:empty?)
  edited = rows.map { |r| r.map { |f| f.start_with?('=') ? f.gsub(/\$#{old_last}(?!\d)/, "$#{new_last}") : f } }
  return if edited == rows
  data = '{' + edited.map { |r| '{' + r.map { |f| q(f) }.join(',') + '}' }.join(',') + '}'
  osa(tell("set formula of range #{q(rng)} of worksheet #{q(sheet)} of wb to #{data}"), "writef_#{sheet}")
end

def extend_refs_slow(sheet, rng, old_last, new_last)
  osa(tell(<<~AS), "extend_#{sheet}")
    set ws to worksheet #{q(sheet)} of wb
    set r to range #{q(rng)} of ws
    repeat with c in cells of r
      set f to ""
      try
        set f to (formula of c) as string
      end try
      if f starts with "=" then
        set AppleScript's text item delimiters to "$#{old_last}"
        set parts to text items of f
        set AppleScript's text item delimiters to "$#{new_last}"
        set f2 to parts as string
        set AppleScript's text item delimiters to ""
        if f2 is not f then set formula of c to f2
      end if
    end repeat
  AS
end

def set_formula(sheet, cell, f) osa(tell("set formula of range #{q(cell)} of worksheet #{q(sheet)} of wb to #{q(f)}"), "f_#{sheet}_#{cell}") end
def header_map(sheet, row, from_col, to_col)
  out = osa(tell(<<~AS), "hdr_#{sheet}")
    set v to value of range "#{from_col}#{row}:#{to_col}#{row}" of worksheet #{q(sheet)} of wb
    set res to ""
    repeat with x in item 1 of v
      set res to res & (x as string) & "|"
    end repeat
    return res
  AS
  out.split('|', -1)[0...-1].each_with_index.map { |h, i| [h.strip, cn(ci(from_col) + i)] }.reject { |h, _| h.empty? }.to_h
end

def dates_after(rows, field, last_date)
  rows.select { |r| r[field] && Date.parse(r[field]) > last_date && Date.parse(r[field]) < TU::TODAY }
end

def last_date_in(sheet, col, row)
  out = osa(tell("set x to value of range #{q("#{col}#{row}")} of worksheet #{q(sheet)} of wb\nreturn x as string"), "ld_#{sheet}")
  # Excel may return a date serial as "46358", "46358.0" or "4.6358E+4"
  out =~ /\A[\d.]+(E\+?\d+)?\z/i ? Date.new(1899, 12, 30) + Float(out).round : Date.parse(out)
rescue
  nil
end

# --------------------------------------------------------------------------------------------
STEPS = []
def step(name, &blk) STEPS << [name, blk] end

# 1) Daily Total Token_Lab (OpenRouter daily tokens by lab)
step('Daily Total Token_Lab') do
  sh = 'Daily Total Token_Lab'
  last = sheet_info(sh, 'A', 4)
  last_d = last_date_in(sh, 'A', last)
  hdr = header_map(sh, 3, 'B', 'BZ')
  lab = TU.read_csv('or_lab_daily')
  md = TU.read_csv('or_model_daily')
  new_dates = lab.map { |r| r['date'] }.uniq.sort.select { |d| Date.parse(d) > last_d && Date.parse(d) < TU::TODAY }
  next if new_dates.empty?
  by = lab.group_by { |r| r['date'] }
  oss = md.select { |r| r['author'] == 'openai' && r['open_weight'] == 'true' }.group_by { |r| r['date'] }
  matrix = new_dates.map do |d|
    vals = by[d].map { |r| [r['author'], r['total_tokens'].to_f] }.to_h
    row = ('B'..'BZ').to_a.map { |c| nil }
    hdr.each { |name, col| next if name == 'Others'; row[ci(col) - 2] = vals[name] }
    [d] + row + [vals.values.sum, (oss[d] || []).sum { |r| r['total_tokens'].to_f }]
  end
  fcols = formula_cols(sh, last, 'B', 'DB')
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, fcols, last, last + matrix.size)
  LOG << [sh, "A#{last + 1}:CB#{last + matrix.size}", "Appended #{new_dates.first}..#{new_dates.last} from OpenRouter per-model daily activity summed by lab (or_model_activity.rb). Labs without a column fall into Others. Grand Total is the per-model sum, which runs ~4% below the official rankings-daily total used for earlier rows - expect a small step down on #{new_dates.first}; switch to or_keyed.rb totals once the API key is set."]
  CHART_EXT << [sh, last, last + matrix.size]
end

# 2) Monthly Total Token_Lab: add the next month row (copies row formulas down)
step('Monthly Total Token_Lab') do
  sh = 'Monthly Total Token_Lab'
  # Only add a month once it is complete in the daily tab
  last = 26
  have = osa(tell("return value of range \"C27\" of worksheet #{q(sh)} of wb as string"), 'mt27')
  next unless have.empty? || have == '0.0'
  latest_daily = TU.read_csv('or_lab_daily').map { |r| r['date'] }.max
  nov_complete = Date.parse(latest_daily) >= Date.new(2026, 11, 30)
  next unless nov_complete
  fcols = (formula_cols(sh, last, 'A', 'DL') | %w[A B C])
  fill_down(sh, fcols, last, last + 1)
  LOG << [sh, "A27:DL27", 'Added Nov-2026 row (formulas copied down from Oct). Q4\'26 QTD block now picks up Oct+Nov automatically.']
end

# 3) Weekly Total Token (OpenRouter weekly totals) + monthly/quarterly blocks
step('Weekly Total Token') do
  sh = 'Weekly Total Token'
  last = sheet_info(sh, 'A', 2, 400)
  last_d = last_date_in(sh, 'A', last)
  wk = TU.read_csv('or_weekly_total_tokens').select { |r| r['complete_week'] == 'true' }
  new = dates_after(wk, 'week_start', last_d).sort_by { |r| r['week_start'] }
  next if new.empty?
  matrix = new.map { |r| [serial(r['week_start']), r['total_tokens'].to_f / 1e9] }
  write_block(sh, last + 1, 'A', matrix)
  shift_shapes(sh, last + 1, new.size)
  fill_down(sh, %w[C D E F G H], last, last + new.size) # G, H = Peter's outlier-adjusted total and its MoM growth (adjustments are typed by Peter in column T)
  copy_format(sh, last, "A#{last + 1}:H#{last + new.size}")
# monthly block I:R (moved right by one when Peter inserted a column, 29-Dec-2026) - add only months not already present; formulas copied from the row above
mlast = sheet_info(sh, "I", 2, 120)
have = osa(tell("set v to value of range \"K2:K#{mlast}\" of worksheet #{q(sh)} of wb\nset res to \"\"\nrepeat with x in v\nset res to res & (item 1 of x as string) & \"|\"\nend repeat\nreturn res"), "mhave").split("|")
have_m = have.map { |x| (x =~ /\A[\d.]+(E\+?\d+)?\z/i ? Date.new(1899, 12, 30) + Float(x).round : (Date.parse(x) rescue nil)) }.compact.map { |d| Date.new(d.year, d.month, 1) }
months = (wk.map { |r| Date.parse(r["week_start"]) }.map { |d| Date.new(d.year, d.month, 1) }.uniq.sort) - have_m
months.select! { |m| m > have_m.max }
mrow = mlast
months.each do |m|
  mrow += 1
  write_block(sh, mrow, "I", [[m.month, m.year, serial(m)]])
  fill_down(sh, %w[L M N O P Q R], mrow - 1, mrow)
end
# monthly SUMIFS/COUNTIFS ranges must cover the weekly rows: extend from their current end row
kf = osa(tell("return formula of range \"L2\" of worksheet #{q(sh)} of wb"), "kf")
kend = kf[/\$B\$2:\$B\$(\d+)/, 1].to_i
extend_refs(sh, "L2:R#{mrow}", kend, last + new.size) if kend.positive? && kend < last + new.size
CHART_EXT << [sh, mlast, mrow] if mrow > mlast
LOG << [sh, "A#{last + 1}:H#{last + new.size}; I#{mlast + 1}:R#{mrow}", "Appended weeks #{new.first["week_start"]}..#{new.last["week_start"]} from OpenRouter model-rankings chart (complete weeks only). #{months.empty? ? "No new month rows." : "Added month rows " + months.map { |m| m.strftime("%b-%y") }.join(", ") + "."} Monthly formulas cover weekly rows to #{last + new.size}. Quarterly block (T:V) picks up new months automatically."]
  CHART_EXT << [sh, last, last + new.size]
end

# 4) Tokenomics: replace Ramp weekly index by maker (Ramp rebased the index) and extend formula ranges
step('Tokenomics') do
  sh = 'Tokenomics'
  colmap = { 'openai' => 'B', 'anthropic' => 'C', 'xai' => 'D', 'google' => 'E', 'cursor' => 'F', 'moonshot' => 'G', 'zhipu' => 'H',
             'deepseek' => 'I', 'amazon' => 'J', 'meta' => 'K', 'alibaba' => 'L', 'mistral' => 'M', 'nvidia' => 'N', 'minimax' => 'O' }
  rows = TU.read_csv('ramp_token_volume_spend_weekly').select { |r| r['dimension_type'] == 'maker' && r['metric_key'] == 'token_volume' }
  weeks = rows.map { |r| r['period_start'] }.uniq.sort
  by = rows.group_by { |r| r['period_start'] }
  matrix = weeks.map do |w|
    row = [serial(w)] + [nil] * 14
    by[w].each { |r| c = colmap[r['series_key']]; row[ci(c) - 1] = r['metric_value'].to_f if c }
    row
  end
  new_last = 2 + matrix.size
  rf = osa(tell("return formula of range \"R4\" of worksheet #{q(sh)} of wb"), "tokf")
  old_last = rf[/\$A\$3:\$A\$(\d+)/, 1].to_i # current end row of the quarterly formulas
  osa(tell("clear contents range \"A3:O#{[new_last, old_last].max}\" of worksheet #{q(sh)} of wb"), 'tok_clear')
  write_block(sh, 3, 'A', matrix)
  write_block(sh, 2, 'A', [['Week Starting (Ramp week, Sat-Fri)']])
  extend_refs(sh, 'Q4:AH11', old_last, new_last) if new_last != old_last
  LOG << [sh, "A2:O#{new_last}; Q4:AH11", "Replaced the Ramp weekly token-volume index by model maker with the current Ramp series (#{weeks.first}..#{weeks.last}). Ramp has rebased the index since the Nov model, so the whole series was replaced, not spliced. Column A is the Ramp week start (Sat), which is what the day-weighted quarterly formulas assume. Quarterly formulas extended from row #{old_last} to #{new_last}. New maker 'typesafe' has no column (not added)."]
  CHART_EXT << [sh, old_last, new_last]
end

# 5) Open vs Closed (Vercel website share of tokens / requests / spend)
step('Open vs Closed') do
  sh = 'Open vs Closed'
  last = sheet_info(sh, 'A', 4, 800)
  last_d = last_date_in(sh, 'A', last)
  oc = TU.read_csv('vercel_open_closed_daily').group_by { |r| r['date'] }
  dates = oc.keys.select { |d| Date.parse(d) > last_d && Date.parse(d) < TU::TODAY }.sort
  next if dates.empty?
  g = ->(d, m, k) { (oc[d].find { |r| r['metric'] == m } || {})[k].to_f }
  matrix = dates.map { |d| [serial(d), g.(d, 'tokens', 'closed_weight_share'), g.(d, 'tokens', 'open_weight_share'), nil, g.(d, 'requests', 'closed_weight_share'), g.(d, 'requests', 'open_weight_share'), nil, g.(d, 'cost', 'closed_weight_share'), g.(d, 'cost', 'open_weight_share')] }
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, %w[K], last, last + dates.size)
  copy_format(sh, last, "A#{last + 1}:K#{last + dates.size}")
  LOG << [sh, "A#{last + 1}:K#{last + dates.size}", "Appended #{dates.first}..#{dates.last} from the Vercel leaderboard API (exact open/closed split derived from weights filter; matches prior website values within ~1pt on overlap)."]
  CHART_EXT << [sh, last, last + dates.size]
end

# 6) Vercel daily lab share tabs
VERCEL_NAME = { 'alibaba' => 'Alibaba Cloud', 'spacexai' => 'xAI', 'bfl' => 'Black Forest Labs', 'zai' => 'Z.AI', 'moonshotai' => 'Moonshot AI',
                'klingai' => 'Kling AI', 'quiverai' => 'Quiver AI', 'thinkingmachines' => 'Thinking Machines', 'fish-audio' => 'Fish Audio',
                'nvidia' => 'NVIDIA', 'kwaipilot' => 'KwaiPilot', 'arcee-ai' => 'Arcee AI', 'openai' => 'OpenAI', 'deepseek' => 'DeepSeek',
                'minimax' => 'MiniMax', 'bytedance' => 'ByteDance', 'stepfun' => 'StepFun', 'inclusionai' => 'Inclusionai' }.freeze
{ 'Daily Token Usage_Lab' => 'tokens', 'Daily Requests_Lab' => 'requests', 'Daily Spend_Lab' => 'cost' }.each do |sh, metric|
  step(sh) do
    last = sheet_info(sh, 'A', 4, 800)
    last_d = last_date_in(sh, 'A', last)
    hdr = header_map(sh, 3, 'B', 'AP')
    other_col = hdr['Other labs (not in header)'] || cn(ci(hdr.values.max_by { |c| ci(c) }) + 1)
    write_block(sh, 3, other_col, [['Other labs (not in header)']])
    rows = TU.read_csv('vercel_lab_daily_share').select { |r| r['metric'] == metric }
    by = rows.group_by { |r| r['date'] }
    dates = by.keys.select { |d| Date.parse(d) > last_d && Date.parse(d) < TU::TODAY }.sort
    next if dates.empty?
    norm = hdr.map { |h, c| [h.downcase.gsub(/[^a-z0-9]/, ''), c] }.to_h
    width = ci(other_col) - 1
    matrix = dates.map do |d|
      row = [serial(d)] + [nil] * width
      by[d].each do |r|
        name = VERCEL_NAME[r['lab']] || r['lab']
        c = hdr[name] || norm[name.downcase.gsub(/[^a-z0-9]/, '')] || other_col
        row[ci(c) - 1] = row[ci(c) - 1].to_f + r['share'].to_f
      end
      row
    end
    write_block(sh, last + 1, 'A', matrix)
    copy_format(sh, last, "A#{last + 1}:#{other_col}#{last + dates.size}")
    LOG << [sh, "A#{last + 1}:#{other_col}#{last + dates.size}", "Appended #{dates.first}..#{dates.last} (Vercel API daily share of #{metric}). Labs with no column are summed in '#{other_col}: Other labs (not in header)'."]
    CHART_EXT << [sh, last, last + dates.size]
  end
end

# 7) Weekly Requests_Lab (OpenRouter text requests by lab)
step('Weekly Requests_Lab') do
  sh = 'Weekly Requests_Lab'
  last = sheet_info(sh, 'A', 4, 200)
  last_d = last_date_in(sh, 'A', last)
  map = { 'anthropic' => 'B', 'deepseek' => 'C', 'google' => 'D', 'inclusionai' => 'E', 'meta-llama' => 'F', 'meta' => 'F', 'microsoft' => 'G', 'minimax' => 'H',
          'mistralai' => 'I', 'moonshotai' => 'J', 'openai' => 'K', 'openrouter' => 'L', 'Others' => 'M', 'qwen' => 'N', 'stealth' => 'O', 'tencent' => 'P',
          'x-ai' => 'Q', 'xiaomi' => 'R', 'z-ai' => 'S' }
  rows = TU.read_csv('or_weekly_text_requests_author').select { |r| r['complete_week'] == 'true' }
  by = rows.group_by { |r| r['week_start'] }
  weeks = by.keys.select { |w| Date.parse(w) > last_d }.sort
  next if weeks.empty?
  matrix = weeks.map do |w|
    row = [serial(w)] + [nil] * 19
    by[w].each { |r| c = map[r['series']] || 'M'; row[ci(c) - 1] = row[ci(c) - 1].to_f + r['value'].to_f }
    row[19] = row[1..18].compact.sum
    row
  end
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, formula_cols(sh, last, 'V', 'AM'), last, last + weeks.size)
  copy_format(sh, last, "A#{last + 1}:AM#{last + weeks.size}")
  extend_refs(sh, 'AP4:AW12', last, last + weeks.size)
  # (Q4-2026 row 9 already set up; add a new quarter row manually when Q1-2027 starts)
  LOG << [sh, "A#{last + 1}:AM#{last + weeks.size}; AO9:AW9", "Appended weeks #{weeks.first}..#{weeks.last} (OpenRouter text requests by author; labs without a column, e.g. NVIDIA, added to Others). Quarterly SUMPRODUCT ranges extended to the new last row; Q4 2026 row added (quarter-to-date, prorated by days)."]
  CHART_EXT << [sh, last, last + weeks.size]
end

# 8) PR by Agent (Amplifying) daily + weekly blocks
step('PR by Agent') do
  sh = 'PR by Agent'
  amap = { 'Claude Code' => 'B', 'Codex' => 'C', 'GitHub Copilot' => 'D', 'Copilot agent' => 'D', 'Cursor' => 'E', 'Cursor agents' => 'E', 'Devin' => 'F', 'Jules' => 'G' }
  last = sheet_info(sh, 'A', 4, 400)
  last_d = last_date_in(sh, 'A', last)
  daily = TU.read_csv('amplifying_pr_daily').group_by { |r| r['date'] }
  dates = daily.keys.select { |d| Date.parse(d) > last_d }.sort
  unless dates.empty?
    matrix = dates.map { |d| row = [d] + [nil] * 6; daily[d].each { |r| c = amap[r['agent']]; row[ci(c) - 1] = r['prs'] if c && r['prs'] }; row }
    write_block(sh, last + 1, 'A', matrix)
    fill_down(sh, %w[H J K L M N O], last, last + dates.size)
    CHART_EXT << [sh, last, last + dates.size]
  end
  wlast = sheet_info(sh, 'Q', 4, 400)
  wlast_d = last_date_in(sh, 'Q', wlast)
  weekly = TU.read_csv('amplifying_pr_weekly').group_by { |r| r['week_ending'] }
  wks = weekly.keys.select { |d| Date.parse(d) > wlast_d }.sort
  wmap = amap.map { |k, v| [k, cn(ci(v) + 16)] }.to_h
  unless wks.empty?
    m2 = wks.map { |d| row = [d] + [nil] * 6; weekly[d].each { |r| c = wmap[r['agent']]; row[ci(c) - ci('Q')] = r['prs'] if c && r['prs'] }; row }
    write_block(sh, wlast + 1, 'Q', m2)
    fill_down(sh, %w[X Z AA AB AC AD AE], wlast, wlast + wks.size)
    CHART_EXT << [sh, wlast, wlast + wks.size]
  end
  LOG << [sh, "A:O and Q:AE", "Appended Amplifying daily PRs #{dates.first}..#{dates.last} and weekly #{wks.first}..#{wks.last}. Days where Amplifying did not report an agent are left blank (source gap, not zero). Monthly block not extended (Amplifying stopped publishing monthly after Jun-2026)."]
end

# 9) npm downloads (weekly)
step('npm downloads') do
  sh = 'npm downloads'
  last = sheet_info(sh, 'A', 3, 400)
  last_d = last_date_in(sh, 'A', last)
  hdr = header_map(sh, 2, 'B', 'N')
  rows = TU.read_csv('npm_weekly').group_by { |r| r['week_start'] }
  weeks = rows.keys.select { |w| Date.parse(w) > last_d }.sort
  next if weeks.empty?
  matrix = weeks.map { |w| row = [w] + [nil] * 13; rows[w].each { |r| c = hdr[r['agent']]; row[ci(c) - 1] = r['downloads'].to_i if c }; row }
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, formula_cols(sh, last, 'O', 'AC'), last, last + weeks.size)
  LOG << [sh, "A#{last + 1}:AC#{last + weeks.size}", "Appended weeks #{weeks.first}..#{weeks.last} from the npm registry API. DeepSeek's new CLI (@deepseek-ai/dsh) is in clean/npm_weekly.csv but has no column here."]
  CHART_EXT << [sh, last, last + weeks.size]
end

# 10) OpenRouter daily token types: Daily Input vs. Output (text models) and Open Closed (open vs closed weight)
step('Daily Input vs. Output') do
  sh = 'Daily Input vs. Output'
  last = sheet_info(sh, 'A', 4, 400)
  last_d = last_date_in(sh, 'A', last)
  tot = TU.read_csv('or_daily_totals').select { |r| r['segment'] == 'text_models' }.group_by { |r| r['date'] }
  dates = tot.keys.select { |d| Date.parse(d) > last_d && Date.parse(d) < TU::TODAY }.sort
  next if dates.empty?
  matrix = dates.map do |d|
    r = tot[d].first
    [d, r['input_tokens'].to_f / 1e9, r['output_visible_tokens'].to_f / 1e9, r['reasoning_tokens'].to_f / 1e9, r['cached_input_tokens'].to_f / 1e9,
     r['total_tokens'].to_f / 1e9, r['requests'].to_f / 1e6, r['tool_calls'].to_f / 1e6]
  end
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, formula_cols(sh, last, 'J', 'AB') - ['N'], last, last + dates.size)
  # % of total captured vs Daily Total Token_Lab: point at the matching date row there
  dt_first = Date.new(2025, 12, 22) # row 4 of Daily Total Token_Lab
  dates.each_with_index { |d, i| set_formula(sh, "N#{last + 1 + i}", "=+F#{last + 1 + i}*(10^9)/'Daily Total Token_Lab'!CA#{4 + (Date.parse(d) - dt_first).to_i}") }
  copy_format(sh, last, "A#{last + 1}:AB#{last + dates.size}")
  LOG << [sh, "A#{last + 1}:AB#{last + dates.size}", "Appended #{dates.first}..#{dates.last} (text models; OpenRouter per-model activity). GAP: #{(last_d + 1)}..#{Date.parse(dates.first) - 1} is not available from OpenRouter's 30-day window - request the associate's Codex daily-activity file to fill it. 7-day averages straddling the gap are not meaningful."]
  CHART_EXT << [sh, last, last + dates.size]
end

step('Open Closed') do
  sh = 'Open Closed'
  last = sheet_info(sh, 'A', 5, 600)
  last_d = last_date_in(sh, 'A', last)
  tot = TU.read_csv('or_daily_totals').group_by { |r| [r['date'], r['segment']] }
  dates = tot.keys.map(&:first).uniq.select { |d| Date.parse(d) > last_d && Date.parse(d) < TU::TODAY }.sort
  next if dates.empty?
  seg = ->(r) { [r['input_tokens'], r['output_visible_tokens'], r['reasoning_tokens'], r['cached_input_tokens'], r['total_tokens'], r['requests'], r['tool_calls']].map(&:to_f) }
  matrix = dates.map { |d| [d] + seg.(tot[[d, 'closed_weight']].first) + [nil] + seg.(tot[[d, 'open_weight']].first) }
  write_block(sh, last + 1, 'A', matrix)
  fill_down(sh, formula_cols(sh, last - 40, 'R', 'AI'), last, last + dates.size) rescue nil
  LOG << [sh, "A#{last + 1}:AI#{last + dates.size}", "Appended #{dates.first}..#{dates.last} split by open/closed weight (model flagged open-weight when OpenRouter lists a Hugging Face repo). Total = input + completion. GAP Oct-5..Nov-2 (and components missing since early Sep) - see Change Log note."]
  CHART_EXT << [sh, last, last + dates.size]
end

# 11) New data tabs (long/wide tables for sources whose layout changed or are new)
def add_data_tab(name, header, rows, note)
  osa(tell(<<~AS), "tab_#{name}")
    try
      set ws to worksheet #{q(name)} of wb
      clear contents used range of ws
    on error
      set ws to make new worksheet at end of wb
      set name of ws to #{q(name)}
    end try
  AS
  write_block(name, 1, 'A', [[note]])
  write_block(name, 3, 'A', [header] + rows)
  LOG << [name, "A1:#{cn(header.size)}#{rows.size + 3}", note]
end

def pivot(rows, rk, ck, vk)
  cols = rows.map { |r| r[ck] }.uniq
  by = rows.group_by { |r| r[rk] }
  [cols, by.keys.sort.map { |k| [k] + cols.map { |c| (x = by[k].find { |r| r[ck] == c }) ? x[vk].to_f : nil } }]
end

step('Data tabs') do
  a = TU.read_csv('or_weekly_author_tokens').select { |r| r['complete_week'] == 'true' }
  cols, m = pivot(a, 'week_start', 'series', 'value')
  add_data_tab('Data_OR_Author_Weekly', ['Week starting'] + cols, m, 'OpenRouter weekly tokens by model author (top authors + Others; sums to the weekly total). Source: openrouter.ai/rankings author-market-share. Complete weeks only.')
  oc = TU.read_csv('or_weekly_open_closed').select { |r| r['complete_week'] == 'true' }
  cols, m = pivot(oc, 'week_start', 'series', 'value')
  add_data_tab('Data_OR_OpenClosed_Weekly', ['Week starting'] + cols, m, 'OpenRouter weekly tokens, open- vs closed-weight models. Source: openrouter.ai/rankings open-closed chart.')
  pd = TU.read_csv('or_provider_daily')
  days = pd.group_by { |r| r['date'] }.map do |d, rs|
    t = rs.sum { |r| r['total_tokens'].to_f }; i = rs.sum { |r| r['indirect_tokens_est'].to_f }
    [d, t, t - i, i, t.zero? ? nil : i / t]
  end.sort
  add_data_tab('Data_OR_Routing_v2', ['Date', 'Total tokens (sum of provider pages)', 'Direct (model author first-party)', 'Indirect (third-party host)', 'Indirect share'], days,
               'NEW SERIES (not comparable with Daily Token_Routing history): tokens served on each OpenRouter provider, from /provider/<slug> charts; indirect = model served by a host that is not its author. Provider "Others" bucket split by that provider\'s known mix.')
  ts = TU.read_csv('or_task_share_snapshots')
  add_data_tab('Data_OR_UseCase_v2', %w[snapshot_date metric level category task share window_days], ts.map { |r| r.values_at('snapshot_date', 'metric', 'level', 'category', 'task', 'share', 'window_days') },
               'OpenRouter use-case shares (rolling 30 days). OpenRouter replaced the Agent/Code/General/Data taxonomy with 8 macro categories and new task tags; not comparable with the "Share by use case" tab. Sampled estimate (~0.25% of prompts).')
  tt = TU.read_csv('ramp_token_types_weekly')
  add_data_tab('Data_Ramp_TokenTypes', tt.first.keys, tt.map(&:values), 'Ramp AI Token Spend Management: weekly token volume/spend index and share by token type (businesses on Ramp).')
  tp = TU.read_csv('ramp_token_prices_daily')
  add_data_tab('Data_Ramp_TokenPrices', tp.first.keys, tp.map(&:values), 'Ramp: realised price per million tokens (blend, OpenAI, Anthropic; all/input/output).')
  td = TU.read_csv('ramp_token_discounts_daily')
  add_data_tab('Data_Ramp_Discounts', td.first.keys, td.map(&:values), 'Ramp: 7-day average discount and share of businesses receiving discounts, by model maker.')
  sp = TU.read_csv('ramp_spend_per_employee')
  add_data_tab('Data_Ramp_SpendPerEmployee', sp.first.keys, sp.map(&:values), 'Ramp: AI spend per employee per month - median, top-10% median, top-1% median (monthly).')
  av = TU.read_csv('ramp_adoption_vendor')
  cols, m = pivot(av, 'date_month', 'vendor', 'adoption_rate_pct')
  ao = TU.read_csv('ramp_adoption_overall').map { |r| [r['date_month'], r['adoption_rate_pct']] }.to_h
  add_data_tab('Data_Ramp_Adoption', ['Month', 'Overall'] + cols, m.map { |r| [r[0], ao[r[0]]] + r[1..-1] }, 'Ramp AI Index: share of US businesses paying for AI, overall and by vendor (%).')
  tp2 = TU.read_csv('tokensperday_series')
  add_data_tab('Data_TokensPerDay', tp2.first.keys, tp2.map(&:values), 'tokensperday.com series (trillions/day). measured_point=false are interpolated; the estimated total is anchored at 360.4T on 2026-07-16 and compounded at 2.2x/yr since - no new observed data after Jul-2026.')
end

# Data Status tab + Change Log rows for this run (always last)
step('Data Status') do
  lastv = lambda { |name, field| TU.read_csv(name).map { |x| x[field] }.compact.max }
  qa = TU.read_csv('_qa_log').select { |r| r['run_date'] == TU::TODAY.iso8601 }
  status = [
    ['OpenRouter weekly totals / authors / open-closed', 'or_rankings.rb', TU.read_csv('or_weekly_total_tokens').select { |x| x['complete_week'] == 'true' }.map { |x| x['week_start'] }.max, 'Weekly (week start shown); complete weeks only'],
    ['OpenRouter official daily totals (API key)', 'or_keyed.rb', lastv.('or_rankings_daily_all_totals', 'date'), 'Exact; since 2025-01-01'],
    ['OpenRouter per-model daily activity', 'or_model_activity.rb', lastv.('or_model_daily', 'date'), 'Rolling ~30 days; run weekly or history is lost'],
    ['OpenRouter provider routing', 'or_providers.rb', lastv.('or_provider_daily', 'date'), 'Rolling ~90 days; new definition (Data_OR_Routing_v2)'],
    ['OpenRouter coding apps (API key)', 'or_keyed.rb', lastv.('or_coding_apps_weekly', 'week_start'), 'Weekly tokens + requests'],
    ['OpenRouter use-case snapshot', 'or_rankings.rb', lastv.('or_task_share_snapshots', 'snapshot_date'), 'Rolling 30-day snapshot; new taxonomy'],
    ['Vercel AI Gateway', 'vercel.rb', lastv.('vercel_open_closed_daily', 'date'), 'API history floor 2025-10-01'],
    ['Ramp AI Index adoption/spend', 'ramp.rb', lastv.('ramp_adoption_overall', 'date_month'), 'Monthly'],
    ['Ramp token data', 'ramp.rb', lastv.('ramp_token_types_weekly', 'period_start'), 'Weekly (Sat-Fri)'],
    ['Amplifying PRs (all agents)', 'coding_agents.rb', lastv.('amplifying_agent_prs_weekly', 'week_ending'), 'Weekly, week ending Sunday'],
    ['npm downloads', 'coding_agents.rb', lastv.('npm_weekly', 'week_start'), 'Weekly (Mon start), complete weeks'],
    ['Hugging Face agent-usage', 'coding_agents.rb', lastv.('hf_agent_usage_daily', 'day'), 'Source not updated since Sep-2026'],
    ['Linear', 'web_misc.rb', lastv.('linear_charts', 'date'), 'Source not updated since Aug-2026'],
    ['tokensperday.com', 'web_misc.rb', '2026-07-16 (last measured)', 'Later values are the site extrapolation'],
    ['AWS SSO web metric (DDOG signal)', 'aws_sso.rb (Similarweb awsapps.com)', lastv.('aws_sso_weekly', 'week_start') ? "week of #{lastv.('aws_sso_weekly', 'week_start')}" : 'not loaded', 'Data_AWS_SSO; needs the AWS Similarweb exports (monthly task)'],
    ['Gartner / IDC (licensed, internal use)', 'industry_sources.rb + load_industry.rb', (gi = lastv.('gartner_ai_spending', 'edition')) ? "Gartner #{gi} forecasts (AI, IT spending, infra software); Gartner + IDC 2025 vendor shares" : 'not loaded', 'Manual downloads on new editions (Data_Gartner_IDC)'],
    ['Lab revenue inputs', 'inputs/lab_revenue_*.csv', 'manual', 'Checked each refresh by revenue_checks.rb'],
    ['OpenRouter weekly tokens by lab (OpenAI/Anthropic block on Weekly Total Token)', 'ddog_segments.rb -> load_history_tabs.rb', (lwk = lastv.('lab_weekly_spliced', 'week_start')) ? "week of #{lwk}" : 'not loaded', 'Columns H/I refilled from our lab totals since 9-Dec (were typed in from a 9-Aug pull)'],
    ['Datadog AI-native segments', 'ddog_segments.rb', (dq = lastv.('ddog_segments_weekly', 'week_start')) ? "week of #{dq}" : 'not loaded', 'Data_DDOG_Segments(_Weekly)'],
    ['OpenRouter hyperscalers / Bedrock / BYOK', 'or_hyperscalers.rb', (hw = lastv.('or_hyperscaler_weekly', 'week_start')) ? "week of #{hw}" : 'not loaded', 'Data_OR_Hyperscalers'],
    ['OpenRouter State of AI 2026 (annual report)', 'or_state_of_ai.rb', (sm = lastv.('or_soai_monthly', 'month')) ? sm.to_s[0, 7] : 'not loaded', 'Annual; run by hand when a new edition is out (Data_SoAI_*)'],
    ['Sensor Tower AI assistant apps', 'sensortower.rb (inputs/sensortower exports)', (stm = lastv.('st_monthly', 'month')) ? "#{stm} (monthly); #{lastv.('st_dau_daily', 'date')} (daily DAU)" : 'not loaded', 'Manual CSV exports, first week of each month (monthly task); Data_SensorTower_*'],
    ['Users x usage-per-user split', 'users_intensity.rb', (um = lastv.('users_intensity_monthly', 'month')) ? um : 'not loaded', 'Derived from lab tokens, Sensor Tower, Similarweb, Ramp, tokensperday; Data_Users_Intensity'],
    ['Ramp vendor-category tabs (AI Index Spend, Model serving share)', 'none (original manual tabs)', 'Jul/Aug-2026 (frozen)', 'Frozen; the 3 OpenRouter adoption-adjusted charts are labelled discontinued. Ramp dropped OpenRouter from its Model Serving category after Aug-26, restated vendor history, replaced the 16 spend categories with 3 buckets'],
    ['Ramp Model Serving category snapshot', 'ramp.rb', (rm = lastv.('ramp_model_serving_category', 'month')) ? "#{rm} (monthly snapshot since Dec-26)" : 'not loaded', 'Category share + vendor adoption; Ramp publishes only the current month, so history builds from Dec-26 (clean/ramp_model_serving_category.csv)'],
    ['Similarweb web traffic', 'similarweb.rb + load_similarweb.rb', (sw = lastv.('similarweb_monthly', 'date')) ? "#{sw[0, 7]} (monthly); #{lastv.('similarweb_daily', 'date')} (daily)" : 'not loaded', 'Manual exports (Peter''s login); re-export in the first week of each month'],
    ['QA checks this run', '_qa_log.csv', "#{qa.count { |r| r['result'] == 'PASS' }} pass / #{qa.count { |r| r['result'] == 'FAIL' }} fail",
     qa.select { |r| r['result'] == 'FAIL' }.map { |r| r['check'] }.first(3).join('; ')]
  ]
  add_data_tab('Data Status', %w[Source Script Latest\ data Notes], status, "Status of each source as of the #{TU::TODAY} refresh.")
end

step('Change Log') do
  cl = sheet_info('Change Log', 'A', 24, 600)
  entries = LOG.reject { |sh, _, _| sh.start_with?('Data_') || sh == 'Data Status' }
  if TU::TODAY.monday?
    # weekly: one detailed row per tab
    rows = entries.each_with_index.map { |(sh, rng, what), i| ["#{TU::TODAY.strftime('%m%d')}-#{i + 1}", sh, rng, "Refresh #{TU::TODAY}", what, ''] }
    write_block('Change Log', cl + 2, 'A', rows) unless rows.empty?
  else
    # other days: a single summary row (keeps the log readable)
    tabs = entries.map(&:first).uniq
    unless tabs.empty?
      write_block('Change Log', cl + 1, 'A', [["#{TU::TODAY.strftime('%m%d')}", "Daily refresh #{TU::TODAY}", "#{tabs.size} tabs", 'Daily refresh',
                                               "Appended the latest data to: #{tabs.join(', ')}. Formula and chart ranges extended. Details in raw/logs/refresh_#{TU::TODAY}.log.", '']])
    end
  end
end

# --------------------------------------------------------------------------------------------
if __FILE__ == $0
  unless File.exist?(OUT_XLSX)
    FileUtils.cp(SRC_XLSX, OUT_XLSX)
  end
  osa(<<~AS, 'open')
    tell application "Microsoft Excel"
      set display alerts to false
      try
        close workbook "Token-Tracker_Nov-2026 - cleaned.xlsx" saving no
      end try
      try
        set wb to workbook #{q(WB)}
      on error
        open (POSIX file #{q(OUT_XLSX)})
      end try
    end tell
  AS
  only = ARGV.reject { |a| a.start_with?('--') }
  # manual calculation while editing (each formula edit otherwise recalculates the whole workbook)
  osa('tell application "Microsoft Excel" to set calculation to calculation manual', 'calc_manual')
  at_exit do
    osa(tell("set calculation to calculation automatic\ncalculate full\nsave wb"), 'calc_auto_save') rescue warn('could not restore automatic calculation')
  end
  STEPS.each do |name, blk|
    next if only.any? && !only.include?(name)
    print "#{name} ... "
    begin
      blk.call
      puts 'ok'
    rescue => e
      puts "FAILED: #{e.message[0, 300]}"
      LOG << [name, '', "NOT UPDATED - loader error: #{e.message[0, 200]}"]
    end
  end
  logf = File.join(TU::RAW, 'build_log.json')
  prev = File.exist?(logf) ? JSON.parse(File.read(logf)) : { 'log' => [], 'charts' => [] }
  merged_log = prev['log'].reject { |l| LOG.any? { |n| n[0] == l[0] } } + LOG
  merged_ch = prev['charts'].reject { |c| CHART_EXT.any? { |n| n[0] == c[0] && n[1] == c[1] } } + CHART_EXT
  File.write(logf, JSON.pretty_generate(log: merged_log, charts: merged_ch))
  puts "log rows: #{LOG.size}; chart extensions: #{CHART_EXT.size}"
end
