// قياس زمن تقسيم نص كبير (عيب #4: كان ٢٣٤٠٠ حرف = ١٢٦١ مللي).
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/pagination.dart';

void main() {
  test('تقسيم ٢٣٤٠٠ حرف بيخلص بسرعة', () {
    const unit = 'القراءة هي الباب الذي يدخل منه الإنسان إلى عالم المعرفة. ';
    final text = unit * (23400 ~/ unit.length);
    final sw = Stopwatch()..start();
    final pag = paginateText(text, width: 320, height: 520, fontSize: 18);
    sw.stop();
    // ignore: avoid_print
    print('QAREE_BENCH chars=${text.length} pages=${pag.count} ms=${sw.elapsedMilliseconds}');
    expect(pag.count, greaterThan(1));
    expect(sw.elapsedMilliseconds, lessThan(800));
  });
}
