// The module React Native loads under the name "MagicBloxReader". It only
// forwards calls to MagicBloxReaderBridge (Swift) and events back to JavaScript.

#import <MagicBloxReaderSpec/MagicBloxReaderSpec.h>

// The Swift classes of this pod.
#if __has_include(<MagicBloxReaderRN/MagicBloxReaderRN-Swift.h>)
#import <MagicBloxReaderRN/MagicBloxReaderRN-Swift.h>
#else
#import "MagicBloxReaderRN-Swift.h"
#endif

@interface RCTMagicBloxReader : NativeMagicBloxReaderSpecBase <NativeMagicBloxReaderSpec>
@end

@implementation RCTMagicBloxReader {
  MagicBloxReaderBridge *_reader;
}

+ (NSString *)moduleName
{
  return @"MagicBloxReader";
}

- (instancetype)init
{
  if (self = [super init]) {
    _reader = [MagicBloxReaderBridge new];

    __weak RCTMagicBloxReader *weakSelf = self;
    _reader.pageDisplayedHandler = ^(NSInteger page) {
      [weakSelf emitOnPageDisplayed:@{@"page" : @(page)}];
    };
    _reader.bookClosedHandler = ^{
      [weakSelf emitOnBookClosed];
    };
  }
  return self;
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeMagicBloxReaderSpecJSI>(params);
}

- (void)open:(NSInteger)bookId options:(NSDictionary *)options
{
  [_reader openBook:bookId options:options];
}

- (void)goToNextPage
{
  [_reader goToNextPage];
}

- (void)goToPreviousPage
{
  [_reader goToPreviousPage];
}

@end
