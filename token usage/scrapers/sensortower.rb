# Sensor Tower exports (manual, via the CSV report builder in Chrome; access from 9-Dec-2026) -> clean CSVs.
# Inputs (inputs/sensortower/, UTF-16LE tab-separated as Sensor Tower exports them):
#   st_monthly_ww.csv   : 8 AI assistant apps, unified iOS + Android, worldwide (112 countries/regions),
#                         monthly downloads, in-app revenue (US$) and MAU, from Jan-2024
#   st_dau_daily_ww.csv : same apps, daily active users, last 12 months
# Outputs: clean/st_monthly.csv (app, month, downloads, revenue_usd, mau) and clean/st_dau_daily.csv (app, date, dau)
# Note: Sensor Tower's "Microsoft Copilot" unified app includes the Microsoft 365 (formerly Office) app, so it is inflated.
require_relative 'common'

SRC = 'sensortower'
DIR = File.join(TU::ROOT, 'inputs', 'sensortower')
SHORT = { 'ChatGPT' => 'ChatGPT', 'Claude by Anthropic' => 'Claude', 'Google Gemini' => 'Gemini', 'Grok AI' => 'Grok',
          'DeepSeek - Your AI Assistant' => 'DeepSeek', 'Perplexity: AI Agent & Search' => 'Perplexity', 'Meta AI' => 'Meta AI',
          'Microsoft Copilot' => 'Microsoft Copilot (incl. M365 app)' }.freeze

def read_st(path)
  raw = File.binread(path)
  txt = raw.start_with?("\xFF\xFE".b) ? raw[2..].force_encoding('UTF-16LE').encode('UTF-8') : raw.force_encoding('UTF-8')
  txt = txt.sub(/\A﻿/, '')
  CSV.parse(txt, col_sep: "\t", headers: true).map(&:to_h)
end

files = { 'monthly' => File.join(DIR, 'st_monthly_ww.csv'), 'dau' => File.join(DIR, 'st_dau_daily_ww.csv') }
if files.values.none? { |f| File.exist?(f) }
  puts 'sensortower: no exports in inputs/sensortower - skipped'
  exit 0
end

if File.exist?(files['monthly'])
  m = read_st(files['monthly']).map do |r|
    { 'app' => SHORT[r['Unified App Name']] || r['Unified App Name'], 'app_id' => r['Unified App ID'], 'month' => r['Month'][0, 7],
      'downloads' => r['Downloads (Absolute)'].to_f.round, 'revenue_usd' => r['Revenue (Absolute $)'].to_f.round,
      'mau' => r['MAU (Absolute)'].to_s == '' ? nil : r['MAU (Absolute)'].to_f.round }
  end
  TU.qa(SRC, 'monthly duplicates', !TU.dupes?(m, %w[app month]))
  months = m.map { |r| r['month'] }.uniq.sort
  TU.qa(SRC, 'monthly coverage', m.any? { |r| r['app'] == 'ChatGPT' && r['mau'].to_f > 0 }, "#{m.map { |r| r['app'] }.uniq.size} apps, #{months.first}..#{months.last}")
  TU.write_csv('st_monthly', m.sort_by { |r| [r['app'], r['month']] })
end

if File.exist?(files['dau'])
  d = read_st(files['dau']).map { |r| { 'app' => SHORT[r['Unified App Name']] || r['Unified App Name'], 'date' => r['Date'], 'dau' => r['DAU (Absolute)'].to_f.round } }
  TU.qa(SRC, 'daily DAU duplicates', !TU.dupes?(d, %w[app date]))
  dates = d.map { |r| r['date'] }.uniq.sort
  TU.qa(SRC, 'daily DAU coverage', dates.size >= 300, "#{d.map { |r| r['app'] }.uniq.size} apps, #{dates.first}..#{dates.last}")
  TU.write_csv('st_dau_daily', d.sort_by { |r| [r['app'], r['date']] })
end
puts 'sensortower done'
