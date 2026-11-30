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

    // Kept from the upstream reader so a future OCR engine keeps the same copy-size limit.
    private const val MAX_COPY_BYTES = 32L * 1024 * 1024
    private const val MAX_PIXELS = MAX_COPY_BYTES / 4
    internal fun acceptsCopyDimensions(width: Int, height: Int): Boolean =
        width > 0 && height > 0 && width.toLong() * height.toLong() <= MAX_PIXELS
}
