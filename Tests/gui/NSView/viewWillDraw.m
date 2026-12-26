/* A view marked as needing display gets -viewWillDraw before the window
   next displays, and so does every view above it, superviews first.  Each
   gets it even when its superview overrides -viewWillDraw without calling
   super, as in Cocoa.  What a view marks during -viewWillDraw, or while it
   draws, draws in this round and earns it no second -viewWillDraw; a view
   that marks itself there would otherwise keep the window redrawing.
   Displaying needs the backend, so the set is skipped without one.
*/
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSDate.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSRunLoop.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <AppKit/NSWindow.h>

static NSMutableArray *calls;

@interface Marked : NSView
{
@public
  BOOL marksItself;     /* Marks itself as needing display in -viewWillDraw. */
  BOOL marksWhenDrawn;  /* Marks itself as needing display in -drawRect:. */
  BOOL callsSuper;
  int draws;
}
@end

@implementation Marked
- (void) viewWillDraw
{
  [calls addObject: self];
  if (marksItself)
    {
      [self setNeedsDisplay: YES];
    }
  if (callsSuper)
    {
      [super viewWillDraw];
    }
}
- (void) drawRect: (NSRect)rect
{
  draws++;
  if (marksWhenDrawn)
    {
      [self setNeedsDisplay: YES];
    }
}
@end

/* Runs the run loop briefly: the window's autodisplay sends -viewWillDraw
   and displays. */
static void
spin(void)
{
  NSDate *until = [NSDate dateWithTimeIntervalSinceNow: 0.2];

  while ([until timeIntervalSinceNow] > 0)
    {
      [[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode
                               beforeDate: until];
    }
}

int
main(int argc, char **argv)
{
  NSWindow *window;
  Marked *outer;
  Marked *inner;
  Marked *other;

  START_SET("NSView viewWillDraw")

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
      calls = [NSMutableArray new];
      window = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 200, 200)
                  styleMask: NSWindowStyleMaskBorderless
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      outer = AUTORELEASE([[Marked alloc]
        initWithFrame: NSMakeRect(10, 10, 150, 150)]);
      inner = AUTORELEASE([[Marked alloc]
        initWithFrame: NSMakeRect(10, 10, 50, 50)]);
      other = AUTORELEASE([[Marked alloc]
        initWithFrame: NSMakeRect(70, 70, 50, 50)]);
      [[window contentView] addSubview: outer];
      [outer addSubview: inner];
      [outer addSubview: other];
      [window orderFront: nil];
      spin();

      [calls removeAllObjects];
      [inner setNeedsDisplay: YES];
      spin();
      PASS([calls count] == 2 && [calls objectAtIndex: 0] == outer
           && [calls objectAtIndex: 1] == inner,
           "the marked view and its superview get -viewWillDraw, "
           "superview first");
      PASS(![calls containsObject: other],
           "a sibling that is not marked does not");

      [calls removeAllObjects];
      spin();
      PASS([calls count] == 0, "nothing gets it again without a mark");

      [calls removeAllObjects];
      outer->callsSuper = YES;
      [inner setNeedsDisplay: YES];
      spin();
      PASS([calls count] == 2, "calling super sends it to nobody twice");
      outer->callsSuper = NO;

      [calls removeAllObjects];
      inner->marksItself = YES;
      inner->draws = 0;
      [inner setNeedsDisplay: YES];
      spin();
      PASS([calls count] == 2 && inner->draws >= 1,
           "a view that marks itself in -viewWillDraw draws "
           "and gets it once");
      inner->marksItself = NO;

      [calls removeAllObjects];
      inner->marksWhenDrawn = YES;
      [inner setNeedsDisplay: YES];
      spin();
      spin();
      PASS([calls count] == 2,
           "a view that marks itself while it draws gets it once");
      inner->marksWhenDrawn = NO;

      [calls removeAllObjects];
      [inner setHidden: YES];
      [calls removeAllObjects];
      [inner setNeedsDisplay: YES];
      spin();
      PASS(![calls containsObject: inner], "a hidden view does not get it");
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
      [localException raise];
    }
  NS_ENDHANDLER

  END_SET("NSView viewWillDraw")

  return 0;
}
