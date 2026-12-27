#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSView.h>

/* Records how the view is asked to redraw. */
@interface InvalidationRecorder : NSView
{
@public
  int needsDisplayCount;
  NSRect invalidRect;
}
@end

@implementation InvalidationRecorder
- (void) setNeedsDisplay: (BOOL)flag
{
  needsDisplayCount++;
  [super setNeedsDisplay: flag];
}
- (void) setNeedsDisplayInRect: (NSRect)rect
{
  invalidRect = NSUnionRect(invalidRect, rect);
  [super setNeedsDisplayInRect: rect];
}
@end

int
main(int argc, char **argv)
{
  InvalidationRecorder *parent;
  NSView *child;

  START_SET("NSView hiding invalidates the area it covered")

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

  parent = AUTORELEASE([[InvalidationRecorder alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  child = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(10, 20, 30, 40)]);
  [parent addSubview: child];
  parent->needsDisplayCount = 0;
  parent->invalidRect = NSZeroRect;

  /* AppKit marks the hidden view's frame in its superview without sending
     -setNeedsDisplay: to the superview: an override of it, such as a
     collection view updating all its items there, would otherwise run once
     for each subview hidden. */
  [child setHidden: YES];
  PASS(parent->needsDisplayCount == 0,
    "hiding a subview does not send -setNeedsDisplay: to its superview");
  PASS(NSContainsRect(parent->invalidRect, [child frame]),
    "hiding a subview marks its frame in the superview for redrawing");

  END_SET("NSView hiding invalidates the area it covered")

  return 0;
}
