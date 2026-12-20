package com.magicblox.reactnative;

import com.facebook.react.BaseReactPackage;
import com.facebook.react.bridge.NativeModule;
import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.module.model.ReactModuleInfo;
import com.facebook.react.module.model.ReactModuleInfoProvider;

import java.util.HashMap;
import java.util.Map;

/** Registers MagicBloxReaderModule with React Native. Found by autolinking. */
public class MagicBloxReaderPackage extends BaseReactPackage {

  @Override
  public NativeModule getModule(String name, ReactApplicationContext reactContext) {
    if (MagicBloxReaderModule.NAME.equals(name)) {
      return new MagicBloxReaderModule(reactContext);
    }
    return null;
  }

  @Override
  public ReactModuleInfoProvider getReactModuleInfoProvider() {
    return new ReactModuleInfoProvider() {
      @Override
      public Map<String, ReactModuleInfo> getReactModuleInfos() {
        Map<String, ReactModuleInfo> infos = new HashMap<>();
        infos.put(
            MagicBloxReaderModule.NAME,
            new ReactModuleInfo(
                MagicBloxReaderModule.NAME,
                MagicBloxReaderModule.class.getName(),
                false, // canOverrideExistingModule
                false, // needsEagerInit
                false, // isCxxModule
                true)); // isTurboModule
        return infos;
      }
    };
  }
}
