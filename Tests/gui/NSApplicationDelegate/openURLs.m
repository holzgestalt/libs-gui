/* A URL given to the application reaches its delegate's -application:openURLs:,
   as on macOS, before the GNUstep -application:openURL:. */
#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSServicesManager.h>
#import "Testing.h"

@interface URLsDelegate : NSObject
{
@public
  NSArray *urls;
  BOOL singleCalled;
}
@end

@implementation URLsDelegate
- (void) application: (NSApplication*)app openURLs: (NSArray*)someURLs
{
  ASSIGN(urls, someURLs);
}
- (BOOL) application: (NSApplication*)app openURL: (NSURL*)url
{
  singleCalled = YES;
  return YES;
}
@end

@interface URLDelegate : NSObject
{
@public
  NSURL *url;
}
@end

@implementation URLDelegate
- (BOOL) application: (NSApplication*)app openURL: (NSURL*)aURL
{
  ASSIGN(url, aURL);
  return YES;
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSURL *url = [NSURL URLWithString: @"txmt://open?line=3"];
  URLsDelegate *many = AUTORELEASE([URLsDelegate new]);
  URLDelegate *one = AUTORELEASE([URLDelegate new]);
  BOOL result;

  START_SET("application:openURLs:")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  [NSApp setDelegate: (id)many];
  result = [[GSServicesManager manager] application: NSApp openURL: url];
  PASS(result && [many->urls isEqual: [NSArray arrayWithObject: url]],
    "the delegate's -application:openURLs: is given the URL");
  PASS(!many->singleCalled, "and comes before -application:openURL:");

  [NSApp setDelegate: (id)one];
  [[GSServicesManager manager] application: NSApp openURL: url];
  PASS_EQUAL(one->url, url, "a delegate with -application:openURL: still gets it");
  [NSApp setDelegate: nil];
  END_SET("application:openURLs:")
  [arp release];
  return 0;
}
