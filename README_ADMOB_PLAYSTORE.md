# Neon Dash — دليل الربح من الإعلانات والنشر على Google Play

## 1. تجربة اللعبة فوراً في Godot 4
1. افتح **Godot 4.3+** واضغط **Import** واختر ملف `project.godot` داخل مجلد `neon-dash`.
2. اضغط **F5** لتشغيل اللعبة:
   - التحكم على الكمبيوتر: الأسهم يمين/يسار (أو A/D) لتغيير المسار، و السهم للأعلى (أو Space) للقفز فوق الحواجز الصفراء المنخفضة.
   - التحكم على الموبايل: سحب (Swipe) يمين/يسار/أعلى أو لمس النصف الأيمن/الأيسر من الشاشة.
   - الإعلانات تعمل حالياً في **Mock Mode** (وضع محاكاة) لتجربة أزرار **Revive** و **2x Coins** و **+50 Coins** بدون أخطاء.

---

## 2. تفعيل إعلانات Google AdMob الحقيقية
1. أنشئ حساباً على [Google AdMob](https://admob.google.com) وأضف تطبيق Android جديد.
2. أنشئ 3 وحدات إعلانية (Ad Units):
   - **Banner** (للقائمة الرئيسية وشاشة Game Over فقط)
   - **Interstitial** (تظهر كل 3 خسارات بحد أدنى 45 ثانية بين الإعلانات)
   - **Rewarded** (الأعلى ربحاً: لإحياء اللاعب Revive، مضاعفة العملات 2x، والحصول على +50 عملة)
3. من داخل Godot افتح **AssetLib** وابحث عن **AdMob** (إضافة **Poing Studios Godot AdMob** المتوافقة مع Godot 4) وثبّتها وفعّلها من `Project -> Project Settings -> Plugins`.
4. في ملف `scripts/ad_manager.gd`:
   - استبدل `ANDROID_BANNER_ID` و `ANDROID_INTERSTITIAL_ID` و `ANDROID_REWARDED_ID` بالمعرفات الحقيقية الخاصة بك.
   - **تنبيه مهم:** لا تضغط على إعلاناتك الحقيقية بنفسك أبداً حتى لا يتم حظر حسابك؛ استخدم Test IDs أو جهاز اختبار مسجل أثناء التطوير.

---

## 3. التصدير بصيغة AAB والنشر على Google Play
1. افتح حساب مطور على [Google Play Console](https://play.google.com/console) (رسوم 25 دولار مرة واحدة).
2. في Godot:
   - حمّل **Android Export Template** من `Editor -> Manage Export Templates`.
   - أضف **Android** من `Project -> Export`.
   - فعّل **Use Gradle Build** (مطلوب لإضافة AdMob).
   - اختر **Export Format: Export AAB** (متطلب إلزامي من Google Play).
   - أنشئ **Release Keystore** واحتفظ به في مكان آمن (بدونه لن تستطيع تحديث اللعبة مستقبلاً).
3. متطلبات أساسية قبل قبول اللعبة على المتجر:
   - **سياسة الخصوصية (Privacy Policy):** مطلوبة لأن AdMob يجمع معرف الإعلانات (Advertising ID).
   - **ملف `app-ads.txt`:** أضفه على موقعك أو صفحة مطورك لزيادة أرباح AdMob.
   - **الاختبار المغلق (Closed Testing):** الحسابات الشخصية الجديدة على Google Play تتطلب تجربة اللعبة بواسطة 12 مختبراً لمدة 14 يوماً قبل النشر العام (Production).
