package com.redbrickdev.echoduel.update

import com.google.android.play.core.install.model.AppUpdateType

/** Same order as AppUpdater.State in kit/app_updater.gd. */
enum class UpdateState { NONE, AVAILABLE, DOWNLOADING, READY_TO_INSTALL, FAILED }

internal object UpdatePolicy {
    const val IMMEDIATE_PRIORITY = 4

    /** The [AppUpdateType] to use, or null when Play allows neither. */
    fun type(priority: Int, immediateAllowed: Boolean, flexibleAllowed: Boolean): Int? = when {
        priority >= IMMEDIATE_PRIORITY && immediateAllowed -> AppUpdateType.IMMEDIATE
        flexibleAllowed -> AppUpdateType.FLEXIBLE
        else -> null
    }
}
