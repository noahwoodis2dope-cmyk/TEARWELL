package com.tearwell.android;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.graphics.Color;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.webkit.ConsoleMessage;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Set;
import java.util.HashSet;

/**
 * Godot Android plugin that shows a full-screen native WebView on top of the
 * Godot window and loads the bundled Tearwell HTML5 game.
 *
 * Godot stays alive behind the WebView: it draws the loading screen, handles
 * the app lifecycle, and gets a signal when the player presses Back.
 */
public class TearwellBridge extends GodotPlugin {
    private static final String TAG = "TearwellBridge";

    private WebView webView = null;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    public TearwellBridge(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "TearwellBridge";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("page_loaded", String.class));
        signals.add(new SignalInfo("page_error", String.class));
        signals.add(new SignalInfo("back_exit"));
        return signals;
    }

    /**
     * Creates the WebView and loads the given URL (for example
     * file:///android_asset/game/tearwell_game.html). The WebView stays hidden
     * until the page has finished loading, so the player sees the Godot
     * loading screen instead of a flash of an empty page.
     */
    @SuppressLint("SetJavaScriptEnabled")
    @UsedByGodot
    public void open(final String url) {
        runOnUiThread(() -> {
            final Activity activity = getActivity();
            if (activity == null) {
                return;
            }
            if (webView != null) {
                webView.loadUrl(url);
                return;
            }

            FrameLayout root = activity.findViewById(android.R.id.content);
            if (root == null) {
                emitSignal("page_error", "No content view");
                return;
            }

            WebView view = new WebView(activity);
            view.setBackgroundColor(Color.rgb(12, 9, 13));
            view.setOverScrollMode(View.OVER_SCROLL_NEVER);
            view.setVerticalScrollBarEnabled(false);
            view.setHorizontalScrollBarEnabled(false);
            view.setHapticFeedbackEnabled(false);
            // Block long-press text selection and context menus.
            view.setOnLongClickListener(v -> true);
            view.setFocusable(true);
            view.setFocusableInTouchMode(true);

            WebSettings settings = view.getSettings();
            settings.setJavaScriptEnabled(true);
            settings.setDomStorageEnabled(true);
            settings.setDatabaseEnabled(true);
            settings.setAllowFileAccess(true);
            settings.setAllowContentAccess(true);
            settings.setAllowFileAccessFromFileURLs(true);
            settings.setAllowUniversalAccessFromFileURLs(true);
            settings.setMediaPlaybackRequiresUserGesture(false);
            settings.setSupportZoom(false);
            settings.setBuiltInZoomControls(false);
            settings.setDisplayZoomControls(false);
            settings.setUseWideViewPort(true);
            settings.setLoadWithOverviewMode(true);
            settings.setTextZoom(100);

            view.setWebChromeClient(new WebChromeClient() {
                @Override
                public boolean onConsoleMessage(ConsoleMessage message) {
                    Log.d(TAG, message.message() + " (" + message.lineNumber() + ")");
                    return true;
                }
            });

            view.setWebViewClient(new WebViewClient() {
                @Override
                public void onPageFinished(WebView v, String finishedUrl) {
                    v.setVisibility(View.VISIBLE);
                    emitSignal("page_loaded", finishedUrl == null ? "" : finishedUrl);
                }

                @Override
                public void onReceivedError(WebView v, WebResourceRequest request, WebResourceError error) {
                    if (request != null && request.isForMainFrame()) {
                        String description = error == null ? "Unknown error" : String.valueOf(error.getDescription());
                        Log.e(TAG, "Page error: " + description);
                        emitSignal("page_error", description);
                    }
                }

                @Override
                public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest request) {
                    // Keep the game inside the app. No external pages.
                    return true;
                }
            });

            // Keep the screen on while the game is visible.
            activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

            view.setVisibility(View.INVISIBLE);
            root.addView(view, new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT));

            webView = view;
            view.loadUrl(url);
            view.requestFocus();
        });
    }

    /** Runs JavaScript in the game page. */
    @UsedByGodot
    public void eval(final String js) {
        runOnUiThread(() -> {
            if (webView != null) {
                webView.evaluateJavascript(js, null);
            }
        });
    }

    @UsedByGodot
    public void reload() {
        runOnUiThread(() -> {
            if (webView != null) {
                webView.reload();
            }
        });
    }

    @UsedByGodot
    public void setVisible(final boolean visible) {
        runOnUiThread(() -> {
            if (webView != null) {
                webView.setVisibility(visible ? View.VISIBLE : View.GONE);
            }
        });
    }

    /** Closes the app (used when the player presses Back outside of a run). */
    @UsedByGodot
    public void exitApp() {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity != null) {
                activity.finish();
            }
        });
    }

    /**
     * Back button: pause/resume during a run; leave the app on menus.
     * The page decides which case applies and answers with a JS result.
     */
    @Override
    public boolean onMainBackPressed() {
        final WebView view = webView;
        if (view == null) {
            return false;
        }
        final String js = BridgeUtil.backButtonScript();
        runOnUiThread(() -> view.evaluateJavascript(js, value -> {
            // evaluateJavascript returns a JSON value: "exit", "handled" or null.
            if (value != null && value.contains("exit")) {
                mainHandler.post(() -> emitSignal("back_exit"));
            }
        }));
        return true;
    }

    @Override
    public void onMainPause() {
        super.onMainPause();
        runOnUiThread(() -> {
            if (webView != null) {
                webView.onPause();
            }
        });
    }

    @Override
    public void onMainResume() {
        super.onMainResume();
        runOnUiThread(() -> {
            if (webView != null) {
                webView.onResume();
            }
        });
    }

    @Override
    public void onMainDestroy() {
        runOnUiThread(() -> {
            if (webView != null) {
                ViewGroup parent = (ViewGroup) webView.getParent();
                if (parent != null) {
                    parent.removeView(webView);
                }
                webView.destroy();
                webView = null;
            }
        });
        super.onMainDestroy();
    }
}
