/* A titlebar accessory keeps its height and gets the width of the window, which
   grows so that the content view keeps its size. Its constraints lay out its
   subviews, and give it its fitting size. */
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSLayoutConstraint.h>
#include <AppKit/NSTitlebarAccessoryViewController.h>
#include <AppKit/NSView.h>
#include <AppKit/NSWindow.h>

static NSTitlebarAccessoryViewController *
accessory(CGFloat width, CGFloat height)
{
  NSTitlebarAccessoryViewController *c;

  c = AUTORELEASE([[NSTitlebarAccessoryViewController alloc] init]);
  [c setView: AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, width, height)])];
  return c;
}

int
main(int argc, char **argv)
{
  START_SET("NSWindow titlebar accessories")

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

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(100, 100, 300, 200)
                  styleMask: NSTitledWindowMask
                    backing: NSBackingStoreBuffered
                      defer: YES]);
      NSTitlebarAccessoryViewController *bottom = accessory(50, 30);
      NSTitlebarAccessoryViewController *right = accessory(40, 20);
      CGFloat height = NSHeight([w frame]);
      NSSize content = [[w contentView] frame].size;

      [w addTitlebarAccessoryViewController: bottom];
      PASS(NSHeight([w frame]) == height + 30, "the window makes room");
      PASS(NSEqualSizes([[w contentView] frame].size, content),
        "the content view keeps its size");
      PASS(NSEqualSizes([[bottom view] frame].size, NSMakeSize(300, 30)),
        "the view gets the width of the window");

      [right setLayoutAttribute: NSLayoutAttributeRight];
      [w addTitlebarAccessoryViewController: right];
      PASS(NSHeight([w frame]) == height + 50, "there is a row for the sides");
      PASS(NSMaxX([[right view] frame]) == 300
        && NSWidth([[right view] frame]) == 40,
        "a view at the right keeps its width");

      [[bottom view] setFrameSize: NSMakeSize(300, 45)];
      PASS(NSHeight([w frame]) == height + 65, "the window follows the view");

      [bottom setHidden: YES];
      PASS(NSHeight([w frame]) == height + 20, "a hidden view takes no space");

      [right removeFromParentViewController];
      PASS([[w titlebarAccessoryViewControllers] count] == 1,
        "a controller can remove itself");
      [w removeTitlebarAccessoryViewControllerAtIndex: 0];
      PASS(NSHeight([w frame]) == height, "the window gets its height back");
      PASS([[bottom view] superview] == nil, "the view is removed");

      /* As TextMate's choosers lay out their search fields. */
      NSView *bar = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
      NSView *field = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
      NSDictionary *views = [NSDictionary dictionaryWithObject: field forKey: @"field"];
      [field setTranslatesAutoresizingMaskIntoConstraints: NO];
      [bar addSubview: field];
      [bar addConstraints: [NSLayoutConstraint constraintsWithVisualFormat:
        @"H:|-(8)-[field]-(8)-|" options: 0 metrics: nil views: views]];
      [bar addConstraints: [NSLayoutConstraint constraintsWithVisualFormat:
        @"V:|-(4)-[field(==22)]-(6)-|" options: 0 metrics: nil views: views]];
      PASS([bar fittingSize].height == 32, "the fitting size follows the constraints");
      [bar setFrameSize: [bar fittingSize]];
      NSTitlebarAccessoryViewController *search;
      search = AUTORELEASE([[NSTitlebarAccessoryViewController alloc] init]);
      [search setView: bar];
      [w addTitlebarAccessoryViewController: search];
      PASS(NSEqualRects([field frame], NSMakeRect(8, 6, 284, 22)),
        "the constraints lay out the accessory's subviews");
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
        SKIP("No display available")
      else
        [localException raise];
    }
  NS_ENDHANDLER

  END_SET("NSWindow titlebar accessories")

  return 0;
}
