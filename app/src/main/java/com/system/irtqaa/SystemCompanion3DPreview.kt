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
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.viewinterop.AndroidView
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver

/**
 * Hosts the real Godot 3D models in Compose. There is deliberately no Canvas,
 * bitmap, or illustrated fallback: the surface is the imported 163-bone GLBs.
 *
 * A single preview engine is mounted for the visible Compose screen. Removal is
 * synchronous so the guide preview is fully torn down before the home preview
 * creates its replacement; an asynchronous FragmentTransaction could leave two
 * Godot engines alive during the screen transition.
 */
@Composable
fun SystemCompanion3DPreview(
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val hostActivity = remember(context) { context.findSystemFragmentActivity() }
    val containerId = remember { View.generateViewId() }
    val fragmentTag = remember(containerId) { "system_companion_preview_$containerId" }
    val previewContainer = remember(containerId) {
        mutableStateOf<FrameLayout?>(null)
    }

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

    val fragmentManager = hostActivity.supportFragmentManager
    val mountPreview = remember(hostActivity, containerId, fragmentTag) {
        {
            val container = previewContainer.value
            if (
                container != null &&
                container.isAttachedToWindow &&
                !fragmentManager.isDestroyed &&
                !fragmentManager.isStateSaved &&
                fragmentManager.findFragmentByTag(fragmentTag) == null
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
    }

    AndroidView(
        modifier = modifier,
        factory = { viewContext ->
            FrameLayout(viewContext).apply {
                id = containerId
                contentDescription = "عرض ميار وآدم بالمجسمات ثلاثية الأبعاد"
                setBackgroundColor(android.graphics.Color.rgb(7, 17, 30))
                previewContainer.value = this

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
        },
        update = { view ->
            previewContainer.value = view
            mountPreview()
        }
    )

    DisposableEffect(hostActivity, fragmentTag) {
        val resumeObserver = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) {
                // A view first attached while FragmentManager had saved state
                // must retry after the Activity resumes; otherwise it stays blank.
                mountPreview()
            }
        }
        hostActivity.lifecycle.addObserver(resumeObserver)

        onDispose {
            hostActivity.lifecycle.removeObserver(resumeObserver)
            val previewFragment = fragmentManager.findFragmentByTag(fragmentTag)
            if (previewFragment != null && !fragmentManager.isDestroyed) {
                // Do not skip teardown when state is saved and do not queue it:
                // the next screen must not race a second GodotFragment startup.
                fragmentManager.beginTransaction()
                    .setReorderingAllowed(true)
                    .remove(previewFragment)
                    .commitNowAllowingStateLoss()
            }
            previewContainer.value = null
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
