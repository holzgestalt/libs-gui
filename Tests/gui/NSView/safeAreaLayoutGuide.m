/* -[NSView safeAreaLayoutGuide] is one of the view's layout guides, with
   the safe area as its frame, and views can be constrained to it.  The
   expected values are those of macOS.  Laying out needs a window and so
   the backend, so that part is guarded.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSLayoutAnchor.h>
#include <AppKit/NSLayoutConstraint.h>
#include <AppKit/NSLayoutGuide.h>
#include <AppKit/NSView.h>
#include <AppKit/NSWindow.h>

int
main(int argc, char **argv)
{
  START_SET("NSView safeAreaLayoutGuide")

  NSView	*view;
  NSLayoutGuide	*guide;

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

  view = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 80)]);
  guide = [view safeAreaLayoutGuide];
  PASS(guide != nil && guide == [view safeAreaLayoutGuide],
    "a view has one safe area layout guide");
  PASS([guide owningView] == view, "the view owns it");
  PASS_EQUAL([guide identifier], @"NSViewSafeAreaLayoutGuide",
    "it has AppKit's identifier");
  PASS([[view layoutGuides] containsObject: guide],
    "it is one of the view's layout guides");
  [view layoutSubtreeIfNeeded];
  PASS(NSEqualRects([guide frame], NSMakeRect(0, 0, 100, 80)),
    "without insets its frame is the bounds");

  [view setAdditionalSafeAreaInsets: NSEdgeInsetsMake(10, 5, 3, 2)];
  [view layoutSubtreeIfNeeded];
  PASS(NSEqualRects([guide frame], [view safeAreaRect])
    && NSEqualRects([guide frame], NSMakeRect(5, 3, 93, 67)),
    "its frame is the safe area");

  NS_DURING
    {
      NSWindow	*window;
      NSView	*content;
      NSView	*sub;
      NSView	*centered;

      window = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 200, 150)
                  styleMask: NSTitledWindowMask
                    backing: NSBackingStoreBuffered
                      defer: YES]);
      [window setReleasedWhenClosed: NO];
      content = [window contentView];
      [content setAdditionalSafeAreaInsets: NSEdgeInsetsMake(20, 10, 0, 0)];
      guide = [content safeAreaLayoutGuide];

      sub = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
      [sub setTranslatesAutoresizingMaskIntoConstraints: NO];
      [content addSubview: sub];
      [NSLayoutConstraint activateConstraints: [NSArray arrayWithObjects:
        [[sub topAnchor] constraintEqualToAnchor: [guide topAnchor]
                                        constant: 4],
        [[sub leadingAnchor] constraintEqualToAnchor: [guide leadingAnchor]],
        [[sub trailingAnchor] constraintEqualToAnchor: [guide trailingAnchor]],
        [[sub heightAnchor] constraintEqualToConstant: 30],
        nil]];

      centered = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
      [centered setTranslatesAutoresizingMaskIntoConstraints: NO];
      [content addSubview: centered];
      [NSLayoutConstraint activateConstraints: [NSArray arrayWithObjects:
        [[centered centerXAnchor] constraintEqualToAnchor:
          [guide centerXAnchor]],
        [[centered centerYAnchor] constraintEqualToAnchor:
          [guide centerYAnchor]],
        [[centered widthAnchor] constraintEqualToAnchor:
          [guide widthAnchor] multiplier: 0.5],
        [[centered heightAnchor] constraintEqualToAnchor:
          [guide heightAnchor] multiplier: 0.5],
        nil]];

      [content layoutSubtreeIfNeeded];
      PASS(NSEqualRects([sub frame], NSMakeRect(10, 96, 190, 30)),
        "a view is laid out against the guide's edges");
      PASS(NSEqualRects([centered frame], NSMakeRect(57.5, 32.5, 95, 65)),
        "and against its center and size");
      [window close];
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

  END_SET("NSView safeAreaLayoutGuide")

  return 0;
}
