#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSClipView.h>
#import <AppKit/NSView.h>

/* Lets the document scroll only up to x = 200, through the newer method. */
@interface LimitedClipView : NSClipView
@end

@implementation LimitedClipView
- (NSRect) constrainBoundsRect: (NSRect)proposedBounds
{
  NSRect rect = [super constrainBoundsRect: proposedBounds];

  if (rect.origin.x > 200)
    rect.origin.x = 200;
  return rect;
}
@end

int
main(int argc, const char **argv)
{
  START_SET("NSClipView constrain")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSClipView *clip = AUTORELEASE([[NSClipView alloc]
        initWithFrame: NSMakeRect(0, 0, 100, 100)]);
      NSView *doc = AUTORELEASE([[NSView alloc]
        initWithFrame: NSMakeRect(0, 0, 500, 500)]);
      [clip setDocumentView: doc];

      PASS(NSEqualRects([clip documentRect], NSMakeRect(0, 0, 500, 500)),
        "documentRect is the document frame");

      /* constrainScrollPoint: clamps a proposed origin to the valid scroll
         range (0..400 for a 500x500 document in a 100x100 clip view). Checked
         against AppKit. */
      PASS(NSEqualPoints([clip constrainScrollPoint: NSMakePoint(300, 300)],
                         NSMakePoint(300, 300)),
        "constrainScrollPoint: leaves an in-range point unchanged");
      PASS(NSEqualPoints([clip constrainScrollPoint: NSMakePoint(600, 600)],
                         NSMakePoint(400, 400)),
        "constrainScrollPoint: clamps a point past the maximum");
      PASS(NSEqualPoints([clip constrainScrollPoint: NSMakePoint(-50, -50)],
                         NSMakePoint(0, 0)),
        "constrainScrollPoint: clamps a negative point to zero");

      PASS(NSEqualRects([clip constrainBoundsRect: NSMakeRect(600, -50, 100, 100)],
                        NSMakeRect(400, 0, 100, 100)),
        "constrainBoundsRect: clamps the origin like constrainScrollPoint:");
      PASS(NSEqualRects([clip constrainBoundsRect: NSMakeRect(600, 600, 200, 250)],
                        NSMakeRect(300, 250, 200, 250)),
        "constrainBoundsRect: clamps for the proposed size and keeps it");

      [clip setContentInsets: NSEdgeInsetsMake(10, 20, 30, 40)];
      PASS(NSEqualPoints([clip constrainScrollPoint: NSMakePoint(-50, -50)],
                         NSMakePoint(-20, -30)),
        "content insets let the document scroll past its start");
      PASS(NSEqualPoints([clip constrainScrollPoint: NSMakePoint(600, 600)],
                         NSMakePoint(440, 410)),
        "content insets let the document scroll past its end");
      [clip setContentInsets: NSEdgeInsetsZero];

      {
        LimitedClipView *limited = AUTORELEASE([[LimitedClipView alloc]
          initWithFrame: NSMakeRect(0, 0, 100, 100)]);
        NSView *other = AUTORELEASE([[NSView alloc]
          initWithFrame: NSMakeRect(0, 0, 500, 500)]);

        [limited setDocumentView: other];
        [limited scrollToPoint: NSMakePoint(350, 350)];
        PASS(NSEqualPoints([limited bounds].origin, NSMakePoint(200, 350)),
          "scrollToPoint: goes through a subclass's constrainBoundsRect:");
      }
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSClipView constrain")
  return 0;
}
