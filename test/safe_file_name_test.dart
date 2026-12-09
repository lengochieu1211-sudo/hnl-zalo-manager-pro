import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hnl_zalo_manager/main.dart';

void main() {
  test('filename sanitization removes traversal separators', () {
    expect(safeFileName('../secret\\data.pdf'), '.._secret_data.pdf');
    expect(safeFileName('..'), '_');
    expect(safeFileName(''), 'unnamed_file');
    expect(safeFileName('report:2026?.pdf'), 'report_2026_.pdf');
  });
  test('long Vietnamese and emoji names remain valid UTF-8 path segments', () {
    final name = safeFileName('${List.filled(100, 'đ😀').join()}.pdf');
    expect(utf8.encode(name).length, lessThanOrEqualTo(160));
    expect(name.endsWith('.pdf'), isTrue);
    expect(name.contains('\uFFFD'), isFalse);
  });
  test('filename length is bounded', () {
    expect(safeFileName(List.filled(400, 'a').join()).length, 160);
    expect(safeFileName('${List.filled(300, 'a').join()}.pdf').endsWith('.pdf'), isTrue);
    expect(safeFileName('${List.filled(300, 'a').join()}.pdf').length, 160);
  });
}
