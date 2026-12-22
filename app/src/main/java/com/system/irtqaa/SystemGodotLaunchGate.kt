package com.system.irtqaa

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.platform.LocalContext

/**
 * Keep the authenticated account/startup shell, then enter the canonical
 * spatial Godot world directly. The in-world 3D assistant replaces the old
 * native 2D Miyar guide and home screen in the normal launch path.
 */
@Composable
fun SystemGodotLaunchGate(accountUid: String) {
    val context = LocalContext.current

    LaunchedEffect(accountUid) {
        if (accountUid.isBlank()) return@LaunchedEffect

        val activity = context.findActivity()
        val launchContext: Context = activity ?: context
        val intent = SystemGodotRuntimeContract.createWorldIntent(
            launchContext,
            SystemGodotActivity::class.java,
            SystemGodotRuntimeContract.WorldRequest(
                worldId = SystemGodotRuntimeContract.WorldId.MODERN,
                accountUid = accountUid
            )
        )

        if (activity == null) {
            intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        launchContext.startActivity(intent)
        activity?.finish()
    }
}

private tailrec fun Context.findActivity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.findActivity()
    else -> null
}
