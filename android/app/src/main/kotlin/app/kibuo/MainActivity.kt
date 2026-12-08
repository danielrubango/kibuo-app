package app.kibuo

import android.app.LocaleManager
import android.app.UiModeManager
import android.app.backup.BackupManager
import android.content.res.Resources
import android.os.Build
import android.os.LocaleList
import android.telephony.TelephonyManager
import android.util.DisplayMetrics
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel

// FragmentActivity: needed by local_auth for the fingerprint prompt.
class MainActivity : FlutterFragmentActivity() {
    private val backupFolders = BackupFolders(this, this)
    private val backupFiles = BackupFiles(this)

    @Deprecated("The folder and file pickers answer here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!backupFolders.onResult(requestCode, resultCode, data) &&
            !backupFiles.onResult(requestCode, resultCode, data)
        ) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 12+: its start screen leaves at once instead of fading,
        // which dimmed the logo for an instant: kibuo's own start screen
        // draws the same logo at the same place (PRODUCT: Démarrage).
        if (Build.VERSION.SDK_INT >= 31) {
            splashScreen.setOnExitAnimationListener { view -> view.remove() }
        }
        // Opened with a .kibuo file (PRODUCT: Restauration).
        if (savedInstanceState == null) backupFiles.onIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        backupFiles.onIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        visible = true
    }

    override fun onStop() {
        visible = false
        super.onStop()
    }

    companion object {
        /// kibuo on screen: it backs up by itself, at its opening and
        /// return, and the daily check stays out of its way
        /// (AutoBackupWorker).
        @Volatile
        var visible = false
            private set
    }

    // kibuo's zoom (lib/ui/theme/zoom_cap.dart): Android's normal display
    // size, which the phone's « Taille d'affichage » does not change, given
    // to kibuo's main at once, so its first frame is already at its size.
    override fun getDartEntrypointArgs(): List<String> =
        super.getDartEntrypointArgs().orEmpty() +
            "normalDensity=${DisplayMetrics.DENSITY_DEVICE_STABLE}"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Sauvegarde: the folder chosen in Android's picker.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kibuo/folder")
            .setMethodCallHandler(backupFolders::handle)
        // Sauvegardes automatiques: the daily check, kibuo closed.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AutoBackupWorker.CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "schedule") return@setMethodCallHandler result.notImplemented()
                AutoBackupWorker.schedule(applicationContext, call.arguments as Boolean)
                result.success(null)
            }
        // Restauration: a backup chosen, or the file kibuo was opened with.
        backupFiles.attach(
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kibuo/backup-file"),
        )
        // The phone's country, to suggest its currency: the SIM or network
        // first (a phone in Congo may be set to French from France), then the
        // system settings, which Kibuo's own language choice does not change.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kibuo/device")
            .setMethodCallHandler { call, result ->
                // The language chosen in kibuo: Android 13+ keeps it as the
                // app's own language, shown in Android's settings.
                if (call.method == "appLanguage") {
                    if (Build.VERSION.SDK_INT >= 33) {
                        getSystemService(LocaleManager::class.java).applicationLocales =
                            LocaleList.forLanguageTags(call.arguments as String)
                        return@setMethodCallHandler result.success(true)
                    }
                    return@setMethodCallHandler result.success(false)
                }
                // Réglages › Apparence: Android 12+ keeps kibuo's choice as
                // kibuo's own, so its start screen opens in it too;
                // « Système » gives kibuo back the phone's setting.
                if (call.method == "appNightMode") {
                    if (Build.VERSION.SDK_INT >= 31) {
                        getSystemService(UiModeManager::class.java).setApplicationNightMode(
                            when (call.arguments as String) {
                                "light" -> UiModeManager.MODE_NIGHT_NO
                                "dark" -> UiModeManager.MODE_NIGHT_YES
                                else -> UiModeManager.MODE_NIGHT_AUTO
                            },
                        )
                        return@setMethodCallHandler result.success(true)
                    }
                    return@setMethodCallHandler result.success(false)
                }
                // « Réclamer »: the phone's share menu (SMS, WhatsApp…) with
                // the message; kibuo never reads the contacts.
                if (call.method == "shareText") {
                    val send = Intent(Intent.ACTION_SEND)
                        .setType("text/plain")
                        .putExtra(Intent.EXTRA_TEXT, call.arguments as String)
                    startActivity(Intent.createChooser(send, null))
                    return@setMethodCallHandler result.success(true)
                }
                // « Aider à améliorer kibuo » (ADR 0013): the phone's maker
                // and model, and Android's version, nothing more.
                if (call.method == "phone") {
                    return@setMethodCallHandler result.success(
                        mapOf(
                            "maker" to Build.MANUFACTURER,
                            "model" to Build.MODEL,
                            "android" to Build.VERSION.RELEASE,
                        ),
                    )
                }
                // « Ouvrir les réglages du téléphone » when notifications are
                // blocked (PRODUCT: Rappels).
                if (call.method == "notificationSettings") {
                    return@setMethodCallHandler result.success(
                        openSettings(
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                        ),
                    )
                }
                // Guide de réglage des notifications: true when the battery
                // saver leaves kibuo free (no optimisation for it).
                if (call.method == "batteryFree") {
                    val power = getSystemService(POWER_SERVICE) as PowerManager
                    return@setMethodCallHandler result.success(
                        power.isIgnoringBatteryOptimizations(packageName),
                    )
                }
                // « Ouvrir la batterie »: kibuo's page in Android's settings,
                // where « Batterie » leads to « Sans restriction ».
                if (call.method == "batterySettings") {
                    return@setMethodCallHandler result.success(openSettings(appDetails()))
                }
                if (call.method != "country") return@setMethodCallHandler result.notImplemented()
                val phone = getSystemService(TELEPHONY_SERVICE) as? TelephonyManager
                val country = listOfNotNull(
                    phone?.networkCountryIso,
                    phone?.simCountryIso,
                    Resources.getSystem().configuration.locales.get(0).country,
                ).firstOrNull { it.length == 2 }
                result.success(country?.uppercase())
            }
        // Confidentialité: screenshots and the preview in recent apps.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kibuo/privacy")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sdk" -> result.success(Build.VERSION.SDK_INT)
                    "allowScreenshots" -> {
                        val allow = call.arguments as Boolean
                        if (allow) {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    "hideInRecents" -> {
                        // Android 13+ can hide the preview without blocking
                        // screenshots; older versions get Kibuo's cover screen.
                        if (Build.VERSION.SDK_INT >= 33) {
                            setRecentsScreenshotEnabled(!(call.arguments as Boolean))
                        }
                        result.success(null)
                    }
                    "androidCopy" -> {
                        getSharedPreferences(KibuoBackupAgent.PREFS, MODE_PRIVATE)
                            .edit()
                            .putBoolean(KibuoBackupAgent.ALLOW, call.arguments as Boolean)
                            .apply()
                        BackupManager(this).dataChanged()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // kibuo's page in Android's settings: every phone has it.
    private fun appDetails() = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.fromParts("package", packageName, null),
    )

    // Opens the intent, or kibuo's own page when a maker removed that
    // screen; false when neither opens (docs/backlog/notifications-marques.md).
    private fun openSettings(intent: Intent): Boolean {
        for (candidate in listOf(intent, appDetails())) {
            try {
                startActivity(candidate)
                return true
            } catch (e: ActivityNotFoundException) {
                // The next one.
            } catch (e: SecurityException) {
                // The next one.
            }
        }
        return false
    }
}
