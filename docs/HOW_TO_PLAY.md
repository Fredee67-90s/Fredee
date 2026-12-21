# How to play it

The project is source code, not a hosted build. There are three routes.

## 1. On a computer — works right now, 2 minutes

1. Download Godot 4.3 or newer (the standard build, not .NET):
   <https://godotengine.org/download>
   It is a single executable. There is no installer and no account.
2. Launch it, click **Import**, pick this project folder (the one with
   `project.godot`), click **Import & Edit**.
3. Press **F5**.

Controls are on screen; keyboard bindings are in
[CONTROLS.md](CONTROLS.md). Press **F1** for the animation debug overlay.

The on-screen sticks and buttons work with the mouse too, because
`pointing/emulate_touch_from_mouse` is on — so you can test the real mobile
layout without a phone.

## 2. On your phone — export an APK

In Godot: **Editor > Manage Export Templates > Download and Install**, then
**Editor > Editor Settings > Export > Android** and point it at an Android
SDK (Android Studio installs one). Then **Project > Export > Android >
Export Project**, copy the APK to your phone and install it.

The project is already configured for this: landscape orientation, GL
Compatibility renderer, nearest-neighbour filtering.

Faster alternative while iterating: install **Godot Remote Deploy** from the
editor's Android export options and use the one-click deploy button with the
phone plugged in over USB.

## 3. In a browser

`export_presets.cfg` already contains a **Web** preset with thread support
off, so the build needs no special server headers.

**Project > Export > Web > Export Project**, output to `build/web/index.html`.

A web build cannot be opened as a local file — it needs to be served:

```
cd build/web
python3 -m http.server 8080
```

then open `http://localhost:8080` (or `http://<your-computer-ip>:8080` from
your phone on the same wifi, which is the quickest way to try the touch
controls).

The export is about 35 MB, almost all of it the engine runtime. That is too
large for most paste-a-link hosts but fine for itch.io or GitHub Pages if
you ever want a shareable link.
