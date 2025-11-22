#!/bin/bash

echo "📌 Creating fresh Android project structure..."

mkdir -p app/src/main/java/com/lokesh/geminitranslatekeyboard
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/xml

# -------------------------------
# settings.gradle.kts
# -------------------------------
cat > settings.gradle.kts << 'FILE'
rootProject.name = "GeminiKeyboard"
include(":app")
FILE

# -------------------------------
# Root build.gradle.kts
# -------------------------------
cat > build.gradle.kts << 'FILE'
plugins {
    id("com.android.application") version "8.5.0" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
}
FILE

# -------------------------------
# gradle.properties
# -------------------------------
cat > gradle.properties << 'FILE'
org.gradle.jvmargs=-Xmx2048m
android.useAndroidX=true
kotlin.code.style=official
FILE

# -------------------------------
# app/build.gradle.kts
# -------------------------------
cat > app/build.gradle.kts << 'FILE'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.lokesh.geminitranslatekeyboard"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.lokesh.geminitranslatekeyboard"
        minSdk = 24
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"

        buildConfigField("String", "GEMINI_API_KEY", "\"YOUR_KEY_HERE\"")
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
}
FILE

# -------------------------------
# AndroidManifest.xml
# -------------------------------
cat > app/src/main/AndroidManifest.xml << 'FILE'
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.lokesh.geminitranslatekeyboard">

    <uses-permission android:name="android.permission.INTERNET"/>

    <application
        android:label="Gemini Translator Keyboard"
        android:theme="@android:style/Theme.Material.Light">

        <service
            android:name=".MyKeyboardService"
            android:permission="android.permission.BIND_INPUT_METHOD"
            android:exported="true">

            <intent-filter>
                <action android:name="android.view.InputMethod"/>
            </intent-filter>

            <meta-data
                android:name="android.view.im"
                android:resource="@xml/method"/>
        </service>

    </application>
</manifest>
FILE

# -------------------------------
# keyboard_view.xml
# -------------------------------
cat > app/src/main/res/layout/keyboard_view.xml << 'FILE'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:orientation="vertical"
    android:layout_width="match_parent"
    android:layout_height="wrap_content">

    <KeyboardView
        android:id="@+id/keyboardView"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"/>

    <Button
        android:id="@+id/btnTranslate"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Translate"/>

</LinearLayout>
FILE

# -------------------------------
# qwerty.xml
# -------------------------------
cat > app/src/main/res/xml/qwerty.xml << 'FILE'
<Keyboard xmlns:android="http://schemas.android.com/apk/res/android"
    android:keyWidth="10%p"
    android:keyHeight="48dp">

    <Row>
        <Key android:codes="113" android:keyLabel="q"/>
        <Key android:codes="119" android:keyLabel="w"/>
        <Key android:codes="101" android:keyLabel="e"/>
        <Key android:codes="114" android:keyLabel="r"/>
        <Key android:codes="116" android:keyLabel="t"/>
        <Key android:codes="121" android:keyLabel="y"/>
        <Key android:codes="117" android:keyLabel="u"/>
        <Key android:codes="105" android:keyLabel="i"/>
        <Key android:codes="111" android:keyLabel="o"/>
        <Key android:codes="112" android:keyLabel="p"/>
    </Row>
</Keyboard>
FILE

# -------------------------------
# method.xml
# -------------------------------
cat > app/src/main/res/xml/method.xml << 'FILE'
<input-method xmlns:android="http://schemas.android.com/apk/res/android">
    <subtype
        android:imeSubtypeLocale="en_US"
        android:imeSubtypeMode="keyboard"/>
</input-method>
FILE

# -------------------------------
# GeminiTranslator.kt
# -------------------------------
cat > app/src/main/java/com/lokesh/geminitranslatekeyboard/GeminiTranslator.kt << 'FILE'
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
FILE

# -------------------------------
# MyKeyboardService.kt
# -------------------------------
cat > app/src/main/java/com/lokesh/geminitranslatekeyboard/MyKeyboardService.kt << 'FILE'
package com.lokesh.geminitranslatekeyboard

import android.inputmethodservice.InputMethodService
import android.inputmethodservice.Keyboard
import android.inputmethodservice.KeyboardView
import android.view.KeyEvent
import android.view.View
import android.widget.Button
import kotlinx.coroutines.*

class MyKeyboardService : InputMethodService(), KeyboardView.OnKeyboardActionListener {

    private val scope = CoroutineScope(Dispatchers.Main)
    private lateinit var keyboardView: KeyboardView
    private lateinit var translateBtn: Button

    override fun onCreateInputView(): View {
        val view = layoutInflater.inflate(R.layout.keyboard_view, null)
        keyboardView = view.findViewById(R.id.keyboardView)
        translateBtn = view.findViewById(R.id.btnTranslate)

        keyboardView.keyboard = Keyboard(this, R.xml.qwerty)
        keyboardView.setOnKeyboardActionListener(this)

        translateBtn.setOnClickListener { translateCurrentText() }

        return view
    }

    private fun translateCurrentText() {
        val ic = currentInputConnection ?: return
        val text = ic.getExtractedText(null, 0)?.text?.toString() ?: return

        scope.launch {
            val translated = GeminiTranslator.translate(
                text,
                "Hindi",
                BuildConfig.GEMINI_API_KEY
            )

            ic.commitText(translated, 1)
        }
    }

    override fun onKey(primaryCode: Int, keyCodes: IntArray?) {
        val ic = currentInputConnection ?: return

        when (primaryCode) {
            Keyboard.KEYCODE_DELETE -> ic.deleteSurroundingText(1, 0)
            else -> ic.commitText(primaryCode.toChar().toString(), 1)
        }
    }

    override fun onPress(i: Int) {}
    override fun onRelease(i: Int) {}
    override fun swipeLeft() {}
    override fun swipeRight() {}
    override fun swipeDown() {}
    override fun swipeUp() {}
}
FILE

echo "📌 Creating Gradle wrapper..."
gradle wrapper

echo "✅ Project created at: ~/GeminiKeyboard"
