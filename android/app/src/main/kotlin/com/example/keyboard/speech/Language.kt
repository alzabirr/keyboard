package com.example.keyboard.speech

/** Languages whose models are packed into this app. Codes are the engine's own. */
enum class Language(val code: String, val englishName: String, val ownName: String, val model: String) {
    BENGALI("bn", "Bengali", "বাংলা", "bn.tzf"),
    ENGLISH("en", "English", "English", "en-ru-uk.tzf");

    companion object {
        fun of(code: String?) = entries.firstOrNull { it.code == code } ?: BENGALI
    }
}
