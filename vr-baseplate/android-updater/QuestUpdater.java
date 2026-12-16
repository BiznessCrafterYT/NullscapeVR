package com.biz.nullscape.updater;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.content.pm.PackageInstaller;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.URL;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.Locale;

import javax.net.ssl.HttpsURLConnection;

public final class QuestUpdater extends GodotPlugin {
    private static final String ASSET = "NullscapeVR-Quest.apk";
    private static final String INSTALL_RESULT = "com.biz.vrbaseplate.UPDATE_RESULT";
    private static final int AUTHORIZE_INSTALL = 4801;
    private static final long MAX_BYTES = 2_000_000_000L;
    private static volatile QuestUpdater activePlugin;

    private volatile String status = "idle";
    private volatile String message = "";
    private volatile long downloaded;
    private volatile long total;
    private volatile long startedAt;
    private volatile Intent confirmation;
    private volatile boolean authorizationPending;

    public QuestUpdater(Godot godot) {
        super(godot);
        activePlugin = this;
        Activity activity = getActivity();
        if (activity != null) recover(activity);
    }

    @Override
    public String getPluginName() {
        return "QuestUpdater";
    }

    @UsedByGodot
    public String updateStatus() {
        return status;
    }

    @UsedByGodot
    public String updateMessage() {
        return message;
    }

    @UsedByGodot
    public void dismissResult() {
        if (status.equals("error") || status.equals("unsupported")) status = "idle";
    }

    @UsedByGodot
    public String downloadProgress() {
        long bytes = downloaded;
        long length = total;
        double elapsed = (android.os.SystemClock.elapsedRealtime() - startedAt) / 1000.0;
        double eta = bytes > 0 && length > bytes ? (length - bytes) * elapsed / bytes : 0;
        return String.format(Locale.ROOT, "%.1f%%  ·  %.1f / %.1f MB%n%s",
                length > 0 ? 100.0 * bytes / length : 0, bytes / 1e6, length / 1e6,
                bytes == 0 ? "Estimating time remaining…" :
                        String.format(Locale.ROOT, "About %d s remaining", (long) Math.ceil(eta)));
    }

    @UsedByGodot
    public void startUpdate(String url, String releaseSize, String digest) {
        Activity activity = getActivity();
        if (activity == null || !(status.equals("idle") || status.equals("error"))) return;
        long size;
        try {
            size = Long.parseLong(releaseSize);
            if (size <= 0 || size > MAX_BYTES ||
                    !url.matches("https://github\\.com/BiznessCrafterYT/NullscapeVR/releases/download/v?[0-9]+\\.[0-9]+\\.[0-9]+/NullscapeVR-Quest\\.apk") ||
                    !digest.matches("sha256:[a-fA-F0-9]{64}")) {
                throw new IllegalArgumentException();
            }
        } catch (IllegalArgumentException e) {
            fail("GitHub did not provide valid APK size and checksum information.");
            return;
        }
        downloaded = 0;
        total = size;
        startedAt = android.os.SystemClock.elapsedRealtime();
        status = "downloading";
        new Thread(() -> download(activity, url, size, digest.substring(7)), "Nullscape-download").start();
    }

    private void download(Activity activity, String url, long size, String digest) {
        File folder = directory(activity);
        File temporary = new File(folder, ASSET + ".part.apk");
        File apk = new File(folder, ASSET);
        HttpsURLConnection connection = null;
        try {
            delete(apk);
            delete(temporary);
            if (!folder.isDirectory() && !folder.mkdirs()) throw new IOException("Cannot create update directory.");
            connection = (HttpsURLConnection) new URL(url).openConnection();
            connection.setConnectTimeout(20_000);
            connection.setReadTimeout(30_000);
            connection.setRequestProperty("Accept-Encoding", "identity");
            connection.setRequestProperty("User-Agent", "NullscapeVR");
            int response = connection.getResponseCode();
            if (response != 200) throw new IOException("GitHub returned HTTP " + response + ".");
            MessageDigest checksum = MessageDigest.getInstance("SHA-256");
            try (InputStream input = connection.getInputStream();
                 FileOutputStream output = new FileOutputStream(temporary)) {
                byte[] buffer = new byte[128 * 1024];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    if (downloaded + count > size) throw new IOException("APK exceeds its expected size.");
                    output.write(buffer, 0, count);
                    checksum.update(buffer, 0, count);
                    downloaded += count;
                }
                output.getFD().sync();
            }
            status = "verifying";
            if (downloaded != size || !MessageDigest.isEqual(checksum.digest(), fromHex(digest))) {
                throw new IOException("The APK download did not match the GitHub release checksum.");
            }
            verify(activity, temporary);
            if (!temporary.renameTo(apk)) throw new IOException("Could not finalize the downloaded APK.");
            status = "ready";
        } catch (Exception e) {
            if (temporary.exists() && !temporary.delete()) Log.w("QuestUpdater", "Partial APK cleanup failed");
            fail("Update download or verification failed. " + detail(e));
        } finally {
            if (connection != null) connection.disconnect();
        }
    }

    private static byte[] fromHex(String hex) {
        byte[] bytes = new byte[hex.length() / 2];
        for (int i = 0; i < bytes.length; i++) {
            bytes[i] = (byte) Integer.parseInt(hex.substring(i * 2, i * 2 + 2), 16);
        }
        return bytes;
    }

    private static long verify(Context context, File apk) throws Exception {
        PackageManager packages = context.getPackageManager();
        int flags = PackageManager.GET_SIGNING_CERTIFICATES;
        PackageInfo installed = packages.getPackageInfo(context.getPackageName(), flags);
        PackageInfo update = packages.getPackageArchiveInfo(apk.getAbsolutePath(), flags);
        if (update == null || !installed.packageName.equals(update.packageName)) {
            throw new IOException("The APK is not a valid NullscapeVR package.");
        }
        if (update.signingInfo == null || installed.signingInfo == null ||
                !Arrays.equals(update.signingInfo.getApkContentsSigners(), installed.signingInfo.getApkContentsSigners())) {
            throw new IOException("The APK signing certificate differs from the installed game.");
        }
        if (update.getLongVersionCode() <= installed.getLongVersionCode()) {
            throw new IOException("The APK is not newer than the installed game.");
        }
        return update.getLongVersionCode();
    }

    // Called after Godot has finished any game-side writes.
    @UsedByGodot
    public void installVerified() {
        Activity activity = getActivity();
        if (activity == null || !status.equals("ready")) return;
        status = "installing";
        activity.runOnUiThread(() -> authorizeOrInstall(activity));
    }

    private void authorizeOrInstall(Activity activity) {
        if (activity.getPackageManager().canRequestPackageInstalls()) {
            new Thread(() -> commit(activity), "Nullscape-install").start();
            return;
        }
        try {
            authorizationPending = true;
            status = "authorization";
            activity.startActivityForResult(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + activity.getPackageName())), AUTHORIZE_INSTALL);
        } catch (RuntimeException e) {
            authorizationPending = false;
            unsupported("This headset could not open installation authorization.");
        }
    }

    @Override
    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        Activity activity = getActivity();
        if (requestCode != AUTHORIZE_INSTALL || !authorizationPending || activity == null) return;
        authorizationPending = false;
        if (activity.getPackageManager().canRequestPackageInstalls()) {
            status = "installing";
            new Thread(() -> commit(activity), "Nullscape-install").start();
        } else {
            fail("Installation authorization was declined. The current game is still installed.");
        }
    }

    private void commit(Activity activity) {
        PackageInstaller installer = activity.getPackageManager().getPackageInstaller();
        int sessionId = -1;
        try {
            File apk = new File(directory(activity), ASSET);
            long version = verify(activity, apk);
            PackageInstaller.SessionParams params =
                    new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
            params.setAppPackageName(activity.getPackageName());
            params.setSize(apk.length());
            if (Build.VERSION.SDK_INT >= 31) {
                params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
            }
            sessionId = installer.createSession(params);
            try (PackageInstaller.Session session = installer.openSession(sessionId)) {
                try (InputStream input = new FileInputStream(apk);
                     OutputStream output = session.openWrite("base.apk", 0, apk.length())) {
                    byte[] buffer = new byte[128 * 1024];
                    int count;
                    while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
                    session.fsync(output);
                }
                Intent result = new Intent(activity, InstallReceiver.class).setAction(INSTALL_RESULT);
                int flags = PendingIntent.FLAG_UPDATE_CURRENT;
                if (Build.VERSION.SDK_INT >= 31) flags |= PendingIntent.FLAG_MUTABLE;
                PendingIntent callback = PendingIntent.getBroadcast(activity, sessionId, result, flags);
                if (!state(activity).edit().putInt("session", sessionId).putLong("version", version).commit()) {
                    throw new IOException("Could not record the pending update.");
                }
                session.commit(callback.getIntentSender());
            }
        } catch (Exception e) {
            if (sessionId >= 0) {
                try {
                    installer.abandonSession(sessionId);
                } catch (RuntimeException ignored) {
                    // Android may already have closed the session.
                }
            }
            state(activity).edit().clear().apply();
            if (e instanceof SecurityException || e instanceof UnsupportedOperationException) {
                unsupported("This headset blocked in-app installation.");
            } else {
                fail("Could not submit the update to Android. " + detail(e));
            }
        }
    }

    @UsedByGodot
    public void openConfirmation() {
        Activity activity = getActivity();
        Intent intent = confirmation;
        if (activity == null || intent == null) return;
        activity.runOnUiThread(() -> {
            try {
                activity.startActivity(intent);
            } catch (RuntimeException e) {
                confirmation = null;
                int sessionId = state(activity).getInt("session", -1);
                try {
                    if (sessionId >= 0) activity.getPackageManager().getPackageInstaller().abandonSession(sessionId);
                } catch (RuntimeException ignored) {
                    // The system may already have disposed of this session.
                }
                state(activity).edit().clear().apply();
                unsupported("This headset could not open the native Update dialog.");
            }
        });
    }

    private void fail(String error) {
        message = error;
        status = "error";
    }

    private void unsupported(String error) {
        message = error;
        status = "unsupported";
    }

    private static String detail(Exception e) {
        String message = e.getMessage();
        return message == null ? e.getClass().getSimpleName() : message;
    }

    private static File directory(Context context) {
        return new File(context.getFilesDir(), "updates");
    }

    private static SharedPreferences state(Context context) {
        return context.getSharedPreferences("quest_update", Context.MODE_PRIVATE);
    }

    private static void delete(File file) throws IOException {
        if (file.exists() && !file.delete()) throw new IOException("Cannot remove an old update file.");
    }

    private static void clean(Context context) {
        try {
            delete(new File(directory(context), ASSET));
            delete(new File(directory(context), ASSET + ".part.apk"));
        } catch (IOException e) {
            Log.w("QuestUpdater", "Update cleanup will be retried on next launch", e);
        }
    }

    private void recover(Context context) {
        SharedPreferences pending = state(context);
        int sessionId = pending.getInt("session", -1);
        if (sessionId >= 0 && context.getPackageManager().getPackageInstaller().getSessionInfo(sessionId) != null) {
            status = "installing";
        } else {
            pending.edit().clear().apply();
            clean(context);
        }
    }

    public static final class InstallReceiver extends BroadcastReceiver {
        @Override
        public void onReceive(Context context, Intent intent) {
            SharedPreferences pending = state(context);
            if (Intent.ACTION_MY_PACKAGE_REPLACED.equals(intent.getAction())) {
                long version = pending.getLong("version", -1);
                if (version < 0) return;
                try {
                    long installed = context.getPackageManager().getPackageInfo(context.getPackageName(), 0)
                            .getLongVersionCode();
                    if (installed != version) return;
                    if (!pending.edit().clear().commit()) return;
                    clean(context);
                    Intent launch = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
                    if (launch != null) context.startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                } catch (PackageManager.NameNotFoundException | RuntimeException e) {
                    Log.i("QuestUpdater", "Reopen from the headset library if Android blocks automatic launch", e);
                }
                return;
            }
            if (!INSTALL_RESULT.equals(intent.getAction())) return;
            int sessionId = intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1);
            if (sessionId < 0 || sessionId != pending.getInt("session", -1)) return;
            int result = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
            QuestUpdater plugin = activePlugin;
            if (result == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                Intent confirm = Build.VERSION.SDK_INT >= 33 ?
                        intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent.class) :
                        intent.getParcelableExtra(Intent.EXTRA_INTENT);
                if (plugin != null && confirm != null) {
                    plugin.confirmation = confirm;
                    plugin.status = "confirmation";
                    plugin.openConfirmation();
                    return;
                }
                try {
                    if (confirm == null) throw new IllegalStateException("Missing system confirmation");
                    context.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                    return;
                } catch (RuntimeException e) {
                    try {
                        context.getPackageManager().getPackageInstaller().abandonSession(sessionId);
                    } catch (RuntimeException ignored) {
                        // The system may already have disposed of this session.
                    }
                    pending.edit().clear().apply();
                    if (plugin != null) plugin.unsupported("Android did not provide a usable Update dialog.");
                    return;
                }
            }
            if (result == PackageInstaller.STATUS_SUCCESS) {
                if (plugin != null) plugin.status = "installed";
                // The replacement broadcast owns cleanup and the one-time launch attempt.
                return;
            }
            pending.edit().clear().apply();
            if (plugin == null) return;
            plugin.confirmation = null;
            String explanation = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE);
            switch (result) {
                case PackageInstaller.STATUS_FAILURE_ABORTED:
                    plugin.fail("Installation was canceled. The current game is still installed.");
                    break;
                case PackageInstaller.STATUS_FAILURE_BLOCKED:
                    plugin.unsupported("Android blocked installation. " + (explanation == null ? "" : explanation));
                    break;
                default:
                    plugin.fail("Android could not install the update (" + result + "). " +
                            (explanation == null ? "" : explanation));
            }
        }
    }
}
