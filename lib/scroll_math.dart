// حساب الصفحة من هندسة الكروت — دالة نقية عشان تتختبر لوحدها.
// كانت الأرقام في وضع «تمرير متصل» بتتحسب من offset/maxScrollExtent في
// قائمة Lazy (تقدير)، وبتتحفظ كموضع قراءة. دلوقتي بناخد الصفحة اللي
// على أعلى الشاشة من أعلى كل كارت بالبكسل.
int pageIndexAtOffset(
  List<double> cardTops,
  double viewportTop, {
  int fallback = 1,
}) {
  var best = -1;
  var bestDy = double.negativeInfinity;
  for (var i = 0; i < cardTops.length; i++) {
    final dy = cardTops[i] - viewportTop;
    // آخر كارت بدايته فوق أو عند أعلى منطقة العرض
    if (dy <= 1 && dy > bestDy) {
      bestDy = dy;
      best = i;
    }
  }
  return best < 0 ? fallback : best + 1;
}
