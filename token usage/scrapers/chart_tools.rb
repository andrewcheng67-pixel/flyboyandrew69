# Bernstein-format chart builder for the workbook loaders (Arial, 8pt axes and legend, 9.6pt title, theme colours, legend at the bottom, no gridlines).
# mk_chart(sheet, name, anchor_top_left_cell, end_cell, title, series, opts)
#   series: [[name (text or "='Sheet'!$B$5"), values range, [r,g,b], :col | :line, :primary | :secondary], ...]; cats: category range
CPAL = [[30, 155, 215], [31, 73, 125], [28, 216, 192], [14, 108, 96], [140, 140, 140], [67, 55, 125], [165, 215, 239], [200, 200, 200]].freeze
def mk_chart(sheet, name, tl, br, title, cats, series, type: 'column stacked', fmt: '#,##0', fmt2: '0%', catfmt: nil, spacing: nil, gap: 50)
  sec = series.each_index.select { |i| series[i][4] == :secondary }
  line = type == 'line chart'
  osa(tell(<<~AS), "chart_#{name}")
    set ws to worksheet #{q(sheet)} of wb
    try
      delete chart object #{q(name)} of ws
    end try
    set l to left position of range "#{tl}" of ws
    set t to top of range "#{tl}" of ws
    set w to (left position of range "#{br}" of ws) - l - 6
    set h to (top of range "#{br}" of ws) - t - 6
    set co to make new chart object at end of ws with properties {left position:l, top:t, width:w, height:h}
    set name of co to #{q(name)}
    set ch to chart of co
    repeat while (count of series of ch) > 0 -- Excel pre-fills a new chart from the active cell's table
      delete series 1 of ch
    end repeat
    #{series.map { |n, v, _| "make new series at end of ch with properties {name:#{q(n)}, series values:#{q("='#{sheet}'!#{v}")}, xvalues:#{q("='#{sheet}'!#{cats}")}}" }.join("\n    ")} -- ranges must run down a column; along a row Excel makes one series per cell
    set chart type of ch to #{type}
    #{sec.map { |i| "set axis group of series #{i + 1} of ch to secondary axis\n    set chart type of series #{i + 1} of ch to line chart" }.join("\n    ")}
    #{series.each_with_index.map { |(_, _, c), i| line || sec.include?(i) ? "set color of border of series #{i + 1} of ch to {#{c.join(', ')}}\n    set weight of border of series #{i + 1} of ch to border weight medium" : "set color of interior object of series #{i + 1} of ch to {#{c.join(', ')}}" }.join("\n    ")}
    set cx to (get axis ch axis type category axis which axis primary axis)
    set vx to (get axis ch axis type value axis which axis primary axis)
    set has major gridlines of vx to false
    set number format of tick labels of vx to #{q(fmt)}
    #{sec.any? ? "set v2 to (get axis ch axis type value axis which axis secondary axis)\n    set number format of tick labels of v2 to #{q(fmt2)}" : ''}
    try
      set category type of cx to category scale
    end try
    #{catfmt ? "try\n      set number format of tick labels of cx to #{q(catfmt)}\n    end try" : ''}
    #{spacing ? "try\n      set tick label spacing of cx to #{spacing}\n    end try" : ''}
    try
      set tick label position of cx to tick label position low
    end try
    #{line ? '' : "try\n      set gap width of chart group 1 of ch to #{gap}\n    end try"}
    set has title of ch to true
    set caption of chart title of ch to #{q(title)}
    set has legend of ch to true
    set position of legend object of ch to legend position bottom
    set name of font object of chart area object of ch to "Arial"
    set font size of font object of chart area object of ch to 8
    set font size of font object of chart title of ch to 9.6
    set bold of font object of chart title of ch to false
    try
      set line style of border of chart area object of ch to line style none
    end try
  AS
end

# Table look used on the weekly tabs: Arial 9, bold headers on light blue, wrapped header row.
def style_table(sheet, c0, c1, hdr, last, group: true)
  osa(tell(<<~AS), "style_#{sheet}_#{c0}")
    set ws to worksheet #{q(sheet)} of wb
    set name of font object of range "#{c0}#{hdr - 1}:#{c1}#{last}" of ws to "Arial"
    set font size of font object of range "#{c0}#{hdr - 1}:#{c1}#{last}" of ws to 9
    set bold of font object of range "#{c0}#{group ? hdr - 1 : hdr}:#{c1}#{hdr}" of ws to true
    set wrap text of range "#{c0}#{hdr}:#{c1}#{hdr}" of ws to true
    set color of interior object of range "#{c0}#{hdr}:#{c1}#{hdr}" of ws to {231, 236, 245}
    set vertical alignment of range "#{c0}#{hdr}:#{c1}#{hdr}" of ws to vertical alignment bottom
  AS
end
