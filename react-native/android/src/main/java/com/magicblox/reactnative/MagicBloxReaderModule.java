package com.magicblox.reactnative;

import android.app.Activity;
import android.content.res.Configuration;

import com.magicblox.magicbloxreader.MagicBloxReader;
import com.magicblox.magicbloxreader.MagicBloxReaderConfig;
import com.magicblox.magicbloxreader.MagicBloxReaderFactory;
import com.magicblox.magicbloxreader.utils.OnPageChangeListener;
import com.facebook.react.bridge.Arguments;
import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.bridge.ReadableMap;
import com.facebook.react.bridge.ReadableMapKeySetIterator;
import com.facebook.react.bridge.ReadableType;
import com.facebook.react.bridge.WritableMap;

/**
 * The module React Native loads under the name "MagicBloxReader". It opens the
 * native reader and forwards its events to JavaScript.
 *
 * NativeMagicBloxReaderSpec is generated at build time from
 * src/NativeMagicBloxReader.ts.
 */
public class MagicBloxReaderModule extends NativeMagicBloxReaderSpec {

  private MagicBloxReader reader;

  public MagicBloxReaderModule(ReactApplicationContext reactContext) {
    super(reactContext);
  }

  @Override
  public void open(double bookId, ReadableMap options) {
    final Activity activity = getReactApplicationContext().getCurrentActivity();
    if (activity == null) {
      return;
    }

    final MagicBloxReaderConfig.Builder builder = new MagicBloxReaderConfig.Builder();

    String accessToken = stringOption(options, "accessToken");
    String workerUrl = stringOption(options, "workerUrl");
    String workerToken = stringOption(options, "workerToken");
    if (workerUrl != null && !workerUrl.isEmpty()) {
      builder.withWorkerUrl(workerUrl);
      if (workerToken != null && !workerToken.isEmpty()) {
        builder.withWorkerToken(workerToken);
      }
      if (hasOption(options, "tokenRequestHeaders", ReadableType.Map)) {
        ReadableMap headers = options.getMap("tokenRequestHeaders");
        ReadableMapKeySetIterator keys = headers.keySetIterator();
        while (keys.hasNextKey()) {
          String name = keys.nextKey();
          if (headers.getType(name) == ReadableType.String) {
            builder.withTokenRequestHeader(name, headers.getString(name));
          }
        }
      }
    } else if (accessToken != null && !accessToken.isEmpty()) {
      builder.withAccessToken(accessToken);
    } else {
      return;
    }

    builder.withDevMode(booleanOption(options, "devMode"));
    builder.withReversedOrder(booleanOption(options, "startOnLastPage"));

    String orientation = stringOption(options, "orientation");
    if ("landscape".equals(orientation)) {
      builder.withOrientation(Configuration.ORIENTATION_LANDSCAPE);
    } else if ("portrait".equals(orientation)) {
      builder.withOrientation(Configuration.ORIENTATION_PORTRAIT);
    }

    final MagicBloxReaderConfig config = builder.build();
    final int nid = (int) bookId;

    activity.runOnUiThread(new Runnable() {
      @Override
      public void run() {
        MagicBloxReader newReader = new MagicBloxReaderFactory(activity).getClient(config);
        newReader.setOnPageChangeListener(new OnPageChangeListener() {
          @Override
          public void onPageDisplayed(int index) {
            WritableMap event = Arguments.createMap();
            event.putInt("page", index);
            emitOnPageDisplayed(event);
          }

          @Override
          public void onBookClosed() {
            emitOnBookClosed();
          }
        });
        reader = newReader;
        newReader.show(nid);
      }
    });
  }

  @Override
  public void goToNextPage() {
    turnPage(true);
  }

  @Override
  public void goToPreviousPage() {
    turnPage(false);
  }

  private void turnPage(final boolean forward) {
    final Activity activity = getReactApplicationContext().getCurrentActivity();
    if (activity == null) {
      return;
    }
    activity.runOnUiThread(new Runnable() {
      @Override
      public void run() {
        MagicBloxReader current = reader;
        if (current == null) {
          return;
        }
        try {
          if (forward) {
            current.goNext();
          } else {
            current.goPrev();
          }
        } catch (Exception ignored) {
          // The native reader throws when no book is open; nothing to turn then.
        }
      }
    });
  }

  private static boolean hasOption(ReadableMap options, String key, ReadableType type) {
    return options.hasKey(key) && options.getType(key) == type;
  }

  private static String stringOption(ReadableMap options, String key) {
    return hasOption(options, key, ReadableType.String) ? options.getString(key) : null;
  }

  private static boolean booleanOption(ReadableMap options, String key) {
    return hasOption(options, key, ReadableType.Boolean) && options.getBoolean(key);
  }
}
