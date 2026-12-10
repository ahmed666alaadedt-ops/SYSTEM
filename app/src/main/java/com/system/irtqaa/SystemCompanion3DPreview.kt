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
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.viewinterop.AndroidView
import androidx.fragment.app.FragmentActivity

/**
 * Hosts the real Godot 3D models in Compose. There is deliberately no Canvas,
 * bitmap, or illustrated fallback: the surface is the imported 163-bone GLBs.
 */
@Composable
fun SystemCompanion3DPreview(
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val hostActivity = remember(context) { context.findSystemFragmentActivity() }
    val containerId = remember { View.generateViewId() }
    val fragmentTag = remember(containerId) { "system_companion_preview_$containerId" }

    if (hostActivity == null) {
        Box(
            modifier = modifier.background(Color(0xFF07111E)),
            contentAlignment = Alignment.Center
        ) {
            Text(
                "محرك العرض ثلاثي الأبعاد غير متاح في هذا المضيف.",
                color = Color.White
            )
        }
        return
    }

    AndroidView(
        modifier = modifier,
        factory = { viewContext ->
            FrameLayout(viewContext).apply {
                id = containerId
                contentDescription = "عرض ميار وآدم بالمجسمات ثلاثية الأبعاد"
                setBackgroundColor(android.graphics.Color.rgb(7, 17, 30))

                val fragmentManager = hostActivity.supportFragmentManager
                val mountPreview = {
                    if (fragmentManager.findFragmentByTag(fragmentTag) == null &&
                        !fragmentManager.isStateSaved
                    ) {
                        fragmentManager.beginTransaction()
                            .setReorderingAllowed(true)
                            .replace(
                                containerId,
                                SystemGodotFragment.newInstance(
                                    SystemGodotRuntimeContract.WorldId.MODERN.wireValue,
                                    companionPreview = true
                                ),
                                fragmentTag
                            )
                            .commitNow()
                    }
                }
                val attachListener = object : View.OnAttachStateChangeListener {
                    override fun onViewAttachedToWindow(view: View) {
                        view.removeOnAttachStateChangeListener(this)
                        mountPreview()
                    }

                    override fun onViewDetachedFromWindow(view: View) = Unit
                }
                addOnAttachStateChangeListener(attachListener)
                if (isAttachedToWindow) {
                    removeOnAttachStateChangeListener(attachListener)
                    mountPreview()
                }
            }
        }
    )

    DisposableEffect(hostActivity, fragmentTag) {
        onDispose {
            val fragmentManager = hostActivity.supportFragmentManager
            val previewFragment = fragmentManager.findFragmentByTag(fragmentTag)
            if (previewFragment != null && !fragmentManager.isStateSaved) {
                fragmentManager.beginTransaction()
                    .remove(previewFragment)
                    .commitAllowingStateLoss()
            }
        }
    }
}

private tailrec fun Context.findSystemFragmentActivity(): FragmentActivity? {
    return when (this) {
        is FragmentActivity -> this
        is ContextWrapper -> baseContext.findSystemFragmentActivity()
        else -> null
    }
}
