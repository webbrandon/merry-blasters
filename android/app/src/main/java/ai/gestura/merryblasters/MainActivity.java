package ai.gestura.merryblasters;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

/** Hosts the Merry Blasters web game full screen in a WebView. */
public class MainActivity extends Activity {
    private WebView web;
    /** True while a game is being played; only then do the volume keys fire. */
    private volatile boolean playing = false;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        web.setBackgroundColor(0xFF11163A);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        web.setWebViewClient(new WebViewClient());
        web.addJavascriptInterface(new Bridge(), "MBNative");
        setContentView(web);
        hideBars();
        if (state != null) {
            web.restoreState(state);
        } else {
            web.loadUrl("file:///android_asset/index.html?app=1");
        }
    }

    @SuppressWarnings("deprecation")
    private void hideBars() {
        if (Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController c = getWindow().getInsetsController();
            if (c != null) {
                c.hide(WindowInsets.Type.systemBars());
                c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            }
        } else {
            getWindow().getDecorView().setSystemUiVisibility(
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
        }
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideBars();
    }

    @Override
    protected void onPause() {
        super.onPause();
        for (int i = 0; i < 2; i++) if (held[i]) sendButton(i, false);
        web.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
    }

    /** Lets the game say when a round is in play. */
    private final class Bridge {
        @JavascriptInterface
        public void setPlaying(boolean p) { playing = p; }
    }

    /** Which volume keys are holding a fire button down in the game. */
    private final boolean[] held = new boolean[2];

    private void sendButton(int i, boolean down) {
        held[i] = down;
        web.evaluateJavascript("window.mbSetButton&&mbSetButton('" + (i == 0 ? "a" : "b") + "'," + down + ")", null);
    }

    /**
     * Volume up fires snowballs and volume down throws a jingle bell, but only during play.
     * A key that went down in play always gets its release, even if play stopped meanwhile,
     * so a fire button can never stay stuck on.
     */
    @Override
    public boolean dispatchKeyEvent(KeyEvent e) {
        int code = e.getKeyCode();
        if (code == KeyEvent.KEYCODE_VOLUME_UP || code == KeyEvent.KEYCODE_VOLUME_DOWN) {
            int i = code == KeyEvent.KEYCODE_VOLUME_UP ? 0 : 1;
            int action = e.getAction();
            if (action == KeyEvent.ACTION_DOWN && (playing || held[i])) {
                if (e.getRepeatCount() == 0 && !held[i]) sendButton(i, true);
                return true;
            }
            if (action == KeyEvent.ACTION_UP && held[i]) {
                sendButton(i, false);
                return true;
            }
        }
        return super.dispatchKeyEvent(e);
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }
}
