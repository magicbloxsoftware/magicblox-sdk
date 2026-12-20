# Third-party code bundled in the Android reader

## GestureViews

- Source: https://github.com/alexvasilkov/GestureViews (Copyright Alex Vasilkov)
- License: Apache License 2.0, see `GestureViews-LICENSE.txt`
- Location: `MagicBloxReader/src/main/java/com/magicblox/magicbloxreader/gestures`
  and `MagicBloxReader/src/main/res/values/gestures_attrs.xml`

The reader previously depended on a fork of GestureViews 2.7.1
(`com.github.khattab93-magicblox:GestureViews:v2.7.1-forked`, served only by
JitPack). The library sources of that fork are now part of the reader, so that
installing the reader needs no extra Maven repository.

Changes from GestureViews 2.7.1:

- Includes the upstream commits up to "Making sure state never has NaNs. Using
  default pivot point for state animations." (as the fork did).
- `GestureControllerForPager.SCROLL_THRESHOLD` is `0f` instead of `15f`
  (the fork's one change).
- The Java package was renamed from `com.alexvasilkov.gestures` to
  `com.magicblox.magicbloxreader.gestures`, so the bundled copy cannot clash
  with an app that uses GestureViews itself. `R` now refers to the reader's
  own `R` class.
