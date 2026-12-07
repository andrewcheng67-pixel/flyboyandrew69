# Automated validity checks for the OpenAI / Anthropic revenue inputs (inputs/lab_revenue_*.csv).
#  1. EDGAR watcher   - new SEC filings by Anthropic (CIK 2130357) or any OpenAI entity -> audited figures to pick up
#  2. Consistency     - Anthropic recognized quarterly revenue x4 must sit between the run-rates around that quarter
#  3. Corroboration   - Google News headlines: how many distinct outlets report each figure; newer/higher figures flagged
# Output: clean/revenue_checks.csv (latest run) + lines in clean/_qa_log.csv. Read-only: never edits the model.
require_relative 'common'
require 'rexml/document'

SRC = 'revenue-checks'
OUT = []
def check(name, status, detail)
  OUT << { 'run_date' => TU::TODAY.iso8601, 'check' => name, 'status' => status, 'detail' => detail }
  TU.qa(SRC, name, status != 'FLAG', detail)
end

# ---------- 1. EDGAR watcher ----------
# ON (approved by compliance 2026-12-03). Generic User-Agent only - no name/email/firm. Disable with DISABLE_EDGAR=1.
if ENV["DISABLE_EDGAR"] != "1"
seen_path = 'edgar_filings_seen'
seen = TU.read_csv(seen_path).map { |r| r['accession'] }
new_rows = []
begin
  j = TU.get_json('https://data.sec.gov/submissions/CIK0002130357.json')
  TU.save_raw('sec/anthropic_submissions.json', JSON.generate(j))
  r = j['filings']['recent']
  r['accessionNumber'].each_with_index do |acc, i|
    next if seen.include?(acc)
    new_rows << { 'accession' => acc, 'company' => j['name'], 'form' => r['form'][i], 'filing_date' => r['filingDate'][i],
                  'description' => r['primaryDocDescription'][i], 'url' => "https://www.sec.gov/Archives/edgar/data/2130357/#{acc.delete('-')}/#{r['primaryDocument'][i]}" }
  end
rescue => e
  check('EDGAR Anthropic filings', 'ERROR', e.message[0, 120])
end
begin
  # Any filer whose name contains "OpenAI" filing registration/periodic forms
  j = TU.get_json('https://efts.sec.gov/LATEST/search-index?q=%22OpenAI%22&forms=S-1,S-1/A,F-1,10-Q,10-K,8-K,424B4')
  (j.dig('hits', 'hits') || []).each do |h|
    s = h['_source']
    next unless Array(s['display_names']).any? { |n| n =~ /\bOpenAI\b/i }
    acc = s['adsh']
    next if seen.include?(acc) || new_rows.any? { |x| x['accession'] == acc }
    new_rows << { 'accession' => acc, 'company' => s['display_names'].join('; '), 'form' => s['form'], 'filing_date' => s['file_date'], 'description' => s['file_description'], 'url' => '' }
  end
rescue => e
  check('EDGAR OpenAI search', 'ERROR', e.message[0, 120])
end
important = new_rows.select { |x| %w[10-Q 10-K 8-K S-1 S-1/A F-1 424B4].include?(x['form']) }
if seen.empty?
  check('EDGAR watcher baseline', 'OK', "recorded #{new_rows.size} existing filings as the baseline")
elsif important.any?
  important.each { |x| check("NEW SEC FILING #{x['company']}", 'FLAG', "#{x['form']} filed #{x['filing_date']} #{x['url']}") }
else
  check('EDGAR watcher', 'OK', "no new financial filings (#{new_rows.size} other new filings)")
end
TU.upsert_csv(seen_path, new_rows, %w[accession]) if new_rows.any?
else
  check("EDGAR watcher", "SKIPPED", "disabled via DISABLE_EDGAR=1; check https://www.sec.gov/cgi-bin/browse-edgar?action=getcompany&CIK=0002130357 manually")
end

# ---------- 2. Consistency: recognized revenue vs run-rates (Anthropic) ----------
sec = TU.read_csv('../inputs/anthropic_quarterly_revenue_sec')
rr = TU.read_csv('../inputs/lab_revenue_harmonized').select { |r| r['lab'] == 'Anthropic' }
     .map { |r| [Date.parse(r['period_end']), r['reported_usd_bn'].to_f] }.sort
# extra reported points not at quarter-ends (from the first-pass file)
fp = TU.read_csv('../inputs/lab_revenue_first_pass').select { |r| r['lab'] == 'Anthropic' && r['metric'].to_s.include?('run') && r['as_of'] =~ /\A\d{4}-\d{2}-\d{2}\z/ }
rr = (rr + fp.map { |r| [Date.parse(r["as_of"]), r["value_usd_bn"].to_s[/\d+(\.\d+)?/].to_f] }).uniq.sort
sec.each do |q|
  qe = Date.parse(q['quarter_end'])
  qs = qe << 3
  ann = q['revenue_usd_m'].to_f * 4 / 1000
  before = rr.select { |d, _| d <= qs + 15 }.last
  after = rr.select { |d, _| d >= qe - 15 }.first
  next unless before && after
  lo = before ? before[1] * 0.85 : 0
  hi = after ? after[1] * 1.15 : Float::INFINITY
  ok = ann >= lo && ann <= hi
  check("Anthropic #{q['quarter_end']} revenue x4 vs run-rates", ok ? 'OK' : 'FLAG',
        format('quarterly revenue annualized $%.1fB; run-rate %s -> %s', ann, before ? "$#{before[1]}B (#{before[0]})" : 'n/a', after ? "$#{after[1]}B (#{after[0]})" : 'n/a'))
end

# News headline check: cleared by compliance (2026-12-07). Set DISABLE_NEWS_CHECK=1 to skip.
if ENV['DISABLE_NEWS_CHECK'] != '1'
# ---------- 3. Corroboration from news headlines ----------
QUERIES = { 'OpenAI' => ['OpenAI annualized revenue billion', 'OpenAI revenue run rate billion'],
            'Anthropic' => ['Anthropic run-rate revenue billion', 'Anthropic annualized revenue billion'] }.freeze
heads = []
QUERIES.each do |lab, qs|
  qs.each do |qq|
    begin
      xml = TU.get("https://news.google.com/rss/search?q=#{URI.encode_www_form_component(qq)}+when:120d&hl=en-US&gl=US&ceid=US:en", sleep_s: 1.0)
      doc = REXML::Document.new(xml)
      doc.elements.each('rss/channel/item') do |it|
        title = it.elements['title']&.text.to_s
        outlet = it.elements['source']&.text.to_s
        date = (Date.parse(it.elements['pubDate']&.text.to_s) rescue nil)
        title.scan(/\$(\d+(?:\.\d+)?)\s*(?:billion|bn|B)\b/i).flatten.each do |v|
          next unless title =~ /revenue|run.?rate|annuali[sz]ed|ARR/i
          heads << { "lab" => lab, "value" => v.to_f, 'outlet' => outlet, 'date' => date && date.iso8601, 'title' => title[0, 160] } if title =~ /#{lab}/i
        end
      end
    rescue => e
      check("news search #{qq}", 'ERROR', e.message[0, 100])
    end
  end
end
heads.uniq! { |h| [h['lab'], h['value'], h['outlet']] }
TU.write_csv('revenue_news_headlines', heads.sort_by { |h| [h['lab'], h['date'].to_s] })
TU.read_csv('../inputs/lab_revenue_first_pass').each do |r|
  v = r['value_usd_bn'].to_s[/\d+(\.\d+)?/]&.to_f
  # skip guidance and figures already reviewed and excluded (e.g. analyst estimates)
  next unless v && v > 1 && r['metric'].to_s =~ /run|annualized/i && r['metric'] !~ /guidance|excluded/
  if r['confidence'].to_s =~ /verified on EDGAR/
    check("#{r['lab']} $#{v}B (#{r['as_of']}) corroboration", 'OK', 'verified in SEC filing - headline count not needed')
    next
  end
  if (Date.parse(r['as_of']) rescue Date.new(2000)) < TU::TODAY - 120
    check("#{r['lab']} $#{v}B (#{r['as_of']}) corroboration", 'INFO', 'older than the 120-day news window - not re-checked')
    next
  end
  outlets = heads.select { |h| h['lab'] == r['lab'] && (h['value'] - v).abs <= v * 0.05 }.map { |h| h['outlet'] }.uniq
  check("#{r['lab']} $#{v}B (#{r['as_of']}) corroboration", outlets.size >= 2 ? 'OK' : 'FLAG',
        outlets.size >= 2 ? "#{outlets.size} outlets: #{outlets.first(4).join(', ')}" : "only #{outlets.size} outlet(s) in last 120 days of headlines - verify on Bloomberg")
end
%w[OpenAI Anthropic].each do |lab|
  latest = TU.read_csv('../inputs/lab_revenue_first_pass').select { |r| r['lab'] == lab && r['metric'].to_s =~ /run|annualized/i && r['metric'] !~ /guidance/ }
                .map { |r| r['value_usd_bn'].to_s[/\d+(\.\d+)?/].to_f }.max.to_f
  # ignore analyst projections / targets; excluded rows above still count toward "latest" so reviewed items stop re-flagging
  newer = heads.select { |h| h['title'] !~ /project|could|sees|estimate|forecast|expect|target|by 20\d\d|infrastructure|capex|cost|bill|valuation|funding|raise|loss/i && h['lab'] == lab && h['value'] > latest * 1.05 && h['value'] < latest * 3 && h['date'].to_s >= (TU::TODAY - 45).iso8601 }
  if newer.any?
    newer.first(3).each { |h| check("#{lab} possible newer figure", 'FLAG', "$#{h['value']}B - #{h['outlet']} #{h['date']}: #{h['title']}") }
  else
    check("#{lab} newer figures in headlines", 'OK', "none above our latest $#{latest}B in the last 45 days")
  end
end

else
  check('News corroboration', 'SKIPPED', 'disabled via DISABLE_NEWS_CHECK=1')
end

TU.write_csv('revenue_checks', OUT)
puts "\n#{OUT.count { |o| o['status'] == 'FLAG' }} flag(s); details in clean/revenue_checks.csv"
