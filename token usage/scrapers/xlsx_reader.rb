# Minimal stdlib-only .xlsx reader (unzip + REXML). Values come back as strings; dates as Excel serials.
require %q(rexml/document)
require %q(open3)

# read_xlsx(path) -> { sheet_name => [[cell, ...], ...] }
def read_xlsx(path)
  entry = ->(name) { out, st = Open3.capture2('unzip', '-p', path, name); st.success? ? out.force_encoding('UTF-8') : nil }
  ss = []
  if (x = entry.('xl/sharedStrings.xml'))
    ss =REXML::XPath.match(REXML::Document.new(x), '//si').map { |si| REXML::XPath.match(si, './/t').map { |t| t.text.to_s }.join }
  end
  rels = REXML::Document.new(entry.('xl/_rels/workbook.xml.rels'))
  target = {}
  REXML::XPath.match(rels, '//Relationship').each { |r| target[r.attributes['Id']] = r.attributes['Target'].sub(%r{\A/?(xl/)?}, '') }
  wb = REXML::Document.new(entry.('xl/workbook.xml'))
  sheets = {}
  REXML::XPath.match(wb, '//sheet').each do |s|
    rid = s.attributes['r:id'] || s.attributes['id']
    xml = entry.("xl/#{target[rid]}") or next
    rows = []
    REXML::XPath.match(REXML::Document.new(xml), '//sheetData/row').each do |row|
      cells = []
      REXML::XPath.match(row, 'c').each do |c|
        col = c.attributes['r'][/\A[A-Z]+/].each_char.reduce(0) { |a, ch| a * 26 + ch.ord - 64 } - 1
        v = c.elements['v']&.text
        v = c.attributes['t'] == 's' ? ss[v.to_i] : (c.attributes['t'] == 'inlineStr' ? REXML::XPath.match(c, './/t').map(&:text).join : v)
        cells[col] = v
      end
      rows << cells
    end
    sheets[s.attributes['name']] = rows
  end
  sheets
end
