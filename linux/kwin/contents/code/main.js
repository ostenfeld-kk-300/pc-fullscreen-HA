let last = null;

function update() {
  const w = workspace.activeWindow;
  const on = !!(w && w.fullScreen);
  if (on === last) return;
  last = on;
  callDBus("org.freedesktop.systemd1", "/org/freedesktop/systemd1",
           "org.freedesktop.systemd1.Manager",
           on ? "StartUnit" : "StopUnit",
           "tv-fullscreen.target", "replace");
}

function watch(w) { w.fullScreenChanged.connect(update); }

workspace.windowList().forEach(watch);
workspace.windowAdded.connect(watch);
workspace.windowActivated.connect(update);
update();
