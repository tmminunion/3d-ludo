package id.nufat.thecuptip.pgs;

import android.app.Activity;
import android.content.Intent;
import android.view.View;

import androidx.annotation.NonNull;

import com.google.android.gms.games.GamesSignInClient;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * Plugin Godot: SDK Layanan game Play v2.
 * GDScript: Engine.get_singleton("CupTipPlayGames").checkAuth() / signIn()
 * Sinyal: auth_changed(bool)
 */
public class CupTipPlayGames extends GodotPlugin {
    public CupTipPlayGames(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "CupTipPlayGames";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("auth_changed", Boolean.class));
        return signals;
    }

    @Override
    public View onMainCreate(Activity activity) {
        PlayGamesSdk.initialize(activity);
        return null;
    }

    @UsedByGodot
    public void checkAuth() {
        run(false);
    }

    @UsedByGodot
    public void signIn() {
        run(true);
    }

    @UsedByGodot
    public void unlockAchievement(final String id) {
        final Activity a = getActivity();
        if (a != null) a.runOnUiThread(() -> PlayGames.getAchievementsClient(a).unlock(id));
    }

    @UsedByGodot
    public void setAchievementSteps(final String id, final int steps) {
        final Activity a = getActivity();
        if (a != null && steps > 0) a.runOnUiThread(() -> PlayGames.getAchievementsClient(a).setSteps(id, steps));
    }

    @UsedByGodot
    public void submitScore(final String leaderboardId, final int score) {
        final Activity a = getActivity();
        if (a != null) a.runOnUiThread(() -> PlayGames.getLeaderboardsClient(a).submitScore(leaderboardId, score));
    }

    @UsedByGodot
    public void showAchievements() {
        final Activity a = getActivity();
        if (a != null) a.runOnUiThread(() -> PlayGames.getAchievementsClient(a).getAchievementsIntent()
                .addOnSuccessListener(i -> open(a, i)));
    }

    @UsedByGodot
    public void showLeaderboards() {
        final Activity a = getActivity();
        if (a != null) a.runOnUiThread(() -> PlayGames.getLeaderboardsClient(a).getAllLeaderboardsIntent()
                .addOnSuccessListener(i -> open(a, i)));
    }

    private void open(Activity a, Intent intent) {
        a.startActivityForResult(intent, 9003);
    }

    private void run(final boolean interactive) {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("auth_changed", false);
            return;
        }
        activity.runOnUiThread(() -> {
            GamesSignInClient client = PlayGames.getGamesSignInClient(activity);
            (interactive ? client.signIn() : client.isAuthenticated()).addOnCompleteListener(task ->
                    emitSignal("auth_changed", task.isSuccessful() && task.getResult().isAuthenticated()));
        });
    }
}
