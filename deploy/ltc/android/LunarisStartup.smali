.class public final Lcom/otclient/LunarisStartup;
.super Ljava/lang/Object;
.source "LunarisStartup.smali"

# Lunaris Client (wheel chat, owner D57): an updated app unpacks its new game package. OTClient 4.1 unpacks
# assets/data.zip into files/game_data only when files/game_data/init.lua is missing (androidmanager.cpp,
# unZipAssetData), so an app installed over an older one kept the first install's Lua, styles and pictures.
#
# Our build writes lunaris-version.txt (the app's version code) as the package's last entry (deploy/ltc/build-ltc.ps1
# step 7), and MainActivity.onCreate calls refreshGameData before the game starts (step 8). When game_data has no such
# file, or one for another version, game_data goes and OTClient unpacks the whole package on this start: after an
# update, and after a first unpacking that was cut short. The player's settings live outside game_data (files/.<settings
# name>, checked on the emulator). An ART app image an older version left in cache/oat_primary goes too.
#
# waitForGameThread (below) closes a start-up race in OTClient 4.1's own app. Written by hand in smali (apktool's
# assembler): the app's code is otherwise OTClient's release, unchanged but for these two calls in MainActivity.

.method private constructor <init>()V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method public static refreshGameData(Landroid/content/Context;)V
    .locals 6

    :try_start_0
    invoke-virtual {p0}, Landroid/content/Context;->getPackageManager()Landroid/content/pm/PackageManager;

    move-result-object v0

    invoke-virtual {p0}, Landroid/content/Context;->getPackageName()Ljava/lang/String;

    move-result-object v1

    const/4 v2, 0x0

    invoke-virtual {v0, v1, v2}, Landroid/content/pm/PackageManager;->getPackageInfo(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;

    move-result-object v0

    iget v0, v0, Landroid/content/pm/PackageInfo;->versionCode:I

    invoke-static {v0}, Ljava/lang/String;->valueOf(I)Ljava/lang/String;

    move-result-object v0

    new-instance v1, Ljava/io/File;

    invoke-virtual {p0}, Landroid/content/Context;->getFilesDir()Ljava/io/File;

    move-result-object v2

    const-string v3, "game_data"

    invoke-direct {v1, v2, v3}, Ljava/io/File;-><init>(Ljava/io/File;Ljava/lang/String;)V

    new-instance v4, Ljava/io/File;

    const-string v3, "lunaris-version.txt"

    invoke-direct {v4, v1, v3}, Ljava/io/File;-><init>(Ljava/io/File;Ljava/lang/String;)V

    invoke-static {v4}, Lcom/otclient/LunarisStartup;->readSmall(Ljava/io/File;)Ljava/lang/String;

    move-result-object v5

    invoke-virtual {v0, v5}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v5

    if-nez v5, :cond_same

    invoke-static {v1}, Lcom/otclient/LunarisStartup;->deleteTree(Ljava/io/File;)V

    # and the ART app image an older version left (useless after an update; ART writes a new one)
    new-instance v1, Ljava/io/File;

    invoke-virtual {p0}, Landroid/content/Context;->getCacheDir()Ljava/io/File;

    move-result-object v2

    const-string v3, "oat_primary"

    invoke-direct {v1, v2, v3}, Ljava/io/File;-><init>(Ljava/io/File;Ljava/lang/String;)V

    invoke-static {v1}, Lcom/otclient/LunarisStartup;->deleteTree(Ljava/io/File;)V
    :try_end_0
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_0} :catch_0

    :cond_same
    return-void

    :catch_0
    move-exception v0

    return-void
.end method

# OTClient 4.1's start-up race (wheel chat, 2026-10-03): MainActivity.onCreate starts the game thread (GameActivity)
# and then calls AndroidManager.nativeInit, which reads the android_app pointer that the game thread sets when it
# begins. A fast start got there first and crashed (a null pointer, 0.4 s in: every start after the first on the
# emulator, where Android 14's runtime app image makes the Java side fast; the public version 3 APK too). The game
# thread needs no Java call before the window exists, and the window waits for onCreate, so waiting here is safe; the
# thread is up within milliseconds (about 10 even through the emulator's ARM translation).
.method public static waitForGameThread()V
    .locals 2

    :try_start_0
    const-wide/16 v0, 0xfa

    invoke-static {v0, v1}, Ljava/lang/Thread;->sleep(J)V
    :try_end_0
    .catch Ljava/lang/InterruptedException; {:try_start_0 .. :try_end_0} :catch_0

    return-void

    :catch_0
    move-exception v0

    return-void
.end method

# a small text file's content, trimmed; null when it is missing or empty
.method private static readSmall(Ljava/io/File;)Ljava/lang/String;
    .locals 4

    const/4 v3, 0x0

    :try_start_0
    new-instance v0, Ljava/io/FileInputStream;

    invoke-direct {v0, p0}, Ljava/io/FileInputStream;-><init>(Ljava/io/File;)V

    const/16 v1, 0x40

    new-array v1, v1, [B

    invoke-virtual {v0, v1}, Ljava/io/FileInputStream;->read([B)I

    move-result v2

    invoke-virtual {v0}, Ljava/io/FileInputStream;->close()V

    if-lez v2, :cond_empty

    new-instance v0, Ljava/lang/String;

    invoke-direct {v0, v1, v3, v2}, Ljava/lang/String;-><init>([BII)V

    invoke-virtual {v0}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v0
    :try_end_0
    .catch Ljava/io/IOException; {:try_start_0 .. :try_end_0} :catch_0

    return-object v0

    :cond_empty
    const/4 v0, 0x0

    return-object v0

    :catch_0
    move-exception v0

    const/4 v0, 0x0

    return-object v0
.end method

# a file, or a folder with everything in it
.method private static deleteTree(Ljava/io/File;)V
    .locals 4

    invoke-virtual {p0}, Ljava/io/File;->isDirectory()Z

    move-result v0

    if-eqz v0, :cond_file

    invoke-virtual {p0}, Ljava/io/File;->listFiles()[Ljava/io/File;

    move-result-object v0

    if-eqz v0, :cond_file

    array-length v1, v0

    const/4 v2, 0x0

    :goto_loop
    if-ge v2, v1, :cond_file

    aget-object v3, v0, v2

    invoke-static {v3}, Lcom/otclient/LunarisStartup;->deleteTree(Ljava/io/File;)V

    add-int/lit8 v2, v2, 0x1

    goto :goto_loop

    :cond_file
    invoke-virtual {p0}, Ljava/io/File;->delete()Z

    return-void
.end method
