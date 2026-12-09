# Ramp AI Index (ramp.com/data/ai-index): corporate AI adoption + spend (monthly, from card/bill-pay data)
# and the "Tokenomics" token datasets (weekly volume/spend index by maker and model, token-type mix,
# realised prices, discounts) from Ramp AI Token Spend Management.
require_relative 'common'

SRC = 'ramp'
PAGE = 'https://ramp.com/data/ai-index'
TOK  = 'https://ramp.com/data/ai-index/token-data'

# ---- 1) Monthly datasets embedded in the page ----
html = TU.get(PAGE)
TU.save_raw('ramp/ai_index_page.html', html)
txt = html.gsub('\\"', '"')

def grab_array(txt, key)
  i = txt.index("\"#{key}\":[") or return nil
  j = txt.index('[', i)
  depth = 0
  txt[j..-1].each_char.with_index do |c, n|
    depth += 1 if c == '['
    depth -= 1 if c == ']'
    return JSON.parse(txt[j..j + n].gsub('"$undefined"', 'null')) if depth.zero?
  end
  nil
end

{ 'adoptionOverall' => 'ramp_adoption_overall', 'adoptionVendor' => 'ramp_adoption_vendor',
  'adoptionIndustry' => 'ramp_adoption_industry', 'adoptionSize' => 'ramp_adoption_size',
  'adoptionState' => 'ramp_adoption_state', 'spendPerEmployee' => 'ramp_spend_per_employee',
  'spendPerEmployeeCurated' => 'ramp_spend_per_employee_by_dimension', 'overall' => 'ramp_ai_share_of_spend',
  'sector' => 'ramp_ai_share_of_spend_sector' }.each do |key, name|
  arr = grab_array(txt, key)
  unless arr.is_a?(Array) && arr.any?
    TU.qa(SRC, "page dataset #{key}", false, 'not found - page layout may have changed')
    next
  end
  TU.write_csv(name, arr)
  d = arr.map { |r| r['date_month'] || r['my_date'] }.compact.sort
  TU.qa(SRC, "page dataset #{key}", true, "#{arr.size} rows #{d.first}..#{d.last}")
end

# ---- 2) Token datasets (JSON endpoints used by the Tokenomics charts) ----
%w[tokenVolumes tokenTypes tokenPrices tokenDiscounts].each do |k|
  body = TU.get("#{TOK}/#{k}")
  TU.save_raw("ramp/#{k}.json", body)
  rows = JSON.parse(body)
  name = { 'tokenVolumes' => 'ramp_token_volume_spend_weekly', 'tokenTypes' => 'ramp_token_types_weekly',
           'tokenPrices' => 'ramp_token_prices_daily', 'tokenDiscounts' => 'ramp_token_discounts_daily' }[k]
  TU.write_csv(name, rows)
  d = rows.map { |r| r['period_start'] || r['usage_date'] }.compact.sort
  TU.qa(SRC, "token dataset #{k}", rows.any?, "#{rows.size} rows #{d.first}..#{d.last}")
end

# ---- 3) Model Serving & Inference category snapshot (added 9-Dec-2026) ----
# Ramp publishes only the current month here (share of businesses using model-serving/inference tools, and each
# vendor's adoption rate among businesses buying in the category); no history. We keep one row per vendor per
# month so a series builds up. OpenRouter is no longer listed in this category (dropped after Aug-26), which is why
# the original "OpenRouter adjusted for adoption" charts on Model serving share are discontinued.
begin
  cat_url = 'https://ramp.com/vendors/categories/model-serving-inference'
  ch = TU.get(cat_url)
  TU.save_raw('ramp/model_serving_category.html', ch)
  txt = ch.gsub('\\"', '"')
  m = txt.match(/rely on Model Serving (?:&amp;|&|\\u0026) Inference tools reached ([\d.]+)% in ([A-Z][a-z]+ \d{4})/)
  month = m && Date.parse("1 #{m[2]}").strftime('%Y-%m')
  vendors = txt.scan(/"keyStats":\{"adoptionRateValue":([\d.]+),"adoptionRateYoyChange":(-?[\d.]+|null)\}.*?"name":"([^"]+)","pathname"/).uniq { |r| r[2] }
  if month && !vendors.empty?
    snap = TU.read_csv('ramp_model_serving_category') rescue []
    snap.reject! { |r| r['month'] == month }
    snap << { 'month' => month, 'snapshot_date' => TU::TODAY.iso8601, 'vendor' => 'ALL (share of businesses using category)', 'adoption_rate' => (m[1].to_f / 100).round(6), 'yoy_change' => nil }
    vendors.each { |v, y, n| snap << { 'month' => month, 'snapshot_date' => TU::TODAY.iso8601, 'vendor' => n, 'adoption_rate' => v.to_f, 'yoy_change' => y == 'null' ? nil : y.to_f } }
    TU.write_csv('ramp_model_serving_category', snap.sort_by { |r| [r['month'], r['vendor']] })
  end
  TU.qa(SRC, 'model serving category snapshot', month && vendors.size >= 5, "#{month}: category #{m && m[1]}%, #{vendors.size} vendors, OpenRouter listed: #{vendors.any? { |r| r[2] =~ /openrouter/i }}")
rescue => e
  TU.qa(SRC, 'model serving category snapshot', false, e.message[0, 120])
end
puts 'ramp done'
