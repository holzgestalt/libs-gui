/* A view controller without a nib name loads the nib named after its class, as
   on macOS 10.10 and later.  Without such a nib it has no view.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSBundle.h>
#include <Foundation/NSFileManager.h>
#include <Foundation/NSPathUtilities.h>
#include <Foundation/NSProcessInfo.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <AppKit/NSViewController.h>

@interface ClassNibController : NSViewController
@end
@implementation ClassNibController
@end

@interface NoNibController : NSViewController
@end
@implementation NoNibController
@end

static NSString *xib = @"<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  @"<document type=\"com.apple.InterfaceBuilder3.Cocoa.XIB\" version=\"3.0\""
  @" toolsVersion=\"21225\" targetRuntime=\"MacOSX.Cocoa\">\n"
  @"<objects>\n"
  @"<customObject id=\"-2\" userLabel=\"File's Owner\""
  @" customClass=\"ClassNibController\"><connections>"
  @"<outlet property=\"view\" destination=\"c1\" id=\"o1\"/>"
  @"</connections></customObject>\n"
  @"<customObject id=\"-1\" userLabel=\"First Responder\""
  @" customClass=\"FirstResponder\"/>\n"
  @"<customObject id=\"-3\" userLabel=\"Application\""
  @" customClass=\"NSObject\"/>\n"
  @"<customView id=\"c1\"><rect key=\"frame\" x=\"0.0\" y=\"0.0\""
  @" width=\"120\" height=\"22\"/></customView>\n"
  @"</objects></document>\n";

int
main(int argc, char **argv)
{
  NSFileManager *manager;
  NSString *folder;

  START_SET("NSViewController nib named after the class")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  manager = [NSFileManager defaultManager];
  folder = [[NSTemporaryDirectory() stringByAppendingPathComponent:
    [[NSProcessInfo processInfo] globallyUniqueString]]
    stringByAppendingPathExtension: @"bundle"];
  [manager createDirectoryAtPath: [folder stringByAppendingPathComponent:
                                    @"Resources"]
     withIntermediateDirectories: YES
                      attributes: nil
                           error: NULL];
  [xib writeToFile: [folder stringByAppendingPathComponent:
                      @"Resources/ClassNibController.xib"]
        atomically: YES
          encoding: NSUTF8StringEncoding
             error: NULL];

  {
    NSBundle *bundle = [NSBundle bundleWithPath: folder];
    NSViewController *named = AUTORELEASE([[ClassNibController alloc]
      initWithNibName: nil bundle: bundle]);
    NSViewController *without = AUTORELEASE([[NoNibController alloc]
      initWithNibName: nil bundle: bundle]);

    PASS([named view] != nil, "the nib named after the class is loaded");
    PASS([[named view] frame].size.width == 120.0, "it is the view of that nib");
    PASS([named nibName] == nil, "the nib name stays nil");
    PASS([without view] == nil, "there is no view without such a nib");
  }

  [manager removeItemAtPath: folder error: NULL];
  END_SET("NSViewController nib named after the class")

  return 0;
}
