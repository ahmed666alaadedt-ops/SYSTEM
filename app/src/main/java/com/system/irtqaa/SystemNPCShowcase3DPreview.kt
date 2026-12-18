package com.system.irtqaa

import android.content.Context
import android.content.ContextWrapper
import android.view.View
import android.widget.FrameLayout
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.viewinterop.AndroidView
import androidx.fragment.app.FragmentActivity

/** Live Godot showcase: eight NPCs using the shared Adam/Mayar 163-bone bases. */
@Composable
fun SystemNPCShowcase3DPreview(
    modifier: Modifier = Modifier,
    guideFocus: String = "both"
) {
    val context = LocalContext.current
    val hostActivity = remember(context) { context.findNPCShowcaseHost() }
    val containerId = remember(guideFocus) { View.generateViewId() }
    val fragmentTag = remember(containerId) { "system_npc_showcase_$containerId" }

    if (hostActivity == null) {
        Box(modifier.background(Color(0xFF07111E)), contentAlignment = Alignment.Center) {
            Text("محرك عرض الشخصيات ثلاثي الأبعاد غير متاح.", color = Color.White)
        }
        return
    }

    key(guideFocus) {
    AndroidView(
        modifier = modifier,
        factory = { viewContext ->
            FrameLayout(viewContext).apply {
                id = containerId
                contentDescription = "معرض ثماني شخصيات NPC ثلاثية الأبعاد"
                setBackgroundColor(android.graphics.Color.rgb(5, 12, 24))
                val fragmentManager = hostActivity.supportFragmentManager
                val mount = {
                    if (fragmentManager.findFragmentByTag(fragmentTag) == null && !fragmentManager.isStateSaved) {
                        fragmentManager.beginTransaction()
                            .setReorderingAllowed(true)
                            .replace(
                                containerId,
                                SystemGodotFragment.newInstance(
                                    SystemGodotRuntimeContract.WorldId.MODERN.wireValue,
                                    npcShowcase = true,
                                    guideFocus = guideFocus
                                ),
                                fragmentTag
                            )
                            .commitNow()
                    }
                }
                val listener = object : View.OnAttachStateChangeListener {
                    override fun onViewAttachedToWindow(view: View) {
                        view.removeOnAttachStateChangeListener(this)
                        mount()
                    }
                    override fun onViewDetachedFromWindow(view: View) = Unit
                }
                addOnAttachStateChangeListener(listener)
                if (isAttachedToWindow) {
                    removeOnAttachStateChangeListener(listener)
                    mount()
                }
            }
        }
    )

    DisposableEffect(hostActivity, fragmentTag) {
        onDispose {
            val manager = hostActivity.supportFragmentManager
            val fragment = manager.findFragmentByTag(fragmentTag)
            if (fragment != null && !manager.isStateSaved) {
                manager.beginTransaction().remove(fragment).commitAllowingStateLoss()
            }
        }
    }
    }
}

private tailrec fun Context.findNPCShowcaseHost(): FragmentActivity? = when (this) {
    is FragmentActivity -> this
    is ContextWrapper -> baseContext.findNPCShowcaseHost()
    else -> null
}
