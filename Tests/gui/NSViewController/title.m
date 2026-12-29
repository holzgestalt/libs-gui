/* Setting a view controller's title does not load its view, as on macOS:
   TextMate's preference panes set their title in -init, before the
   properties their views bind to are set.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <AppKit/NSViewController.h>

@interface TitleViewController : NSViewController
{
@public
  int loads;
}
@end

@implementation TitleViewController
- (void) loadView
{
  loads++;
  [self setView: AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 20, 20)])];
}
@end

int
main(int argc, char **argv)
{
  START_SET("NSViewController title")

  TitleViewController *vc;

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  vc = AUTORELEASE([[TitleViewController alloc] initWithNibName: nil
                                                         bundle: nil]);
  [vc setTitle: @"Files"];
  PASS_EQUAL([vc title], @"Files", "the title is set");
  PASS(![vc isViewLoaded] && vc->loads == 0, "setting the title does not load the view");

  [vc view];
  [vc setTitle: @"Projects"];
  PASS_EQUAL([vc title], @"Projects", "the title changes once the view is loaded");
  PASS(vc->loads == 1, "the view is loaded once");

  END_SET("NSViewController title")

  return 0;
}
