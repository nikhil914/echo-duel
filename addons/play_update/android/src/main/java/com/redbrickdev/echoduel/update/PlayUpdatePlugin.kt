package com.redbrickdev.echoduel.update

import androidx.activity.ComponentActivity
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts.StartIntentSenderForResult
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/** Bridge for kit/play_updater.gd. Godot calls in on its render thread. */
class PlayUpdatePlugin(godot: Godot) : GodotPlugin(godot), UpdateController.Events {
    private var controller: UpdateController? = null
    private var launcher: ActivityResultLauncher<IntentSenderRequest>? = null

    override fun getPluginName() = "PlayUpdate"

    override fun getPluginSignals() = setOf(STATE, DECLINED)

    @UsedByGodot
    fun check() = runOnHostThread { controller()?.check() }

    @UsedByGodot
    fun start() = runOnHostThread {
        val flow = launcher()
        if (flow != null) controller()?.start(flow)
    }

    @UsedByGodot
    fun install() = runOnHostThread { controller()?.install() }

    override fun onState(state: UpdateState, versionCode: Int, immediate: Boolean) =
        emitSignal(STATE, state.ordinal, versionCode, immediate)

    override fun onDeclined(versionCode: Int, immediate: Boolean) =
        emitSignal(DECLINED, versionCode, immediate)

    override fun onMainDestroy() {
        controller?.close()
        controller = null
        launcher?.unregister()
        launcher = null
    }

    // Both are made on first use: the plugin is constructed before the activity is ready.
    private fun controller(): UpdateController? {
        val context = activity?.applicationContext ?: return null
        return controller ?: UpdateController(AppUpdateManagerFactory.create(context), this).also { controller = it }
    }

    private fun launcher(): ActivityResultLauncher<IntentSenderRequest>? {
        val host = activity as? ComponentActivity ?: return null
        return launcher ?: host.activityResultRegistry
            .register("play_update", StartIntentSenderForResult()) { controller?.onFlowResult(it.resultCode) }
            .also { launcher = it }
    }

    private companion object {
        val STATE = SignalInfo("update_state", Int::class.javaObjectType, Int::class.javaObjectType, Boolean::class.javaObjectType)
        val DECLINED = SignalInfo("update_declined", Int::class.javaObjectType, Boolean::class.javaObjectType)
    }
}
