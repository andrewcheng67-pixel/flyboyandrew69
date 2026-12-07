# Other public demand signals:
#   Linear (linear.app/data): every chart on the page (issues created by agents vs people, PRs per team, ...)
#   tokensperday.com: global tokens/day floor + estimate, by country and by company (measured points flagged)
#   Epoch AI: company-disclosed usage reports (tokens/day, active users) - the primary disclosures behind tokensperday
require_relative 'common'

SRC = 'web-misc'

def each_array_after(txt, key)
  pos = 0
  while (i = txt.index("\"#{key}\":[", pos))
    j = txt.index('[', i)
    depth = 0
    txt[j..-1].each_char.with_index do |c, n|
      depth += 1 if c == '['
      depth -= 1 if c == ']'
      if depth.zero?
        arr = (JSON.parse(txt[j..j + n]) rescue nil)
        yield i, arr if arr
        break
      end
    end
    pos = i + key.size
  end
end

# ---------- Linear ----------
begin
  html = TU.get('https://linear.app/data')
  TU.save_raw('linear/data_page.html', html)
  txt = html.gsub('\\"', '"')
  rows = []
  each_array_after(txt, 'series') do |i, series|
    title = txt[[i - 400, 0].max...i][/"title":"([^"]+)"[^"]*\z/, 1] || txt[[i - 400, 0].max...i].scan(/"title":"([^"]+)"/).flatten.last
    series.each do |s|
      next unless s.is_a?(Hash) && s['points']
      s['points'].each { |p| rows << { 'chart' => title, 'series' => s['label'], 'date' => p['date'], 'value' => p['value'] } }
    end
  end
  rows.uniq!
  TU.qa(SRC, 'linear charts', rows.any?, "#{rows.map { |r| r['chart'] }.uniq.size} charts, #{rows.size} points, through #{rows.map { |r| r['date'] }.compact.max}")
  TU.write_csv('linear_charts', rows)
rescue => e
  TU.qa(SRC, 'linear', false, e.message)
end

# ---------- tokensperday.com ----------
begin
  html = TU.get('https://tokensperday.com')
  TU.save_raw('tokensperday/index.html', html)
  rows = []
  %w[total country company].each do |grp|
    each_array_after(html, grp) do |_, arr|
      arr.each do |s|
        next unless s.is_a?(Hash) && s['pts']
        s['pts'].each do |p|
          rows << { 'group' => grp, 'series' => s['name'], 'date' => Time.at(p['t'] / 1000).utc.to_date.iso8601,
                    'tokens_per_day_trillions' => p['v'], 'measured_point' => p['real'], 'series_is_estimate' => s['estimated'] }
        end
      end
      break
    end
  end
  model = html[/const model = (\{[^;]+\});/, 1]
  anchor = model ? JSON.parse(model) : {}
  TU.write_csv('tokensperday_series', rows)
  TU.qa(SRC, 'tokensperday', rows.any?, "#{rows.size} points; estimate anchored at #{anchor['anchor_t']}T on #{anchor['anchor_date']} (growth #{anchor['annual_growth']}x/yr: #{anchor['growth_source']})")
rescue => e
  TU.qa(SRC, 'tokensperday', false, e.message)
end

# ---------- Epoch AI usage disclosures ----------
begin
  body = TU.get('https://epoch.ai/data/ai_companies_usage_reports.csv')
  TU.save_raw('epoch/ai_companies_usage_reports.csv', body)
  File.write(File.join(TU::CLEAN, 'epoch_ai_usage_reports.csv'), body)
  n = CSV.parse(body, headers: true).size
  TU.qa(SRC, 'epoch usage reports', n > 0, "#{n} disclosures")
rescue => e
  TU.qa(SRC, 'epoch', false, e.message)
end
puts 'web_misc done'
