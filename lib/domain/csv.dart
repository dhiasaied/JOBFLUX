/// Small CSV reader and writer for contacts (RFC 4180 quoting).
String writeCsv(List<List<String>> rows) => rows.map((r) => r.map(_cell).join(',')).join('\r\n');

String _cell(String s) {
  // A leading = + - @ would run as a formula when opened in a spreadsheet.
  final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(s) ? "'$s" : s;
  return safe.contains(RegExp('[",\r\n]')) ? '"${safe.replaceAll('"', '""')}"' : safe;
}

List<List<String>> readCsv(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  final s = input.replaceAll('\r\n', '\n').replaceFirst('\uFEFF', '');
  // Pasting from a spreadsheet gives tabs instead of commas.
  final head = s.split('\n').first;
  final sep = head.contains('\t') ? '\t' : !head.contains(',') && head.contains(';') ? ';' : ',';
  void endCell() {
    row.add(cell.toString().trim());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.isNotEmpty)) rows.add(row);
    row = [];
  }

  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (quoted) {
      if (ch == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"' && cell.isEmpty) {
      quoted = true;
    } else if (ch == sep) {
      endCell();
    } else if (ch == '\n') {
      endRow();
    } else {
      cell.write(ch);
    }
  }
  endRow();
  return rows;
}
