package com.system.irtqaa

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

/**
 * Backward-compatible entry point for older UI call sites.
 * The former Compose Canvas portrait has been retired from display; all callers
 * now receive the live Godot-rendered 3D companion models.
 */
@Deprecated("Use SystemCompanion3DPreview directly.")
@Composable
fun SystemCompanionAnimatedAvatar(
    appearance: SystemCompanionAppearance,
    modifier: Modifier = Modifier
) {
    SystemCompanion3DPreview(modifier = modifier)
}
