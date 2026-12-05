package org.runnerup.screens;

import android.app.Activity;
import android.app.Application;
import android.app.Dialog;
import android.content.ComponentName;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.os.IBinder;
import android.view.View;
import androidx.test.core.app.ActivityScenario;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.viewpager2.widget.ViewPager2;
import com.google.android.material.tabs.TabLayout;
import java.io.File;
import java.io.FileOutputStream;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.Shadows;
import org.robolectric.annotation.Config;
import org.robolectric.annotation.GraphicsMode;
import org.robolectric.shadows.ShadowDialog;
import org.robolectric.shadows.ShadowLooper;
import org.runnerup.R;
import org.runnerup.tracker.Tracker;
import org.runnerup.view.MainLayout;

/**
 * Renders the main screens to PNG files so the look can be checked without a phone.
 *
 * <p>Run: ./gradlew :app:testLatestDebugUnitTest --tests '*ScreenshotTest*'. The images are
 * written to app/build/screens/.
 */
@RunWith(AndroidJUnit4.class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = 36, qualifiers = "es-w393dp-h852dp-port-xhdpi")
public class ScreenshotTest {

  private static final File OUT = new File("build/screens");

  @Test
  public void mainScreens() {
    OUT.mkdirs();
    // Robolectric does not bind services on its own: give it the real tracker
    Application app = RuntimeEnvironment.getApplication();
    Tracker tracker = Robolectric.buildService(Tracker.class).create().get();
    IBinder binder = tracker.onBind(new Intent(app, Tracker.class));
    Shadows.shadowOf(app)
        .setComponentNameAndServiceForBindService(new ComponentName(app, Tracker.class), binder);
    try (ActivityScenario<MainLayout> scenario = ActivityScenario.launch(MainLayout.class)) {
      scenario.onActivity(
          activity -> {
            idle();
            ViewPager2 pager = activity.findViewById(R.id.pager);

            // Start tab and its three workout tabs
            TabLayout startTabs = activity.findViewById(R.id.start_tabs);
            String[] names = {"inicio_basico", "inicio_intervalos", "inicio_avanzado"};
            for (int i = 0; startTabs != null && i < startTabs.getTabCount() && i < 3; i++) {
              startTabs.getTabAt(i).select();
              idle();
              save(activity, names[i]);
            }

            pager.setCurrentItem(1, false);
            idle();
            save(activity, "historial");

            pager.setCurrentItem(2, false);
            idle();
            save(activity, "ajustes");

            pager.setCurrentItem(0, false);
            idle();
            View gps = activity.findViewById(R.id.gps_enable_button);
            if (gps != null && gps.getVisibility() == View.VISIBLE) {
              gps.performClick();
              idle();
              Dialog dialog = ShadowDialog.getLatestDialog();
              if (dialog != null && dialog.isShowing()) {
                saveView(dialog.getWindow().getDecorView(), "asistente_gps");
              }
            }
          });
    }
  }

  private static void idle() {
    for (int i = 0; i < 5; i++) {
      ShadowLooper.idleMainLooper();
    }
  }

  private static void save(Activity activity, String name) {
    saveView(activity.getWindow().getDecorView(), name);
  }

  private static void saveView(View root, String name) {
    int w = root.getWidth();
    int h = root.getHeight();
    if (w == 0 || h == 0) {
      return;
    }
    Bitmap bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
    root.draw(new Canvas(bitmap));
    try (FileOutputStream out = new FileOutputStream(new File(OUT, name + ".png"))) {
      bitmap.compress(Bitmap.CompressFormat.PNG, 100, out);
    } catch (Exception e) {
      throw new RuntimeException(e);
    }
  }
}
