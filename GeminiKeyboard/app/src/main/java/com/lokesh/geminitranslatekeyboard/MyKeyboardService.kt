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
