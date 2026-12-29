#import <Cocoa/Cocoa.h>
#import "../local_ios/BillingPaste.h"

// This target shares its prebuilt native Runner with older builds. Install
// only inside the persistent app, on AppKit's thread, after Flutter starts.
__attribute__((visibility("default"))) void STConfigureWindow(void) {
  dispatch_async(dispatch_get_main_queue(), ^{
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"app.subtrack.maclocal"]) return;
    for (NSWindow *window in NSApp.windows) {
      if (![window.contentViewController isKindOfClass:FlutterViewController.class]) continue;
      window.titleVisibility = NSWindowTitleHidden;
      window.titlebarAppearsTransparent = YES;
      window.styleMask |= NSWindowStyleMaskFullSizeContentView;
      if (@available(macOS 11.0, *)) window.titlebarSeparatorStyle = NSTitlebarSeparatorStyleNone;
      window.movableByWindowBackground = YES;
      FlutterViewController *controller = (FlutterViewController *)window.contentViewController;
      STInstallPaste(controller.engine.binaryMessenger);
      break;
    }
  });
}
