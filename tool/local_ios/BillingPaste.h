// Shared, explicit paste action. No pasteboard polling, screenshot capture,
// browser storage, analytics or network. OCR runs on the device.
#import <TargetConditionals.h>
#import <Vision/Vision.h>
#if TARGET_OS_OSX
#import <FlutterMacOS/FlutterMacOS.h>
#else
#import <Flutter/Flutter.h>
#endif

static void STRecognizeBill(CGImageRef image, FlutterResult result) {
  if (!image || CGImageGetWidth(image) * CGImageGetHeight(image) > 18000000) {
    result(nil);
    return;
  }
  CGImageRetain(image);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
    @autoreleasepool {
      VNRecognizeTextRequest *recognize = [[VNRecognizeTextRequest alloc] init];
      recognize.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
      recognize.recognitionLanguages = @[@"zh-Hans", @"en-US"];
      recognize.usesLanguageCorrection = NO;
      VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCGImage:image options:@{}];
      NSMutableArray<NSString *> *lines = [NSMutableArray array];
      if ([handler performRequests:@[recognize] error:nil]) {
        for (VNRecognizedTextObservation *observation in recognize.results) {
          VNRecognizedText *best = [observation topCandidates:1].firstObject;
          if (best.string.length && best.confidence >= 0.50) [lines addObject:best.string];
        }
      }
      CGImageRelease(image);
      NSString *text = [lines componentsJoinedByString:@"\n"];
      dispatch_async(dispatch_get_main_queue(), ^{ result(text.length <= 12000 ? text : nil); });
    }
  });
}

static void STInstallPaste(id<FlutterBinaryMessenger> messenger) {
  FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:@"app.subtrack.local/billing"
                                                              binaryMessenger:messenger];
  [channel setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
    if (![call.method isEqualToString:@"pasteBill"]) { result(FlutterMethodNotImplemented); return; }
#if TARGET_OS_OSX
    NSPasteboard *board = NSPasteboard.generalPasteboard;
    NSString *text = [board stringForType:NSPasteboardTypeString];
#else
    UIPasteboard *board = UIPasteboard.generalPasteboard;
    NSString *text = board.hasStrings ? board.string : nil;
#endif
    if (text.length) { result(text.length <= 12000 ? text : nil); return; }
#if TARGET_OS_OSX
    NSData *data = [board dataForType:NSPasteboardTypePNG] ?: [board dataForType:NSPasteboardTypeTIFF];
    NSImage *img = (data.length && data.length <= 64000000) ? [[NSImage alloc] initWithData:data] : nil;
    CGImageRef image = [img CGImageForProposedRect:NULL context:nil hints:nil];
#else
    UIImage *img = board.hasImages ? board.image : nil;
    CGImageRef image = img.CGImage;
#endif
    STRecognizeBill(image, result);
  }];
}
