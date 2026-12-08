package com.godot.game;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import androidx.core.content.FileProvider;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;
import java.util.Arrays;

public final class MeiAnymenUpdater extends GodotPlugin {
    private static final String APK_NAME = "mei-anymen-update.apk";

    public static final class UpdateProvider extends FileProvider {}

    public MeiAnymenUpdater(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "MeiAnymenUpdater";
    }

    @UsedByGodot
    @SuppressWarnings("deprecation")
    public int installUpdate() {
        Activity activity = getActivity();
        if (activity == null) {
            return 3;
        }
        try {
            PackageManager manager = activity.getPackageManager();
            String packageName = activity.getPackageName();
            File apk = new File(new File(activity.getFilesDir(), "updates"), APK_NAME);
            int flags = Build.VERSION.SDK_INT >= 28
                ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
            PackageInfo incoming = manager.getPackageArchiveInfo(apk.getAbsolutePath(), flags);
            PackageInfo installed = manager.getPackageInfo(packageName, flags);
            if (incoming == null || !packageName.equals(incoming.packageName)
                || version(incoming) <= version(installed) || !sameSigner(incoming, installed)) {
                return 2;
            }
            if (Build.VERSION.SDK_INT >= 26 && !manager.canRequestPackageInstalls()) {
                Intent settings = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + packageName));
                activity.startActivity(settings);
                return 1;
            }
            Uri uri = FileProvider.getUriForFile(activity, packageName + ".updates", apk);
            Intent install = new Intent(Intent.ACTION_VIEW);
            install.setDataAndType(uri, "application/vnd.android.package-archive");
            install.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            activity.startActivity(install);
            return 0;
        } catch (PackageManager.NameNotFoundException | RuntimeException exception) {
            return 3;
        }
    }

    @SuppressWarnings("deprecation")
    private static long version(PackageInfo info) {
        return Build.VERSION.SDK_INT >= 28 ? info.getLongVersionCode() : info.versionCode;
    }

    @SuppressWarnings("deprecation")
    private static boolean sameSigner(PackageInfo incoming, PackageInfo installed) {
        if (Build.VERSION.SDK_INT >= 28) {
            return incoming.signingInfo != null && installed.signingInfo != null
                && Arrays.equals(incoming.signingInfo.getApkContentsSigners(),
                    installed.signingInfo.getApkContentsSigners());
        }
        return incoming.signatures != null && installed.signatures != null
            && Arrays.equals(incoming.signatures, installed.signatures);
    }
}
