// Tells React Native's autolinking where the Android package class is.
module.exports = {
  dependency: {
    platforms: {
      android: {
        packageImportPath: 'import com.magicblox.reactnative.MagicBloxReaderPackage;',
        packageInstance: 'new MagicBloxReaderPackage()',
      },
    },
  },
};
