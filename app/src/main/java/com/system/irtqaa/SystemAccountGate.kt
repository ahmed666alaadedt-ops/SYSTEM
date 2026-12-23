package com.system.irtqaa

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember

/**
 * Production builds restore the signed-in Firebase account or the normal local guest.
 * The side-by-side preview build deliberately avoids Firebase because it has a
 * distinct application ID and no Firebase Android client registration.
 */
@Composable
fun SystemAccountGate(
    content: @Composable (SystemFirebaseAccount) -> Unit
) {
    if (BuildConfig.IS_PREVIEW_BUILD) {
        val previewAccount = remember {
            SystemFirebaseAccount(
                userId = "system_guest_preview",
                displayName = "لاعب تجريبي",
                email = "",
                avatarUrl = ""
            )
        }
        content(previewAccount)
        return
    }

    val repository = remember {
        FirebaseSystemAccountRepository()
    }
    val firebaseUser = remember {
        repository.currentUser()
    }
    val account = remember(firebaseUser) {
        if (firebaseUser != null) {
            SystemFirebaseAccount(
                userId = firebaseUser.uid,
                displayName = firebaseUser.displayName
                    ?: firebaseUser.email?.substringBefore("@")
                    ?: "لاعب",
                email = firebaseUser.email.orEmpty(),
                avatarUrl = firebaseUser.photoUrl?.toString().orEmpty()
            )
        } else {
            SystemFirebaseAccount(
                userId = "system_guest_local",
                displayName = "لاعب",
                email = "",
                avatarUrl = ""
            )
        }
    }

    content(account)
}
