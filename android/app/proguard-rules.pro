-keep class com.njustschedule.njust_schedule.** { *; }

# Room 2.6.1 consumer rules omit `<init>()` under R8 Full Mode, which strips
# WorkDatabase_Impl.<init>() and causes WorkManagerInitializer to crash on cold start.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.InputMerger {
    public <init>();
}
