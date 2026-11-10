// brightness_slider.c -- a real, draggable brightness slider for waybar, on
// brightnessctl's -e4 perceptual curve.
//
// Waybar's built-in backlight/slider could not be used for two reasons. It is
// hardcoded to a LINEAR percentage of max_brightness, which disagrees with the
// XF86MonBrightness keys (at raw 922 of 15360 the curve reads 49% and linear
// reads 6%); and its "min" is a WRITE clamp, so min:5 rewrote the backlight up
// to raw 768 within ~400ms of anything putting it below that, overruling the
// keys and making the bottom half of the range unreachable.
//
// The cffi module hands a GTK container to a shared library, so we can put a
// genuine GtkScale in it and define the mapping ourselves:
//
//     percent = 100 * (raw / max) ^ (1/EXPONENT)
//     raw     = max * (percent / 100) ^ EXPONENT
//
// which is exactly brightnessctl's -e4 arithmetic, so this slider, the keys,
// the OSD toast and the waybar icon all read the same number.
//
// Reads are free: /sys/class/backlight/<dev>/brightness is world-readable, so
// polling costs one small file read and no fork. Writes are not -- the file is
// root-owned and the user is not in the video group, so brightnessctl (which
// goes through logind) is spawned, throttled so that a drag cannot fork
// hundreds of processes.

#include <gtk/gtk.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>

#include "waybar_cffi_module.h"

const size_t wbcffi_version = 2;

#define EXPONENT 4.0
#define WRITE_THROTTLE_MS 30   // coalesce drag updates into at most one spawn per interval
#define SETTLE_MS 250          // after this much quiet, tell the other modules to refresh
#define POLL_MS 250            // pick up changes made by the keys, hypridle, anything else

typedef struct {
  GtkWidget* scale;
  char* device;
  char raw_path[512];
  double max_raw;
  double min_pct, max_pct;

  gboolean syncing;       // set while WE move the scale, so value-changed does not write back
  guint write_timer;      // pending throttled write, 0 if none
  guint settle_timer;     // pending "tell the others" nudge, 0 if none
  guint poll_timer;
  double pending_pct;
} Instance;

// ---------------------------------------------------------------- curve

static double raw_to_pct(Instance* s, double raw) {
  if (raw <= 0 || s->max_raw <= 0) return 0.0;
  return 100.0 * pow(raw / s->max_raw, 1.0 / EXPONENT);
}

static double pct_to_raw(Instance* s, double pct) {
  if (pct <= 0) return 0.0;
  return s->max_raw * pow(pct / 100.0, EXPONENT);
}

// ---------------------------------------------------------------- sysfs

static double read_file_num(const char* path, double fallback) {
  FILE* f = fopen(path, "r");
  if (!f) return fallback;
  double v = fallback;
  if (fscanf(f, "%lf", &v) != 1) v = fallback;
  fclose(f);
  return v;
}

static double current_pct(Instance* s) {
  return raw_to_pct(s, read_file_num(s->raw_path, 0.0));
}

// ---------------------------------------------------------------- writing

static void reap_child(GPid pid, gint status, gpointer data) {
  (void)status;
  (void)data;
  g_spawn_close_pid(pid);
}

static void spawn(char** argv) {
  GPid pid;
  GError* err = NULL;
  if (g_spawn_async(NULL, argv, NULL,
                    G_SPAWN_SEARCH_PATH | G_SPAWN_DO_NOT_REAP_CHILD |
                        G_SPAWN_STDOUT_TO_DEV_NULL | G_SPAWN_STDERR_TO_DEV_NULL,
                    NULL, NULL, &pid, &err)) {
    // Reap it, or every drag would leave a zombie behind. Wrapped rather than
    // casting g_spawn_close_pid to GChildWatchFunc: the signatures differ, and
    // calling through a mismatched function pointer is undefined behaviour.
    g_child_watch_add(pid, reap_child, NULL);
  } else if (err) {
    g_warning("brightness_slider: spawn failed: %s", err->message);
    g_error_free(err);
  }
}

// The icon module next to us reads through brightness.sh, which refreshes on
// RTMIN+7. Nudge it once the drag has settled rather than on every increment.
static gboolean on_settle(gpointer data) {
  Instance* s = data;
  s->settle_timer = 0;
  char* argv[] = {"pkill", "-RTMIN+7", "waybar", NULL};
  spawn(argv);
  return G_SOURCE_REMOVE;
}

static gboolean on_write(gpointer data) {
  Instance* s = data;
  s->write_timer = 0;

  // Write the raw value, not a rounded percentage: the slider is continuous and
  // quantising here would make the handle stutter under the cursor.
  double raw = pct_to_raw(s, s->pending_pct);
  if (raw < 1) raw = 1;  // never 0 -- an internal panel at 0 is a black screen
                         // with no on-screen way back, and the control you would
                         // use to recover is on that screen.
  char buf[32];
  snprintf(buf, sizeof buf, "%.0f", raw);
  char* argv[] = {"brightnessctl", "-q", "-d", s->device, "set", buf, NULL};
  spawn(argv);

  if (s->settle_timer) g_source_remove(s->settle_timer);
  s->settle_timer = g_timeout_add(SETTLE_MS, on_settle, s);
  return G_SOURCE_REMOVE;
}

// "change-value", not "value-changed". The latter fires for ANY change to the
// adjustment, including our own gtk_range_set_value() when we sync the handle to
// the hardware -- and GTK does not always emit it synchronously inside that
// call, so a boolean guard around the call does not reliably cover it. That let
// a sync turn into a write: with the keys holding the panel below this slider's
// floor, GTK clamped the handle up to the minimum, the late signal read the
// clamped value back, and the module wrote the panel brighter every poll,
// ramping it up on its own -- the exact class of bug that made waybar's own
// backlight/slider unusable.
//
// "change-value" is emitted only for user-initiated changes: drag, click,
// scroll, keyboard. Programmatic set_value() never triggers it.
static gboolean on_change_value(GtkRange* range, GtkScrollType scroll, gdouble value,
                                gpointer data) {
  (void)range;
  (void)scroll;
  Instance* s = data;
  s->pending_pct = CLAMP(value, s->min_pct, s->max_pct);
  if (!s->write_timer) s->write_timer = g_timeout_add(WRITE_THROTTLE_MS, on_write, s);
  return FALSE;  // let GTK move the handle as usual
}

// ---------------------------------------------------------------- reading back

static void sync_from_hardware(Instance* s) {
  // A pending write means the hardware has not caught up with the handle yet;
  // syncing now would drag the handle backwards under the cursor.
  if (s->write_timer || s->settle_timer) return;
  // Clamp first: the keys are allowed below this slider's floor (they work
  // blind, a slider does not), and when they are, the handle just sits at its
  // minimum. Comparing against the raw reading instead would re-set the same
  // clamped value on every poll forever.
  double want = CLAMP(current_pct(s), s->min_pct, s->max_pct);
  if (fabs(want - gtk_range_get_value(GTK_RANGE(s->scale))) < 0.5) return;
  s->syncing = TRUE;
  gtk_range_set_value(GTK_RANGE(s->scale), want);
  s->syncing = FALSE;
}

static gboolean on_poll(gpointer data) {
  sync_from_hardware(data);
  return G_SOURCE_CONTINUE;
}

// ---------------------------------------------------------------- config

// ABI 2 hands every value through as its JSON representation -- but not only
// that. Waybar's flattening also prepends any jsonc comments attached to the
// key and appends a trailing newline, so "min": 20 with a three-line comment
// above it arrives as 217 bytes of comment text ending in "20\n". The real
// value is therefore the last line that is neither blank nor a // comment.
static char* clean_value(const char* v) {
  char** lines = g_strsplit(v, "\n", -1);
  char* best = NULL;
  for (int i = 0; lines[i]; i++) {
    char* t = g_strstrip(g_strdup(lines[i]));
    if (*t && !g_str_has_prefix(t, "//")) {
      g_free(best);
      best = t;
    } else {
      g_free(t);
    }
  }
  g_strfreev(lines);
  if (!best) return g_strdup("");

  size_t n = strlen(best);
  if (n >= 2 && best[0] == '"' && best[n - 1] == '"') {  // JSON string
    char* r = g_strndup(best + 1, n - 2);
    g_free(best);
    return r;
  }
  return best;
}

// ---------------------------------------------------------------- entry points

void* wbcffi_init(const wbcffi_init_info* info, const wbcffi_config_entry* entries,
                  size_t entries_len) {
  Instance* s = g_new0(Instance, 1);
  s->device = g_strdup("intel_backlight");
  s->min_pct = 20.0;  // floor on the curve. 20% is raw 25 of 15360: dim enough
                      // to read by in the dark, but the backlight is still lit.
  s->max_pct = 100.0;

  for (size_t i = 0; i < entries_len; i++) {
    const char* k = entries[i].key;
    const char* v = entries[i].value;
    char* cv = clean_value(v);
    if (!strcmp(k, "device")) {
      g_free(s->device);
      s->device = g_strdup(cv);
    } else if (!strcmp(k, "min")) {
      s->min_pct = atof(cv);
    } else if (!strcmp(k, "max")) {
      s->max_pct = atof(cv);
    }
    g_free(cv);
  }

  char max_path[512];
  snprintf(s->raw_path, sizeof s->raw_path, "/sys/class/backlight/%s/brightness", s->device);
  snprintf(max_path, sizeof max_path, "/sys/class/backlight/%s/max_brightness", s->device);
  s->max_raw = read_file_num(max_path, 0.0);
  if (s->max_raw <= 0) {
    g_warning("brightness_slider: cannot read %s; module disabled", max_path);
    g_free(s->device);
    g_free(s);
    return NULL;
  }

  s->scale = gtk_scale_new_with_range(GTK_ORIENTATION_HORIZONTAL, s->min_pct, s->max_pct, 1.0);
  gtk_scale_set_draw_value(GTK_SCALE(s->scale), FALSE);
  gtk_widget_set_name(s->scale, "brightness-slider");
  // Scroll steps match brightness.sh's, so a wheel notch here and a key press
  // move the backlight by the same amount.
  gtk_range_set_increments(GTK_RANGE(s->scale), 5.0, 5.0);

  s->syncing = TRUE;
  gtk_range_set_value(GTK_RANGE(s->scale), current_pct(s));
  s->syncing = FALSE;

  g_signal_connect(s->scale, "change-value", G_CALLBACK(on_change_value), s);

  GtkContainer* root = info->get_root_widget(info->obj);
  gtk_container_add(root, s->scale);
  gtk_widget_show_all(GTK_WIDGET(root));

  s->poll_timer = g_timeout_add(POLL_MS, on_poll, s);
  return s;
}

void wbcffi_deinit(void* inst) {
  Instance* s = inst;
  if (!s) return;
  if (s->poll_timer) g_source_remove(s->poll_timer);
  if (s->write_timer) g_source_remove(s->write_timer);
  if (s->settle_timer) g_source_remove(s->settle_timer);
  g_free(s->device);
  g_free(s);
}

void wbcffi_update(void* inst) {
  if (inst) sync_from_hardware(inst);
}

void wbcffi_refresh(void* inst, int signal) {
  (void)signal;
  if (inst) sync_from_hardware(inst);
}
