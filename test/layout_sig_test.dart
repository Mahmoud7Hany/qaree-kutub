// بصمة المقاس: كارت المكتبة مايعرضش نسبة ومتبقي من تقسيم مقاس تاني.
//
// العيب اللي الاختبار ده بيقفله: كارت «رحلة في عالم القراءة» على الديسكتوب
// كان بيقول «٢٩٪ · فاضل ١٢ صفحة» والكتاب على المقاس ده ٨ صفحات بس،
// والأرقام ما كانتش بتتحسب تاني غير لما الكتاب يتفتح.
import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/models.dart';
import 'package:qaree_kutub/reading_progress.dart';

void main() {
  test('نفس المقاس = نفس البصمة', () {
    final a = layoutSigOf(const Size(1000, 800), 1.0);
    final b = layoutSigOf(const Size(1005, 795), 1.0);
    expect(a, b);
  });

  test('موبايل وديسكتوب بصمتين مختلفتين', () {
    final mobile = layoutSigOf(const Size(390, 844), 1.0);
    final desktop = layoutSigOf(const Size(1500, 900), 1.0);
    expect(mobile == desktop, isFalse);
    expect(progressMatchesLayout(savedSig: mobile, currentSig: desktop),
        isFalse);
    expect(progressMatchesLayout(savedSig: desktop, currentSig: desktop),
        isTrue);
  });

  test('حجم خط مختلف يلغي البصمة (تقسيم تاني)', () {
    final s1 = layoutSigOf(const Size(1000, 800), 1.0);
    final s2 = layoutSigOf(const Size(1000, 800), 1.3);
    expect(progressMatchesLayout(savedSig: s1, currentSig: s2), isFalse);
  });

  test('كتاب اتخزن قبل البصمة (مفيش بصمة) مايعرضش أرقام', () {
    expect(progressMatchesLayout(savedSig: '', currentSig: '25x20@1.00'),
        isFalse);
  });

  test('البصمة بتتحفظ مع الكتاب وبتترجع من الماب', () {
    final b = Book(
      id: 'x',
      title: 'ت',
      kind: 'text',
      totalPages: 8,
      lastOpenedAt: 1,
      createdAt: 1,
      layoutSig: '25x20@1.00',
    );
    expect(Book.fromMap(b.toMap()).layoutSig, '25x20@1.00');
  });
}
