/*
 * Copyright (C) 2026
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, either version 3 of the License, or
 *  (at your option) any later version.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

package org.runnerup.view;

import android.Manifest;
import android.annotation.SuppressLint;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.net.Uri;
import android.os.Build;
import android.os.PowerManager;
import android.provider.Settings;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AlertDialog;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;
import androidx.preference.PreferenceManager;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.runnerup.R;
import org.runnerup.common.R.string;
import org.runnerup.tracker.component.TrackerCadence;

/**
 * Guides the user through what the GPS needs, one requirement at a time.
 *
 * <p>Required steps come first (precise location, phone location turned on). Optional steps follow
 * (notifications, physical activity, nearby devices, battery optimization). Each dialog states
 * whether the step is required or optional. When a step is resolved the next pending one is shown.
 * Cancelling a required step stops the sequence; an optional step can be skipped for now or never
 * asked again.
 *
 * <p>Background location ("Allow all the time") is not requested: recording runs in a foreground
 * service of type location, which works with "While using the app".
 */
public class GpsSetupWizard {

  /** Called when the sequence ends. */
  public interface Listener {
    /**
     * @param requiredOk true if every required step is satisfied
     */
    void onGpsSetupFinished(boolean requiredOk);
  }

  private enum Step {
    LOCATION(true),
    GPS_ON(true),
    NOTIFICATIONS(false),
    ACTIVITY(false),
    BLUETOOTH(false),
    BATTERY(false);

    final boolean required;

    Step(boolean required) {
      this.required = required;
    }
  }

  private static final String PREF_ASKED_PREFIX = "gps_setup_asked_";
  private static final String PREF_NEVER_PREFIX = "gps_setup_never_";

  private final Fragment fragment;
  private final Listener listener;
  private final ActivityResultLauncher<String[]> permissionLauncher;
  private final ActivityResultLauncher<Intent> settingsLauncher;

  /** Optional steps handled (granted, skipped or attempted) in the current sequence. */
  private final Set<Step> handled = new HashSet<>();

  private boolean withGps = true;
  private boolean running = false;
  private AlertDialog dialog = null;

  /** Must be created before the fragment is created (field initializer or constructor). */
  public GpsSetupWizard(Fragment fragment, Listener listener) {
    this.fragment = fragment;
    this.listener = listener;
    this.permissionLauncher =
        fragment.registerForActivityResult(
            new ActivityResultContracts.RequestMultiplePermissions(), this::onPermissionResult);
    this.settingsLauncher =
        fragment.registerForActivityResult(
            new ActivityResultContracts.StartActivityForResult(), result -> next());
  }

  /** True if every required step is satisfied, without showing anything. */
  public static boolean requiredSatisfied(Context ctx, boolean withGps) {
    if (!withGps) {
      return true;
    }
    return isLocationGranted(ctx) && isGpsOn(ctx);
  }

  /**
   * Starts the sequence. If nothing is pending, the listener is called at once.
   *
   * @param withGps false for sports without GPS (only optional steps apply)
   */
  public void start(boolean withGps) {
    if (running) {
      return;
    }
    this.withGps = withGps;
    this.running = true;
    handled.clear();

    List<Step> pending = pendingSteps();
    if (pending.size() > 1) {
      showOverview(pending);
    } else {
      next();
    }
  }

  // --- Sequence ---

  private void next() {
    if (!running || !fragment.isAdded()) {
      running = false;
      return;
    }
    List<Step> pending = pendingSteps();
    if (pending.isEmpty()) {
      finish();
      return;
    }
    showStep(pending.get(0), pending);
  }

  private void finish() {
    running = false;
    dismissDialog();
    if (fragment.isAdded()) {
      listener.onGpsSetupFinished(requiredSatisfied(fragment.requireContext(), withGps));
    }
  }

  private void cancel() {
    running = false;
    dismissDialog();
    if (fragment.isAdded()) {
      listener.onGpsSetupFinished(false);
    }
  }

  /** Steps not yet satisfied, required first, excluding optional steps already handled. */
  private List<Step> pendingSteps() {
    Context ctx = fragment.requireContext();
    List<Step> list = new ArrayList<>();
    for (Step step : Step.values()) {
      if (!applies(ctx, step) || isSatisfied(ctx, step)) {
        continue;
      }
      if (!step.required && (handled.contains(step) || isNeverAsk(ctx, step))) {
        continue;
      }
      list.add(step);
    }
    return list;
  }

  private boolean applies(Context ctx, Step step) {
    switch (step) {
      case LOCATION:
      case GPS_ON:
        return withGps;
      case NOTIFICATIONS:
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU;
      case ACTIVITY:
        {
          if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return false;
          }
          SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(ctx);
          boolean enabled =
              prefs.getBoolean(ctx.getString(R.string.pref_use_cadence_step_sensor), true);
          return enabled && TrackerCadence.isAvailable(ctx);
        }
      case BLUETOOTH:
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && hrmName(ctx) != null;
      case BATTERY:
        return true;
    }
    return false;
  }

  private static boolean isSatisfied(Context ctx, Step step) {
    switch (step) {
      case LOCATION:
        return isLocationGranted(ctx);
      case GPS_ON:
        return isGpsOn(ctx);
      case NOTIFICATIONS:
      case ACTIVITY:
      case BLUETOOTH:
        return allGranted(ctx, permissionsFor(step));
      case BATTERY:
        {
          PowerManager pm = ContextCompat.getSystemService(ctx, PowerManager.class);
          return pm == null || pm.isIgnoringBatteryOptimizations(ctx.getPackageName());
        }
    }
    return true;
  }

  private static String[] permissionsFor(Step step) {
    switch (step) {
      case LOCATION:
        return new String[] {
          Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION
        };
      case NOTIFICATIONS:
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
            ? new String[] {Manifest.permission.POST_NOTIFICATIONS}
            : new String[0];
      case ACTIVITY:
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
            ? new String[] {Manifest.permission.ACTIVITY_RECOGNITION}
            : new String[0];
      case BLUETOOTH:
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
            ? new String[] {
              Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_SCAN
            }
            : new String[0];
      default:
        return new String[0];
    }
  }

  private static boolean isLocationGranted(Context ctx) {
    // Precise location is required: approximate location is not enough to record a route.
    return ContextCompat.checkSelfPermission(ctx, Manifest.permission.ACCESS_FINE_LOCATION)
        == PackageManager.PERMISSION_GRANTED;
  }

  private static boolean isGpsOn(Context ctx) {
    LocationManager lm = ContextCompat.getSystemService(ctx, LocationManager.class);
    return lm != null && lm.isProviderEnabled(LocationManager.GPS_PROVIDER);
  }

  private static boolean allGranted(Context ctx, String[] perms) {
    for (String p : perms) {
      if (ContextCompat.checkSelfPermission(ctx, p) != PackageManager.PERMISSION_GRANTED) {
        return false;
      }
    }
    return true;
  }

  private static String hrmName(Context ctx) {
    SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(ctx);
    String name = prefs.getString(ctx.getString(R.string.pref_bt_name), null);
    return (name == null || name.isEmpty()) ? null : name;
  }

  /**
   * True if Android will no longer show the permission request (denied twice, or "don't ask
   * again"): the only way left is the app settings.
   */
  private boolean isBlocked(Step step) {
    Context ctx = fragment.requireContext();
    SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(ctx);
    for (String p : permissionsFor(step)) {
      if (ContextCompat.checkSelfPermission(ctx, p) == PackageManager.PERMISSION_GRANTED) {
        continue;
      }
      boolean askedBefore = prefs.getBoolean(PREF_ASKED_PREFIX + p, false);
      if (askedBefore && !fragment.shouldShowRequestPermissionRationale(p)) {
        return true;
      }
    }
    return false;
  }

  private static boolean isNeverAsk(Context ctx, Step step) {
    SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(ctx);
    if (step == Step.BATTERY
        && prefs.getBoolean(
            ctx.getString(R.string.pref_suppress_battery_optimization_popup), false)) {
      return true;
    }
    return prefs.getBoolean(PREF_NEVER_PREFIX + step.name(), false);
  }

  private void setNeverAsk(Step step) {
    Context ctx = fragment.requireContext();
    SharedPreferences.Editor editor = PreferenceManager.getDefaultSharedPreferences(ctx).edit();
    editor.putBoolean(PREF_NEVER_PREFIX + step.name(), true);
    if (step == Step.BATTERY) {
      editor.putBoolean(ctx.getString(R.string.pref_suppress_battery_optimization_popup), true);
    }
    editor.apply();
  }

  // --- Dialogs ---

  private void showOverview(List<Step> pending) {
    Context ctx = fragment.requireContext();
    StringBuilder required = new StringBuilder();
    StringBuilder optional = new StringBuilder();
    for (Step step : pending) {
      StringBuilder sb = step.required ? required : optional;
      sb.append("\n• ").append(ctx.getString(titleOf(step)));
    }
    StringBuilder msg = new StringBuilder();
    if (required.length() > 0) {
      msg.append(ctx.getString(string.Setup_overview_required)).append(required).append("\n\n");
    }
    if (optional.length() > 0) {
      msg.append(ctx.getString(string.Setup_overview_optional)).append(optional).append("\n\n");
    }
    msg.append(ctx.getString(string.Setup_overview_text));

    showDialog(
        new AlertDialog.Builder(ctx)
            .setTitle(string.Setup_overview_title)
            .setMessage(msg.toString())
            .setPositiveButton(string.Setup_begin, (d, w) -> next())
            .setNegativeButton(string.Cancel, (d, w) -> cancel()));
  }

  private void showStep(Step step, List<Step> pending) {
    Context ctx = fragment.requireContext();

    // Position of this step among the pending steps of the same kind
    int total = 0;
    int index = 0;
    for (Step s : pending) {
      if (s.required == step.required) {
        total++;
        if (s == step) {
          index = total;
        }
      }
    }
    String kind =
        ctx.getString(
            step.required ? string.Setup_kind_required_1d_2d : string.Setup_kind_optional_1d_2d,
            index,
            total);
    String title = kind + ": " + ctx.getString(titleOf(step));

    boolean blocked = isBlocked(step);
    String message = textOf(ctx, step);
    if (blocked) {
      message += "\n\n" + ctx.getString(blockedTextOf(step));
    }

    AlertDialog.Builder builder =
        new AlertDialog.Builder(ctx)
            .setTitle(title)
            .setMessage(message)
            .setPositiveButton(
                blocked ? string.Setup_open_settings : actionOf(step),
                (d, w) -> act(step, blocked));
    if (step.required) {
      builder.setNegativeButton(string.Cancel, (d, w) -> cancel());
    } else {
      builder
          .setNegativeButton(
              string.Setup_skip,
              (d, w) -> {
                handled.add(step);
                next();
              })
          .setNeutralButton(
              string.Do_not_show_again,
              (d, w) -> {
                setNeverAsk(step);
                handled.add(step);
                next();
              });
    }
    showDialog(builder);
  }

  private void showDialog(AlertDialog.Builder builder) {
    dismissDialog();
    dialog = builder.setCancelable(false).create();
    dialog.show();
  }

  private void dismissDialog() {
    if (dialog != null && dialog.isShowing()) {
      dialog.dismiss();
    }
    dialog = null;
  }

  // --- Actions ---

  @SuppressLint("BatteryLife") // personal build, not distributed through Google Play
  private void act(Step step, boolean blocked) {
    Context ctx = fragment.requireContext();
    if (!step.required) {
      // Ask an optional step only once per sequence, whatever the answer
      handled.add(step);
    }

    if (blocked) {
      settingsLauncher.launch(appSettingsIntent(ctx));
      return;
    }

    switch (step) {
      case GPS_ON:
        settingsLauncher.launch(new Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS));
        return;
      case BATTERY:
        {
          Intent intent =
              new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                  .setData(Uri.fromParts("package", ctx.getPackageName(), null));
          try {
            settingsLauncher.launch(intent);
          } catch (ActivityNotFoundException e) {
            // Some manufacturers remove this system dialog
            settingsLauncher.launch(appSettingsIntent(ctx));
          }
          return;
        }
      default:
        String[] perms = permissionsFor(step);
        SharedPreferences.Editor editor = PreferenceManager.getDefaultSharedPreferences(ctx).edit();
        for (String p : perms) {
          editor.putBoolean(PREF_ASKED_PREFIX + p, true);
        }
        editor.apply();
        permissionLauncher.launch(perms);
    }
  }

  private void onPermissionResult(Map<String, Boolean> result) {
    // Whatever the answer, show the next pending step. A denied required step is shown again,
    // now with the instructions for the app settings if Android blocks the request.
    next();
  }

  private static Intent appSettingsIntent(Context ctx) {
    return new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
        .setData(Uri.fromParts("package", ctx.getPackageName(), null));
  }

  // --- Texts ---

  private static int titleOf(Step step) {
    switch (step) {
      case LOCATION:
        return string.Setup_location_title;
      case GPS_ON:
        return string.Setup_gps_title;
      case NOTIFICATIONS:
        return string.Setup_notifications_title;
      case ACTIVITY:
        return string.Setup_activity_title;
      case BLUETOOTH:
        return string.Setup_bluetooth_title;
      default:
        return string.Setup_battery_title;
    }
  }

  private static String textOf(Context ctx, Step step) {
    switch (step) {
      case LOCATION:
        return ctx.getString(string.Setup_location_text);
      case GPS_ON:
        return ctx.getString(string.Setup_gps_text);
      case NOTIFICATIONS:
        return ctx.getString(string.Setup_notifications_text);
      case ACTIVITY:
        return ctx.getString(string.Setup_activity_text);
      case BLUETOOTH:
        return ctx.getString(string.Setup_bluetooth_text_1s, hrmName(ctx));
      default:
        return ctx.getString(string.Setup_battery_text);
    }
  }

  private static int blockedTextOf(Step step) {
    switch (step) {
      case LOCATION:
        return string.Setup_location_blocked;
      case NOTIFICATIONS:
        return string.Setup_notifications_blocked;
      case ACTIVITY:
        return string.Setup_activity_blocked;
      default:
        return string.Setup_bluetooth_blocked;
    }
  }

  private static int actionOf(Step step) {
    switch (step) {
      case GPS_ON:
      case BATTERY:
        return string.Setup_open_settings;
      default:
        return string.Setup_grant;
    }
  }
}
