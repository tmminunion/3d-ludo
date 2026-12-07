package id.nufat.ludo3d.firebase;

import android.util.Log;
import androidx.annotation.NonNull;

import com.google.firebase.messaging.FirebaseMessagingService;
import com.google.firebase.messaging.RemoteMessage;

import org.json.JSONObject;

import java.util.Map;

public class LudoFirebaseMessagingService extends FirebaseMessagingService {
    private static final String TAG = "LudoFCMService";

    @Override
    public void onNewToken(@NonNull String token) {
        super.onNewToken(token);
        Log.d(TAG, "FCM new token received");
        LudoFirebaseAnalytics.dispatchFcmToken(token);
    }

    @Override
    public void onMessageReceived(@NonNull RemoteMessage remoteMessage) {
        super.onMessageReceived(remoteMessage);
        String title = "";
        String body = "";
        RemoteMessage.Notification notif = remoteMessage.getNotification();
        if (notif != null) {
            if (notif.getTitle() != null) title = notif.getTitle();
            if (notif.getBody() != null) body = notif.getBody();
        }

        Map<String, String> data = remoteMessage.getData();
        String dataJson = "{}";
        if (data != null && !data.isEmpty()) {
            if (title.isEmpty() && data.containsKey("title")) {
                String dt = data.get("title");
                if (dt != null) title = dt;
            }
            if (body.isEmpty() && data.containsKey("body")) {
                String db = data.get("body");
                if (db != null) body = db;
            }
            try {
                dataJson = new JSONObject(data).toString();
            } catch (Throwable t) {
                Log.w(TAG, "Failed to serialize FCM data: " + t.getMessage());
            }
        }

        LudoFirebaseAnalytics.dispatchFcmMessage(title, body, dataJson);
    }
}
