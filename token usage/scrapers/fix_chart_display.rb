# One-off, 30-Dec-2026 (Andrew's OK): chart display fixes. No data and no wording of Peter's changes; event labels move to their real dates.
require_relative 'build_workbook'
WT = 'Weekly Total Token'; OC = 'Open Closed'; DR = 'Open vs Closed Drivers'
osa(tell('set calculation to calculation manual'), 'fd0')
# --- Open Closed: dates instead of serial numbers; monthly table and chart through November (rows 12-24, AN5:AN9)
osa(tell("repeat with i from 1 to 6\nset ch to chart of chart object i of worksheet #{q(OC)} of wb\nset number format of tick labels of (get axis ch axis type category axis) to \"d-mmm\"\nend repeat"), 'fd1')
b = ["set s to worksheet #{q(OC)} of wb", 'set number format of range "AN8:AN9" of s to (get number format of range "AN7" of s)', 'set formula of range "AN8:AN9" of s to "=EDATE(AN7,1)"',
     'copy range range "AK15:AQ15" of s destination range "AK16:AQ16" of s', 'copy range range "AK15:AQ15" of s destination range "AK17:AQ17" of s']
unless osa(tell("return string value of range \"AL18\" of worksheet #{q(OC)} of wb"), 'fd_chk').strip.start_with?('MoM')
  # the MoM block (rows 16-20) moves down two rows first
  # (Excel's AppleScript has no usable cut here: copy as formulas, rewritten for the new rows)
  hd = %w[AL AM AQ].map { |c| [c, osa(tell("return string value of range \"#{c}16\" of worksheet #{q(OC)} of wb"), 'fd_h').strip] }
  osa(tell("set s to worksheet #{q(OC)} of wb\ncopy range range \"AK16:AQ20\" of s destination range \"AK18:AQ22\" of s\n" + hd.map { |c, v| "set value of range \"#{c}18\" of s to #{q(v)}" }.join("\n") +
          "\nset formula of range \"AK19:AK22\" of s to \"=AK12\"\n" + %w[AL AM AO AQ].map { |c| "set formula of range \"#{c}20:#{c}22\" of s to \"=+#{c}13/#{c}12-1\"" }.join("\n")), 'fd2')
  osa(tell(b.join("\n")), 'fd3')
  osa(tell("set s to worksheet #{q(OC)} of wb\ncopy range range \"AK22:AQ22\" of s destination range \"AK23:AQ23\" of s\ncopy range range \"AK22:AQ22\" of s destination range \"AK24:AQ24\" of s\ncalculate s"), 'fd4')
end
ser = [%w[AL 11 12 17], %w[AM 11 12 17], %w[AL 18 19 24], %w[AM 18 19 24], %w[AQ 11 12 17], %w[AQ 18 19 24]] # same order as the chart's own series
osa(tell("set ch to chart of chart object 7 of worksheet #{q(OC)} of wb\n" + ser.each_with_index.map { |(c, h, x, y), i| "set name of series #{i + 1} of ch to \"='#{OC}'!$#{c}$#{h}\"\nset series values of series #{i + 1} of ch to \"='#{OC}'!$#{c}$#{x}:$#{c}$#{y}\"\nset xvalues of series #{i + 1} of ch to \"='#{OC}'!$AK$12:$AK$17\"" }.join("\n")), 'fd5')
# --- Drivers: names on Peter's ratio chart, axis decimals, unit
osa(tell(<<~AS), 'fd6')
  repeat with co in (get chart objects of worksheet #{q(DR)} of wb)
    set ch to chart of co
    set t to ""
    try
      set t to caption of chart title of ch
    end try
    if t is "Reasoning tokens (K)" then set number format of tick labels of (get axis ch axis type value axis) to "0.00"
    if t is "Visible output tokens" then set caption of chart title of ch to "Visible output tokens (K)"
    if (count of series of ch) is 4 and (formula of series 1 of ch) contains "$AH$" then
      set has title of ch to true
      set caption of chart title of ch to "Open vs. closed-weight (excl. TypeSafe): % difference in tokens per request, by type"
      set font size of font object of chart title of ch to 11
      set name of series 1 of ch to "='#{DR}'!$Q$85"
      set name of series 2 of ch to "='#{DR}'!$R$85"
      set name of series 3 of ch to "='#{DR}'!$S$85"
      set name of series 4 of ch to "='#{DR}'!$T$85"
      repeat with i from 1 to 4
        set xvalues of series i of ch to "='#{DR}'!$A$86:$A$117"
      end repeat
      set cx to (get axis ch axis type category axis)
      set number format of tick labels of cx to "d-mmm"
      set tick label position of cx to tick label position low
    end if
  end repeat
AS
# --- Weekly Total Token: missing title, clipped axis
osa(tell(<<~AS), 'fd7')
  set s to worksheet #{q(WT)} of wb
  set ch to chart of chart object 13 of s
  set has title of ch to true
  set caption of chart title of ch to "Weekly Tokens: Closed-Weight vendors (B)"
  set ch to chart of chart object 6 of s
  set vx to (get axis ch axis type value axis which axis primary axis)
  set maximum scale of vx to 600
  set minimum scale of vx to -120
  set major unit of vx to 120
AS
# --- Peter's event labels at their dates: [box name or index, left, top, width, height]; arrows [index, left, top, width, height]
mv = lambda do |co, list|
  osa(tell("set ss to (get shapes of (chart of chart object #{co} of worksheet #{q(WT)} of wb))\n" + list.map { |i, l, t, w, h|
    "set x to item #{i} of ss\nset left position of x to #{l}\nset top of x to #{t}\nset width of x to #{w}\nset height of x to #{h}" }.join("\n")), "fd_mv#{co}")
end
x4 = ->(d) { 32.5 + (Date.parse(d) - Date.parse('2026-05-18')) * 440.0 / 217 }; x2 = ->(d) { 26.8 + (Date.parse(d) - Date.parse('2026-06-01')) * 266.2 / 203 }; x3 = ->(d) { 29.8 + (Date.parse(d) - Date.parse('2026-06-08')) * 194.7 / 196 }
EV = { op: '2026-05-28', fr: '2026-06-09', fp: '2026-06-13', rr: '2026-07-01', g: '2026-07-09', k: '2026-07-16', pd: '2026-07-30' }.freeze # price cut: week usage jumped (Luna 129B to 591B on 31-Jul)
# chart 4: earliest event highest, so no arrow crosses a label
row = ->(i) { 21 + 12.5 * i }
y4 = 152
mv.(4, [[:op, 11, 12], [:fr, 5, 6], [:fp, 9, 10], [:rr, 7, 8], [:k, 13, 14], [:pd, 3, 4]].each_with_index.flat_map { |(e, bx, ar), i|
  x = x4.(EV[e]); [[bx, x - 4, row.(i), e == :pd ? 74 : 118, e == :pd ? 34 : 20], [ar, x, row.(i) + 17, 0.5, y4 - row.(i) - 17]] } + [[1, x4.(EV[:g]) + 1, 167, 110, 20], [2, x4.(EV[:g]), 160, 0.5, 22]]) # its arrow points up, so its label sits below the line
mv.(2, [[5, x2.(EV[:fr]) - 4, 34, 100, 20], [6, x2.(EV[:fr]), 51, 0.5, 78], [7, x2.(EV[:rr]) - 4, 46, 72, 40], [8, x2.(EV[:rr]), 84, 0.5, 43],
        [9, x2.(EV[:fp]) - 6, 178, 90, 20], [10, x2.(EV[:fp]), 140, 0.5, 40], [1, x2.(EV[:g]) - 6, 146, 125, 36], [2, x2.(EV[:g]), 137, 0.5, 12],
        [3, x2.(EV[:pd]) - 6, 126, 140, 20], [4, x2.(EV[:pd]), 108, 0.5, 20]])
mv.(3, [[3, x3.(EV[:fp]) - 4, 60, 82, 20], [4, x3.(EV[:fp]), 78, 0.5, 80], [1, x3.(EV[:k]) - 4, 74, 88, 20], [2, x3.(EV[:k]), 92, 0.5, 64]])
# chart 6 (monthly): arrows keep their month now that the axis runs to December; text moves with them
x6 = ->(x) { 30.3 + (x - 30.3) * 0.749 }
mv.(6, [[8, 63.6, 118.6, 5, 21.8], [9, 130, 68.4, 12.6, 59.2], [10, 251.8, 63.9, 1, 36.7], [11, 325.9, 113.4, 0.6, 13.4], [12, 411.1, 77.4, 16.3, 29.3], [13, 479.9, 85.6, 3.6, 9.7], [15, 529.4, 151.6, 17.2, 9.7]].map { |i, x, *r| [i, x6.(x), *r] } +
        [[3, 30, 83.2, 121.9, 37.5], [1, 70, 21.9, 114.6, 54], [2, 158, 17.2, 162.5, 52.6], [4, 210, 80.3, 119.1, 33.1], [5, 245, 49.5, 128.7, 35.4], [6, 343, 60, 128.7, 25.6], [7, 378, 13.5, 207.6, 46.6], [14, 312, 156, 222.9, 36.9]])
LOG << [WT, 'Charts', 'Event labels on three charts moved to their real dates (they were drawn when the charts ended in summer); missing title added; monthly chart axis no longer cuts off the tallest bars']
LOG << [OC, 'Charts; AK16:AQ24, AN8:AN9', 'Chart axes show dates instead of serial numbers; monthly table and chart extended to October and November']
LOG << [DR, 'Charts', 'Title, series names and dates added to the ratio chart (AH:AK); reasoning axis shows two decimals; unit added to the visible output title']
osa(tell("set calculation to calculation automatic\ncalculate\nsave wb"), 'fd_save'); puts 'display fixes saved'
