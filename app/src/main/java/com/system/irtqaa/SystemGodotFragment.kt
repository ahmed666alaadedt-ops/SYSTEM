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
            if (arguments?.getBoolean(ARG_NPC_SHOWCASE, false) == true) {
                add("--system-npc-showcase")
                val guideFocus = arguments?.getString(ARG_GUIDE_FOCUS)
                    ?.takeIf { it == "miyar" || it == "adam" } ?: "both"
                add("--system-guide-focus=$guideFocus")
            }
        }
    }

    override fun getHostPlugins(godot: Godot): Set<GodotPlugin> {
        return setOf(SystemAndroidHostPlugin(godot))
    }

    companion object {
        private const val ARG_WORLD_ID = "system_godot_world_id"
        private const val ARG_COMPANION_PREVIEW = "system_godot_companion_preview"
        private const val ARG_NPC_SHOWCASE = "system_godot_npc_showcase"
        private const val ARG_GUIDE_FOCUS = "system_godot_guide_focus"

        fun newInstance(
            worldId: String,
            companionPreview: Boolean = false,
            npcShowcase: Boolean = false,
            guideFocus: String = "both"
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
                    putBoolean(ARG_NPC_SHOWCASE, npcShowcase)
                    putString(ARG_GUIDE_FOCUS, guideFocus)
                }
            }
        }
    }
}
