/* The safe area of NSView: -safeAreaInsets, -additionalSafeAreaInsets and
   -safeAreaRect.  The expected values are those of macOS.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>

@interface FlippedSafeAreaView : NSView
@end

@implementation FlippedSafeAreaView
- (BOOL) isFlipped
{
  return YES;
}
@end

static BOOL
sameInsets(NSEdgeInsets a, CGFloat top, CGFloat left,
  CGFloat bottom, CGFloat right)
{
  return a.top == top && a.left == left
    && a.bottom == bottom && a.right == right;
}

int
main(int argc, char **argv)
{
  START_SET("NSView safe area")

  NSView	*parent;
  NSView	*child;
  NSView	*flipped;
  NSView	*outside;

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

  parent = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  PASS(sameInsets([parent safeAreaInsets], 0, 0, 0, 0),
    "a view without a window or superview has no insets");
  PASS(NSEqualRects([parent safeAreaRect], NSMakeRect(0, 0, 100, 100)),
    "its safe area is its bounds");

  [parent setAdditionalSafeAreaInsets: NSEdgeInsetsMake(10, 5, 0, 0)];
  PASS(sameInsets([parent additionalSafeAreaInsets], 10, 5, 0, 0),
    "keeps the additional insets");
  PASS(sameInsets([parent safeAreaInsets], 10, 5, 0, 0),
    "the additional insets are part of the insets");
  PASS(NSEqualRects([parent safeAreaRect], NSMakeRect(5, 0, 95, 90)),
    "the top inset is at the top of an unflipped view");

  child = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 50, 95)]);
  [parent addSubview: child];
  PASS(sameInsets([child safeAreaInsets], 5, 5, 0, 0),
    "a subview gets the part of its superview's safe area it overlaps");
  PASS(NSEqualRects([child safeAreaRect], NSMakeRect(5, 0, 45, 90)),
    "the subview's safe area");

  [child setAdditionalSafeAreaInsets: NSEdgeInsetsMake(1, 2, 3, 4)];
  PASS(sameInsets([child safeAreaInsets], 6, 7, 3, 4),
    "a subview's own insets are added to those it gets");

  flipped = AUTORELEASE([[FlippedSafeAreaView alloc]
    initWithFrame: NSMakeRect(0, 0, 50, 95)]);
  [parent addSubview: flipped];
  PASS(sameInsets([flipped safeAreaInsets], 5, 5, 0, 0),
    "a flipped subview has the same insets");
  PASS(NSEqualRects([flipped safeAreaRect], NSMakeRect(5, 5, 45, 90)),
    "the top inset is at the top of a flipped view");

  outside = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 92, 4, 8)]);
  [parent addSubview: outside];
  PASS(sameInsets([outside safeAreaInsets], 10, 5, 0, 0),
    "a subview gets its superview's insets where it reaches its edges");
  PASS(NSEqualRects([outside safeAreaRect], NSMakeRect(4.5, -1, 0, 0)),
    "when the insets overlap, the safe area is empty, in their middle");

  outside = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(60, 0, 50, 50)]);
  [parent addSubview: outside];
  PASS(sameInsets([outside safeAreaInsets], 0, 0, 0, 0),
    "a subview away from the insets doesn't get them");

  outside = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(-20, -20, 30, 130)]);
  [parent addSubview: outside];
  PASS(sameInsets([outside safeAreaInsets], 10, 5, 0, 0),
    "an edge outside the superview gets the superview's inset");

  END_SET("NSView safe area")

  return 0;
}
