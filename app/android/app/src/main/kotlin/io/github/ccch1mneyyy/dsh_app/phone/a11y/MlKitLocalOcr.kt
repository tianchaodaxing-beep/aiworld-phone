package io.github.ccch1mneyyy.dsh_app.phone.a11y

import android.content.Context
import android.graphics.Bitmap

/** The release has no OCR SDK. Readers retain the same unavailable-result contract. */
internal object MlKitLocalOcr : LocalOcr {
    val enabled = false
    fun enabledEpoch(): Long? = null
    override val unavailableReason = LocalOcrResult.Reason.DISABLED

    @Suppress("UNUSED_PARAMETER")
    fun get(context: Context): MlKitLocalOcr = this

    override fun recognize(bitmap: Bitmap, deadlineUptimeMs: Long, cancelled: () -> Boolean): LocalOcrResult =
        LocalOcrResult.Unavailable(unavailableReason)
}
