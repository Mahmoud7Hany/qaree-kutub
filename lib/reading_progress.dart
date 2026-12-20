// حساب عدد الصفحات والمتبقي — دالة واحدة لكل الشاشات.
//
// كان فيه أكتر من مصدر للرقم: المحفوظ في الكتاب، والتقسيم الحالي، وكل
// شاشة بتحسب لوحدها. النتيجة كانت إن كتاب في آخر صفحة (٢٤ من ٢٤) يقول
// «فاضل ١»، وكارت المكتبة يقول «فاضل ٢٢» لنفس الكتاب.

/// عدد الصفحات المعروض. التقسيم الحالي هو الحقيقة لما يكون جاهز؛ المحفوظ
/// بيُستخدم بس قبل ما التقسيم يخلص (أول فريم) أو لو التقسيم فشل.
int effectiveTotalPages({
  required int savedTotal,
  required int paginationCount,
}) {
  if (paginationCount > 0) return paginationCount;
  return savedTotal < 1 ? 1 : savedTotal;
}

/// المتبقي = الكل − الصفحة الحالية، وآخر صفحة = ٠. نفس المعادلة في
/// القارئ وفي كارت المكتبة.
int remainingPagesOf({required int total, required int currentPage}) {
  final t = total < 1 ? 1 : total;
  return (t - currentPage).clamp(0, t);
}

/// عدد صفحات الـPDF: مستند الـPDF المفتوح هو الحقيقة، والمحفوظ بيُستخدم
/// بس قبل ما المستند يفتح (أول فريم) أو لو فشل. قبل كده كان القارئ
/// بيبني العدّاد والمتبقي وقائمة الصفحات من الرقم المحفوظ، ولو الرقم ده
/// اختلف عن المستند (٣١٠ محفوظ مقابل ٣٦٠ في الملف) الشاشة كانت بتقول
/// رقمين مختلفين وآخر صفحات ما كانتش بتتعرض.
int pdfTotalPages({required int? docPages, required int savedTotal}) {
  if (docPages != null && docPages > 0) return docPages;
  return savedTotal < 1 ? 1 : savedTotal;
}
