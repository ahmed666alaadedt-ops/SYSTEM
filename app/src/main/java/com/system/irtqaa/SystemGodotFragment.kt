package com.system.irtqaa

import android.os.Bundle
import org.godotengine.godot.Godot
import org.godotengine.godot.GodotFragment
import org.godotengine.godot.plugin.GodotPlugin

/**
 * Loads the canonical game pack and registers the authenticated Android
 * marketplace transport with this one Godot engine instance.
 */
class SystemGodotFragment : GodotFragment() {
    override fun getCommandLine(): MutableList<String> {
        val requestedWorld = arguments?.getString(ARG_WORLD_ID)
            ?.takeIf { it == SystemGodotRuntimeContract.WorldId.MODERN.wireValue }
            ?: SystemGodotRuntimeContract.WorldId.MODERN.wireValue
        return mutableListOf(
            "--main-pack",
            "res://main.pck",
            "--",
            "--system-world=$requestedWorld"
        ).apply {
            if (arguments?.getBoolean(ARG_COMPANION_PREVIEW, false) == true) {
                add("--system-companion-preview")
            }
        }
    }

    override fun getHostPlugins(godot: Godot): Set<GodotPlugin> {
        return setOf(SystemAndroidHostPlugin(godot))
    }

    companion object {
        private const val ARG_WORLD_ID = "system_godot_world_id"
        private const val ARG_COMPANION_PREVIEW = "system_godot_companion_preview"

        fun newInstance(
            worldId: String,
            companionPreview: Boolean = false
        ): SystemGodotFragment {
            return SystemGodotFragment().apply {
                arguments = Bundle().apply {
                    putString(
                        ARG_WORLD_ID,
                        if (worldId == SystemGodotRuntimeContract.WorldId.MODERN.wireValue) {
                            worldId
                        } else {
                            SystemGodotRuntimeContract.WorldId.MODERN.wireValue
                        }
                    )
                    putBoolean(ARG_COMPANION_PREVIEW, companionPreview)
                }
            }
        }
    }
}
