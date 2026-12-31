package com.example.keyboard

import android.content.Context
import com.example.keyboard.speech.Language

/** Everything the app stores: finished setup, the language, dark mode, whether the bubble is wanted and where it sits. */
class Prefs(context: Context) {
    private val store = context.getSharedPreferences("settings", Context.MODE_PRIVATE)

    var language: Language
        get() = Language.of(store.getString("language", null))
        set(value) = store.edit().putString("language", value.code).apply()

    /** Black pages in the app and a black keyboard. */
    var dark: Boolean
        get() = store.getBoolean("dark", false)
        set(value) = store.edit().putBoolean("dark", value).apply()

    /** Setup is for new users. Someone who finished it once never sees it again. */
    var setUp: Boolean
        get() = store.getBoolean("set_up", false)
        set(value) = store.edit().putBoolean("set_up", value).apply()

    /** The user agreed to the explanation of the bubble in the app. */
    var bubbleAgreed: Boolean
        get() = store.getBoolean("bubble_agreed", false)
        set(value) = store.edit().putBoolean("bubble_agreed", value).apply()

    /** The bubble's switch. Turned on only after the user agreed. Without it the bubble stays hidden. */
    var bubble: Boolean
        get() = store.getBoolean("bubble", false)
        set(value) = store.edit().putBoolean("bubble", value).apply()

    var bubbleOnRight: Boolean
        get() = store.getBoolean("bubble_right", true)
        set(value) = store.edit().putBoolean("bubble_right", value).apply()

    /** Top edge as a share of the screen height. The default is above most keyboards. */
    var bubbleHeight: Float
        get() = store.getFloat("bubble_height", 0.44f)
        set(value) = store.edit().putFloat("bubble_height", value).apply()

    /** The same with the phone on its side, where keyboards take up most of the screen. */
    var bubbleHeightSideways: Float
        get() = store.getFloat("bubble_height_sideways", 0.2f)
        set(value) = store.edit().putFloat("bubble_height_sideways", value).apply()
}
