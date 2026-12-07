package id.nufat.ludo3d.firebase;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;
import androidx.annotation.NonNull;

import com.google.firebase.analytics.FirebaseAnalytics;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Map;

public class LudoFirebaseAnalytics extends GodotPlugin {
    private static final String TAG = "LudoFirebaseAnalytics";
    private FirebaseAnalytics firebaseAnalytics = null;
    private boolean initAttempted = false;

    public LudoFirebaseAnalytics(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "LudoFirebaseAnalytics";
    }

    private FirebaseAnalytics ensureAnalytics() {
        if (firebaseAnalytics != null) return firebaseAnalytics;
        if (initAttempted) return null;
        initAttempted = true;
        Activity act = getActivity();
        if (act == null) return null;
        try {
            firebaseAnalytics = FirebaseAnalytics.getInstance(act.getApplicationContext());
        } catch (Throwable t) {
            Log.w(TAG, "FirebaseAnalytics unavailable: " + t.getMessage());
            firebaseAnalytics = null;
        }
        return firebaseAnalytics;
    }

    @UsedByGodot
    public boolean isAvailable() {
        return ensureAnalytics() != null;
    }

    @UsedByGodot
    public void logEvent(String eventName, Dictionary params) {
        if (eventName == null || eventName.isEmpty()) return;
        final FirebaseAnalytics fa = ensureAnalytics();
        if (fa == null) return;
        final Bundle bundle = new Bundle();
        if (params != null) {
            for (Map.Entry<String, Object> entry : params.entrySet()) {
                String k = entry.getKey();
                Object v = entry.getValue();
                if (k == null || k.isEmpty() || v == null) continue;
                if (v instanceof Integer) {
                    bundle.putLong(k, ((Integer) v).longValue());
                } else if (v instanceof Long) {
                    bundle.putLong(k, (Long) v);
                } else if (v instanceof Float) {
                    bundle.putDouble(k, ((Float) v).doubleValue());
                } else if (v instanceof Double) {
                    bundle.putDouble(k, (Double) v);
                } else if (v instanceof Boolean) {
                    bundle.putLong(k, ((Boolean) v) ? 1L : 0L);
                } else {
                    String s = String.valueOf(v);
                    if (s.length() > 100) s = s.substring(0, 100);
                    bundle.putString(k, s);
                }
            }
        }
        try {
            fa.logEvent(eventName, bundle);
        } catch (Throwable t) {
            Log.w(TAG, "logEvent failed: " + t.getMessage());
        }
    }

    @UsedByGodot
    public void setUserProperty(String name, String value) {
        if (name == null || name.isEmpty()) return;
        final FirebaseAnalytics fa = ensureAnalytics();
        if (fa == null) return;
        try {
            String val = (value != null && value.length() > 36) ? value.substring(0, 36) : value;
            fa.setUserProperty(name, val);
        } catch (Throwable t) {
            Log.w(TAG, "setUserProperty failed: " + t.getMessage());
        }
    }

    @UsedByGodot
    public void setUserId(String userId) {
        final FirebaseAnalytics fa = ensureAnalytics();
        if (fa == null) return;
        try {
            fa.setUserId((userId != null && !userId.isEmpty()) ? userId : null);
        } catch (Throwable t) {
            Log.w(TAG, "setUserId failed: " + t.getMessage());
        }
    }

    @UsedByGodot
    public void setAnalyticsCollectionEnabled(boolean enabled) {
        final FirebaseAnalytics fa = ensureAnalytics();
        if (fa == null) return;
        try {
            fa.setAnalyticsCollectionEnabled(enabled);
        } catch (Throwable t) {
            Log.w(TAG, "setAnalyticsCollectionEnabled failed: " + t.getMessage());
        }
    }
}
