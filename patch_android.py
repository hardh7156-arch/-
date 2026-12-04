"""يضيف صلاحيات أندرويد وخدمة المراقبة وإعدادات Gradle المطلوبة (آمن للتشغيل أكثر من مرة)."""
import os, re

MANIFEST = "android/app/src/main/AndroidManifest.xml"
PERMS = """
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_DATA_SYNC"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>
"""
SERVICE = """
        <service android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
            android:foregroundServiceType="dataSync" android:exported="false"/>
"""

s = open(MANIFEST, encoding="utf-8").read()
if "FOREGROUND_SERVICE_DATA_SYNC" not in s:
    s = re.sub(r"(<manifest[^>]*>)", lambda m: m.group(1) + PERMS, s, count=1)
    s = s.replace("</application>", SERVICE + "    </application>", 1)
    open(MANIFEST, "w", encoding="utf-8").write(s)

for name, kts in (("android/app/build.gradle.kts", True), ("android/app/build.gradle", False)):
    if not os.path.exists(name):
        continue
    g = open(name, encoding="utf-8").read()
    if "desugar_jdk_libs" in g:
        break
    if kts:
        g = g.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
        g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", g)
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    else:
        g = g.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
        g = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", g)
        g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    open(name, "w", encoding="utf-8").write(g)
    break
print("android patched")
