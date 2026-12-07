package id.nufat.ludo3d.firebase;

import android.Manifest;
import android.app.Activity;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import androidx.annotation.NonNull;

import com.google.firebase.analytics.FirebaseAnalytics;
import com.google.firebase.messaging.FirebaseMessaging;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;

import java.util.HashSet;
import java.util.Map;
import java.util.Set;

public class LudoFirebaseAnalytics extends GodotPlugin {
    private static final String TAG = "LudoFirebaseAnalytics";
    private static final String DEFAULT_CHANNEL_ID = "ludo3d_general";
    private static final String DEFAULT_CHANNEL_NAME = "3D Ludo Notifications";
    private static final int REQ_POST_NOTIFICATIONS = 9401;

    private static volatile LudoFirebaseAnalytics activeInstance = null;

    private FirebaseAnalytics firebaseAnalytics = null;
    private boolean initAttempted = false;
    private boolean channelCreated = false;

    public LudoFirebaseAnalytics(Godot godot) {
        super(godot);
        activeInstance = this;
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "LudoFirebaseAnalytics";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("fcm_token_received", String.class));
        signals.add(new SignalInfo("fcm_message_received", String.class, String.class, String.class));
        signals.add(new SignalInfo("fcm_topic_result", String.class, Boolean.class, Boolean.class));
        signals.add(new SignalInfo("notification_permission_result", Boolean.class));
        return signals;
    }

    @Override
    public View onMainCreate(Activity activity) {
        activeInstance = this;
        ensureNotificationChannel(activity);
        return super.onMainCreate(activity);
    }

    @Override
    public void onMainDestroy() {
        if (activeInstance == this) {
            activeInstance = null;
        }
        super.onMainDestroy();
    }

    @Override
    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            boolean granted = grantResults != null
                    && grantResults.length > 0
                    && grantResults[0] == PackageManager.PERMISSION_GRANTED;
            emitSignal("notification_permission_result", granted);
        }
    }

    static void dispatchFcmToken(String token) {
        LudoFirebaseAnalytics inst = activeInstance;
        if (inst != null && token != null && !token.isEmpty()) {
            inst.emitSignal("fcm_token_received", token);
        }
    }

    static void dispatchFcmMessage(String title, String body, String dataJson) {
        LudoFirebaseAnalytics inst = activeInstance;
        if (inst != null) {
            inst.emitSignal(
                    "fcm_message_received",
                    title != null ? title : "",
                    body != null ? body : "",
                    dataJson != null ? dataJson : "{}"
            );
        }
    }

    private void ensureNotificationChannel(Context ctx) {
        if (channelCreated || ctx == null) return;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null) {
                    NotificationChannel ch = new NotificationChannel(
                            DEFAULT_CHANNEL_ID,
                            DEFAULT_CHANNEL_NAME,
                            NotificationManager.IMPORTANCE_DEFAULT
                    );
                    ch.setDescription("Event, turnamen, dan kabar terbaru 3D Ludo");
                    nm.createNotificationChannel(ch);
                    channelCreated = true;
                }
            } catch (Throwable t) {
                Log.w(TAG, "createNotificationChannel failed: " + t.getMessage());
            }
        } else {
            channelCreated = true;
        }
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

    // =========================================================================
    // Firebase Cloud Messaging (FCM)
    // =========================================================================

    @UsedByGodot
    public void getFcmToken() {
        try {
            FirebaseMessaging.getInstance().getToken().addOnCompleteListener(task -> {
                if (task.isSuccessful()) {
                    String token = task.getResult();
                    if (token != null && !token.isEmpty()) {
                        emitSignal("fcm_token_received", token);
                    }
                } else {
                    Log.w(TAG, "getFcmToken failed", task.getException());
                }
            });
        } catch (Throwable t) {
            Log.w(TAG, "getFcmToken unavailable: " + t.getMessage());
        }
    }

    @UsedByGodot
    public void subscribeToTopic(String topic) {
        if (topic == null || topic.isEmpty()) return;
        try {
            FirebaseMessaging.getInstance().subscribeToTopic(topic).addOnCompleteListener(task -> {
                boolean ok = task.isSuccessful();
                if (!ok) {
                    Log.w(TAG, "subscribeToTopic failed: " + topic, task.getException());
                }
                emitSignal("fcm_topic_result", topic, true, ok);
            });
        } catch (Throwable t) {
            Log.w(TAG, "subscribeToTopic unavailable: " + t.getMessage());
            emitSignal("fcm_topic_result", topic, true, false);
        }
    }

    @UsedByGodot
    public void unsubscribeFromTopic(String topic) {
        if (topic == null || topic.isEmpty()) return;
        try {
            FirebaseMessaging.getInstance().unsubscribeFromTopic(topic).addOnCompleteListener(task -> {
                boolean ok = task.isSuccessful();
                if (!ok) {
                    Log.w(TAG, "unsubscribeFromTopic failed: " + topic, task.getException());
                }
                emitSignal("fcm_topic_result", topic, false, ok);
            });
        } catch (Throwable t) {
            Log.w(TAG, "unsubscribeFromTopic unavailable: " + t.getMessage());
            emitSignal("fcm_topic_result", topic, false, false);
        }
    }

    @UsedByGodot
    public boolean hasNotificationPermission() {
        if (Build.VERSION.SDK_INT < 33) {
            return true;
        }
        Activity act = getActivity();
        if (act == null) return false;
        try {
            return act.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                    == PackageManager.PERMISSION_GRANTED;
        } catch (Throwable t) {
            return false;
        }
    }

    @UsedByGodot
    public void requestNotificationPermission() {
        Activity act = getActivity();
        if (act == null) return;
        ensureNotificationChannel(act);
        if (Build.VERSION.SDK_INT < 33) {
            emitSignal("notification_permission_result", true);
            return;
        }
        if (hasNotificationPermission()) {
            emitSignal("notification_permission_result", true);
            return;
        }
        runOnUiThread(() -> {
            try {
                act.requestPermissions(
                        new String[]{Manifest.permission.POST_NOTIFICATIONS},
                        REQ_POST_NOTIFICATIONS
                );
            } catch (Throwable t) {
                Log.w(TAG, "requestNotificationPermission failed: " + t.getMessage());
                emitSignal("notification_permission_result", false);
            }
        });
    }

    @UsedByGodot
    public String getInitialPushData() {
        Activity act = getActivity();
        if (act == null) return "{}";
        Intent intent = act.getIntent();
        if (intent == null) return "{}";
        Bundle extras = intent.getExtras();
        if (extras == null || extras.isEmpty()) return "{}";
        JSONObject obj = new JSONObject();
        try {
            for (String key : extras.keySet()) {
                if (key == null || key.startsWith("google.") || key.startsWith("gcm.")
                        || key.equals("from") || key.equals("collapse_key")) {
                    continue;
                }
                Object val = extras.get(key);
                if (val instanceof String || val instanceof Number || val instanceof Boolean) {
                    obj.put(key, val);
                }
            }
        } catch (Throwable t) {
            Log.w(TAG, "getInitialPushData failed: " + t.getMessage());
        }
        return obj.toString();
    }
}
