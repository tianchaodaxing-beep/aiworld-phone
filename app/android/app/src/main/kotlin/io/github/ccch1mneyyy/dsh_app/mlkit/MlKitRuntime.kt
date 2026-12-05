package io.github.ccch1mneyyy.dsh_app.mlkit

import android.content.Context

/**
 * Called only when 电脑对话 opens its pairing scanner. mobile_scanner ships ML Kit's
 * barcode SDK, but this module does not compile against it, so the one entry point
 * is reached by name (kept in proguard-rules.pro).
 */
internal object MlKitRuntime {
    private val initialization = MlKitInitialization()

    fun initialize(context: Context) {
        initialization.ensureInitialized {
            Class.forName("com.google.mlkit.common.MlKit")
                .getMethod("initialize", Context::class.java)
                .invoke(null, context.applicationContext)
        }
    }
}
