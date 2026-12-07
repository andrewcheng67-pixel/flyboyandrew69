# Shared helpers for the token-usage scrapers (Ruby 2.6 stdlib only - macOS system Ruby).
require 'net/http'
require 'uri'
require 'json'
require 'csv'
require 'date'
require 'fileutils'

Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

module TU
  ROOT  = File.expand_path('..', __dir__)
  TODAY = Date.today
  RAW   = File.join(ROOT, 'raw', TODAY.iso8601)
  CLEAN = File.join(ROOT, 'clean')
  UA    = 'Mozilla/5.0 (Macintosh; research data collection)'
  FileUtils.mkdir_p([RAW, CLEAN])

  # Labs flagged "Chinese" in Monthly Total Token_Lab row 3 (kept in sync with the model)
  CHINESE_AUTHORS = %w[alibaba baai baidu bytedance bytedance-seed deepseek dots-studio inclusionai kwaipilot
                       meituan minimax moonshotai nex-agi qwen stepfun tencent thudm xiaomi z-ai zhipuai].freeze

  module_function

  # GET with retries + polite backoff. Returns body string (raises after retries / on 4xx).
  def get(url, headers: {}, tries: 4, sleep_s: 0.25)
    uri = URI(url)
    last = nil
    tries.times do |i|
      begin
        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 20, read_timeout: 90) do |h|
          req = Net::HTTP::Get.new(uri)
          req['User-Agent'] = UA
          req['Accept'] = 'application/json, text/html;q=0.9, */*;q=0.8'
          headers.each { |k, v| req[k] = v }
          res = h.request(req)
          if res.is_a?(Net::HTTPSuccess)
            sleep sleep_s
            return res.body.force_encoding('UTF-8')
          end
          raise ArgumentError, "HTTP #{res.code} for #{url}" if %w[400 401 403 404].include?(res.code)
          raise "HTTP #{res.code} for #{url}"
        end
      rescue ArgumentError
        raise
      rescue => e
        last = e
        # rate limited -> wait much longer (honour Retry-After style pacing)
        sleep(e.message.include?('HTTP 429') ? 30 * (i + 1) : 2**i)
      end
    end
    raise last
  end

  def get_json(url, **kw)
    JSON.parse(get(url, **kw))
  end

  # Save the untouched response under raw/<run date>/
  def save_raw(name, body)
    path = File.join(RAW, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, body.is_a?(String) ? body : JSON.pretty_generate(body))
    path
  end

  # Write rows (array of hashes) to clean/<name>.csv
  def write_csv(name, rows, headers = nil)
    headers ||= rows.flat_map(&:keys).uniq
    path = File.join(CLEAN, "#{name}.csv")
    CSV.open(path, 'w') do |c|
      c << headers
      rows.each { |r| c << headers.map { |h| r[h] } }
    end
    path
  end

  def read_csv(name)
    path = File.join(CLEAN, "#{name}.csv")
    return [] unless File.exist?(path)
    CSV.read(path, headers: true).map(&:to_h)
  end

  # Merge new rows into an existing clean CSV by key; new rows win on overlap.
  def upsert_csv(name, rows, key_fields)
    old = read_csv(name)
    idx = {}
    old.each { |r| idx[key_fields.map { |k| r[k].to_s }] = r }
    rows.each { |r| idx[key_fields.map { |k| r[k].to_s }] = r.transform_values { |v| v.nil? ? nil : v.to_s } }
    merged = idx.values.sort_by { |r| key_fields.map { |k| r[k].to_s } }
    headers = (old.first ? old.first.keys : []) | rows.flat_map(&:keys)
    write_csv(name, merged, headers)
    merged
  end

  # For "top-N + Others" charts: a re-fetched period fully replaces the stored rows for that period
  # (otherwise series that dropped out of the top N leave stale rows behind). Periods not in the new
  # fetch (older history) are kept.
  def replace_periods_csv(name, rows, period_field, key_fields)
    periods = rows.map { |r| r[period_field].to_s }.uniq
    old = read_csv(name).reject { |r| periods.include?(r[period_field].to_s) }
    all = old + rows.map { |r| r.transform_values { |v| v.nil? ? nil : v.to_s } }
    all = all.sort_by { |r| key_fields.map { |k| r[k].to_s } }
    headers = (old.first ? old.first.keys : []) | rows.flat_map(&:keys)
    write_csv(name, all, headers)
    all
  end

  # QA log: one line per check, appended to clean/_qa_log.csv
  def qa(source, check, ok, detail = '')
    path = File.join(CLEAN, '_qa_log.csv')
    is_new = !File.exist?(path)
    CSV.open(path, 'a') do |c|
      c << %w[run_date source check result detail] if is_new
      c << [TODAY.iso8601, source, check, ok ? 'PASS' : 'FAIL', detail]
    end
    puts "  [#{ok ? 'PASS' : 'FAIL'}] #{source}: #{check} #{detail}"
    ok
  end

  def dupes?(rows, key_fields)
    keys = rows.map { |r| key_fields.map { |k| r[k].to_s } }
    keys.size != keys.uniq.size
  end

  # ---- Model name normalization (merge dated/variant slugs into one model) ----
  # openai/gpt-5.2-codex-20260114 -> openai/gpt-5.2-codex ; :free / :thinking etc. suffixes dropped
  def model_clean(slug)
    s = slug.to_s.downcase.sub(/:(free|beta|thinking|extended|nitro|floor|online|exacto)\z/, '')
    s = s.sub(/-(20\d{6})\z/, '')            # trailing -YYYYMMDD
    s = s.sub(/-(\d{2}-\d{2})\z/, '')        # trailing -MM-DD (e.g. qwen3.6-plus-04-02)
    s = s.sub(/-(0[1-9]|1[0-2])\d{2}\z/, '') # trailing -MMDD (e.g. kimi-k2.5-0127)
    s
  end

  def author(slug)
    slug.to_s.split('/').first.to_s
  end

  def chinese?(a)
    CHINESE_AUTHORS.include?(a)
  end

  # Monday of the week containing d
  def week_start(d)
    d - ((d.wday + 6) % 7)
  end
end
