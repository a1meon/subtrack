#import <UIKit/UIKit.h>
#import <Flutter/Flutter.h>
#import <Flutter/FlutterSceneDelegate.h>
#import <sqlite3.h>

#import "BillingPaste.h"
#import "flutter_local_notifications/FlutterLocalNotificationsPlugin.h"

@interface OfflineAppDelegate : FlutterAppDelegate
@end
@implementation OfflineAppDelegate
@end

@interface OfflineSceneDelegate : FlutterSceneDelegate <FlutterStreamHandler>
@property(nonatomic,copy) FlutterEventSink signIn;
@property(nonatomic,strong) FlutterEventChannel *links;
@property(nonatomic,strong) FlutterMethodChannel *browser;
@property(nonatomic, strong) FlutterMethodChannel *storage;
@end
@implementation OfflineSceneDelegate
- (FlutterError *)onListenWithArguments:(id)arguments eventSink:(FlutterEventSink)sink {
  self.signIn = sink;
  return nil;
}
- (FlutterError *)onCancelWithArguments:(id)arguments {
  self.signIn = nil;
  return nil;
}
// Login proofs live only in a foreground request on this device. On a cold
// launch the verifier no longer exists, so no URL can start authentication.
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
  if (!self.signIn || contexts.count != 1) return;
  NSURL *url=contexts.anyObject.URL;
  if ([url.scheme isEqualToString:@"subtrack-ioslocal"] && [url.host isEqualToString:@"auth-callback"]) {
    self.signIn(url.absoluteString);
  }
}
- (void)scene:(UIScene *)scene
    willConnectToSession:(UISceneSession *)session
    options:(UISceneConnectionOptions *)options {
  if (![scene isKindOfClass:[UIWindowScene class]]) return;
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  FlutterViewController *view = [[FlutterViewController alloc]
      initWithProject:nil nibName:nil bundle:nil];
  self.storage = [FlutterMethodChannel methodChannelWithName:@"app.subtrack.localtest/storage"
                                            binaryMessenger:view.binaryMessenger];
  [self.storage setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
    if (![call.method isEqualToString:@"directory"]) {
      result(FlutterMethodNotImplemented);
      return;
    }
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"app.subtrack.localtest.wvhqxs0e"] ||
        sqlite3_libversion_number() < 3024000) {
      result([FlutterError errorWithCode:@"invalidHost" message:nil details:nil]);
      return;
    }
    NSFileManager *manager = NSFileManager.defaultManager;
    NSError *error = nil;
    NSURL *support = [manager URLForDirectory:NSApplicationSupportDirectory
                                   inDomain:NSUserDomainMask appropriateForURL:nil
                                     create:YES error:&error];
    NSURL *root = [support URLByAppendingPathComponent:@"SubTrackLocalTrial" isDirectory:YES];
    NSDictionary *attributes = @{NSFileProtectionKey:NSFileProtectionCompleteUntilFirstUserAuthentication};
    if (!root || ![manager createDirectoryAtURL:root withIntermediateDirectories:YES
                        attributes:attributes error:&error] ||
        ![root setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:&error]) {
      result([FlutterError errorWithCode:@"storage" message:nil details:nil]);
      return;
    }
    result(root.path);
  }];
  [FlutterLocalNotificationsPlugin registerWithRegistrar:[view.engine registrarForPlugin:@"FlutterLocalNotificationsPlugin"]];
  [UNUserNotificationCenter currentNotificationCenter].delegate=(id<UNUserNotificationCenterDelegate>)UIApplication.sharedApplication.delegate;
  self.links = [FlutterEventChannel eventChannelWithName:@"app.subtrack.local/email"
                                        binaryMessenger:view.binaryMessenger];
  [self.links setStreamHandler:self];
  STInstallPaste(view.binaryMessenger);
  self.browser = [FlutterMethodChannel methodChannelWithName:@"app.subtrack/deep_link"
                                             binaryMessenger:view.binaryMessenger];
  [self.browser setMethodCallHandler:^(FlutterMethodCall *call, FlutterResult result) {
    if (![call.method isEqualToString:@"openExternalUrl"] || ![call.arguments isKindOfClass:NSString.class]) {
      result(FlutterMethodNotImplemented);
      return;
    }
    NSURL *url=[NSURL URLWithString:call.arguments];
    if (![url.scheme isEqualToString:@"https"] || !url.host.length || url.user || url.password) {
      result(@NO);
      return;
    }
    [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL opened){result(@(opened));}];
  }];
  self.window.rootViewController = view;
  [super scene:scene willConnectToSession:session options:options];
  [self.window makeKeyAndVisible];
}
@end

int main(int argc, char *argv[]) {
  @autoreleasepool {
    return UIApplicationMain(argc, argv, nil, NSStringFromClass([OfflineAppDelegate class]));
  }
}
