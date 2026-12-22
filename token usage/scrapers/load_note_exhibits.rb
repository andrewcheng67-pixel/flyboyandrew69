# Writes the note exhibits (clean/note_exhibits.json from note_exhibits.rb) to a "Note Exhibits" tab of
# Token-Tracker_Dec-2026.xlsx and draws one Bernstein-format chart per exhibit:
#   Arial; theme palette (#1E9BD7, #1F497D, #1CD8C0, #0E6C60, #8C8C8C, #43377D); legend at the bottom;
#   no gridlines; 2pt lines; no chart border; title ~9.6pt not bold.
# Also saves each chart as exports/note_exhibits/exhibit_NN.png (via the clipboard) for BlueMatrix.
# The workbook must be open in Excel. Back it up first (raw/backups). Usage: ruby scrapers/load_note_exhibits.rb
require_relative 'common'
require 'json'
require 'shellwords'

WB = 'Token-Tracker_Dec-2026.xlsx'
SHEET = 'Note Exhibits'
OUT = File.join(TU::ROOT, 'exports', 'note_exhibits')
Dir.mkdir(OUT) unless Dir.exist?(OUT)
blocks = JSON.parse(File.read(File.join(TU::ROOT, 'clean', 'note_exhibits.json')))

def osa(script)
  f = File.join(TU::RAW, 'note_exhibits.applescript')
  File.write(f, script)
  out = `osascript #{Shellwords.escape(f)} 2>&1`
  raise "AppleScript failed: #{out[0, 300]}" unless $?.success?
  out.strip
end

def q(s) '"' + s.to_s.gsub('\\', '\\\\\\\\').gsub('"', '\\"') + '"' end
def col(n) s = ''; n += 1; while n > 0; n, r = (n - 1).divmod(26); s = (65 + r).chr + s; end; s end
def val(v) v.nil? ? '""' : (v.is_a?(Numeric) ? v.to_s : q(v)) end

CT = { 'column' => 'column clustered', 'clustered' => 'column clustered', 'line' => 'line chart', 'bar' => 'bar clustered', 'stacked' => 'column stacked 100' }.freeze

# fresh sheet
osa(<<~AS)
  tell application "Microsoft Excel"
    set display alerts to false
    set wb to workbook #{q(WB)}
    try
      delete worksheet #{q(SHEET)} of wb
    end try
    try
      delete worksheet "ZZ Proto" of wb
    end try
    set ws to make new worksheet at end of wb
    set name of ws to #{q(SHEET)}
    set value of range "A1" of ws to "Exhibits for the token usage note (Token Usage Tracker - Q4 Update, Details section). Built by scrapers/note_exhibits.rb + load_note_exhibits.rb; data through #{TU::TODAY - 1}."
    set display alerts to true
  end tell
AS

# Blocks are stacked so no data range runs into the next block: at least 24 rows each (room for the chart),
# more when an exhibit has many rows (Ex 4 has ~43 weeks). A fixed 24-row step made Ex 4's chart pick up Ex 5's
# block (found 21-Dec when the BlueMatrix plug-in published it).
next_r = 3
blocks.each do |b|
  n = b['n']; r0 = next_r
  hdr = b['header']; rows = b['rows']; w = hdr.size
  next_r = r0 + [24, rows.size + 8].max
  last_col = col(w - 1)
  data = ([hdr] + rows.map { |r| r + [nil] * (w - r.size) })
  # category labels are text: prefix with an apostrophe so Excel doesn't turn "Jan-26" into a date
  data = data.each_with_index.map { |r, i| i.zero? ? r : ["'" + r[0].to_s] + r[1..] }
  list = '{' + data.map { |r| '{' + r.map { |v| val(v) }.join(', ') + '}' }.join(', ') + '}'
  rng = "A#{r0 + 3}:#{last_col}#{r0 + 3 + rows.size}"
  plot_cols = b['plot_cols'] ? b['plot_cols'].map { |i| i } : (1...w).to_a
  src_last = col(plot_cols.max)
  src = "A#{r0 + 3}:#{src_last}#{r0 + 3 + rows.size}"
  blanks = []
  rows.each_with_index { |r, i| r.each_with_index { |v, j| blanks << "#{col(j)}#{r0 + 4 + i}" if v.nil? } }
  y2 = (b['y2'] || []).map { |i| plot_cols.index(i) + 1 }
  series_n = plot_cols.size
  pal = [[30, 155, 215], [31, 73, 125], [28, 216, 192], [14, 108, 96], [140, 140, 140], [67, 55, 125]]
  # line series: 2pt in the theme palette (setting the weight alone resets the colour to black)
  line_s = b['type'] == 'line' ? (1..series_n).to_a : y2
  y2_lines = y2.map { |s| "set axis group of series #{s} of ch to secondary axis\n      try\n        set chart type of series #{s} of ch to line chart\n      end try" }.join("\n      ")
  cat_axis = "(get axis ch axis type category axis which axis primary axis)"
  bar_fix = (b['type'] == 'bar' ? "try\n        set reverse plot order of #{cat_axis} to true\n      end try\n      " : '') +
            "try\n        set tick label position of #{cat_axis} to tick label position low\n      end try"
  weight = line_s.map { |s| c = pal[(s - 1) % pal.size]; "try\n        set weight of border of series #{s} of ch to border weight medium\n        set color of border of series #{s} of ch to {#{c.join(', ')}}\n      end try" }.join("\n      ")
  png = File.join(OUT, format('exhibit_%02d.png', n))
  osa(<<~AS)
    tell application "Microsoft Excel"
      set wb to workbook #{q(WB)}
      set ws to worksheet #{q(SHEET)} of wb
      set value of range "A#{r0}" of ws to #{q("EXHIBIT #{n}: #{b['caption']}")}
      set bold of font object of range "A#{r0}" of ws to true
      set value of range "A#{r0 + 1}" of ws to #{q("Source: #{b['source']}" + (b['note'] ? " (#{b['note']})" : ''))}
      set value of range #{q(rng)} of ws to #{list}
      set bold of font object of range "A#{r0 + 3}:#{last_col}#{r0 + 3}" of ws to true
      #{blanks.map { |c| "clear contents range #{q(c)} of ws" }.join("\n      ")}
      set lp to (left position of range "I1" of ws)
      set tp to (top of range "A#{r0 + 2}" of ws)
      set co to make new chart object at end of ws with properties {left position:lp, top:tp, width:480, height:288}
      set ch to chart of co
      set source data ch source (range #{q(src)} of ws) plot by by columns
      set chart type of ch to #{CT[b['type']]}
      #{y2_lines}
      set has title of ch to true
      set caption of chart title of ch to #{q(b['title'])}
      set has legend of ch to #{series_n > 1}
      #{series_n > 1 ? 'set position of legend object of ch to legend position bottom' : ''}
      try
        set has major gridlines of (get axis ch axis type value axis which axis primary axis) to false
      end try
      #{weight}
      #{bar_fix}
      set name of font object of chart area object of ch to "Arial"
      set font size of font object of chart area object of ch to 8
      set font size of font object of chart title of ch to 9.6
      set bold of font object of chart title of ch to false
      try
        set line style of border of chart area object of ch to line style none
      end try
      copy picture co appearance screen format picture
    end tell
    set d to (the clipboard as «class PNGf»)
    set f to open for access (POSIX file #{q(png)}) with write permission
    set eof f to 0
    write d to f
    close access f
  AS
  puts "exhibit #{n}: #{rows.size} rows, #{series_n} series#{y2.any? ? ', secondary axis' : ''} -> #{File.basename(png)}"
end
osa(%(tell application "Microsoft Excel" to save workbook #{q(WB)}))
puts 'note exhibits loaded and saved'
# numbers become links to the data tabs, and the new tab goes back to its place at the front
system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'link_workbook.rb'), '--reset-cutoff') && system('ruby', '-E', 'UTF-8:UTF-8', File.join(__dir__, 'organize_workbook.rb'))
