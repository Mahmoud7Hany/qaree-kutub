// نقطة البداية لأندرويد. الحزمة لازم تطابق applicationId في build.gradle
// (com.mahmoud.qaree) — لو اتغيرت هنا بس، المانيفست بيعلن .MainActivity
// في حزمة مش موجودة والتطبيق بيقع أول ما يفتح.
package com.mahmoud.qaree

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
