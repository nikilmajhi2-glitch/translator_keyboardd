package com.lokesh.geminitranslatekeyboard

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.*

object GeminiTranslator {

    private val client = OkHttpClient()

    suspend fun translate(text: String, lang: String, key: String): String {
        return withContext(Dispatchers.IO) {
            val json = """
            {
              "contents": [{
                "parts":[{"text":"Translate to $lang: $text"}]
              }]
            }
            """.trimIndent()

            val request = Request.Builder()
                .url("https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent")
                .addHeader("x-goog-api-key", key)
                .post(RequestBody.create("application/json".toMediaType(), json))
                .build()

            client.newCall(request).execute().use {
                it.body?.string() ?: ""
            }
        }
    }
}
