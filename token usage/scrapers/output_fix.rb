# Correction for visible output tokens before 25-Jul-2026 (found 30-Dec-2026).
# The senior associate's per-model file (inputs/codex/...) shows visible output per request falling by more than half overnight on 25-Jul at almost every model, with requests, input and
# reasoning unchanged. From 25-Jul its tokens equal OpenRouter's official daily totals exactly; before, they run 2-5% above them, by about the extra visible output.
# So, up to 24-Jul:  visible output = official tokens - input - reasoning   (models in the official daily top 50)
#                    visible output x the matched models' average ratio       (all other models; by open / closed weight)
# Usage: fix = OutputFix.new(CODEX); fix.visible(row) and fix.total(row) take a CSV row of that file.
require_relative 'common'
class OutputFix
  LAST = '2026-07-24'.freeze
  attr_reader :ratio, :covered
  def self.base(m) m.to_s.sub(/-20\d{6}\z/, '').sub(/-20\d\d-\d\d-\d\d\z/, '') end
  def initialize(codex)
    off = Hash.new(0.0)
    TU.read_csv('or_rankings_daily_all').each { |r| off[[self.class.base(r['model_clean']), r['date']]] += r['total_tokens'].to_f if r['date'] >= '2026-05-01' && r['date'] <= LAST }
    x = Hash.new { |h, k| h[k] = [0.0, 0.0, nil] }
    CSV.foreach(codex, headers: true) do |r|
      next unless r['source_kind'].to_s.start_with?('live') && r['date'] >= '2026-05-01' && r['date'] <= LAST
      a = x[key(r)]; a[0] += r['output_tokens_visible'].to_f; a[1] += r['input_tokens'].to_f + r['reasoning_tokens'].to_f; a[2] = r['weight_availability']
    end
    @f = {}; s = Hash.new { |h, k| h[k] = [0.0, 0.0] }; tot = [0.0, 0.0]
    x.each do |k, (v, rest, w)|
      tot[1] += v + rest
      next unless off.key?(k) && v > 0
      imp = off[k] - rest
      next if imp <= 0 || off[k] < 0.6 * (v + rest)
      @f[k] = [imp / v, 1.0].min; tot[0] += v + rest
      [w, :all].each { |g| s[g][0] += v * @f[k]; s[g][1] += v }
    end
    @ratio = s.map { |g, (a, b)| [g, a / b] }.to_h; @covered = tot[0] / tot[1]
  end
  def key(r) [self.class.base(r['model_clean']), r['date']] end
  def visible(r)
    v = r['output_tokens_visible'].to_f
    r['date'] > LAST || r['date'] < '2026-05-01' ? v : v * (@f[key(r)] || @ratio[r['weight_availability']] || @ratio[:all])
  end
  def total(r) r['total_tokens_prompt_plus_completion'].to_f - r['output_tokens_visible'].to_f + visible(r) end
end
