# MagicBlox starter app for React Native

A React Native app with the MagicBlox reader already wired in. Start from
`App.tsx`.

The quickest way to run it is from the repository root:

```sh
./run.sh react-native ios       # or: ./run.sh react-native android
```

That starts the token Worker on your computer, installs what the app needs and
launches it. See [GETTING_STARTED.md](../../GETTING_STARTED.md) for what the
script does and how to do the same by hand.

This app was created with the standard React Native template
(`npx @react-native-community/cli init`). The additions are:

- `react-native-magicblox-reader` in `package.json`, installed from `..`
- `metro.config.js` watches `..` so the package can be loaded from there
- `ios/Podfile` adds the native iOS reader and `SDWebImage` with modular headers
- `android/build.gradle` reads the native Android reader from your local Maven repository
