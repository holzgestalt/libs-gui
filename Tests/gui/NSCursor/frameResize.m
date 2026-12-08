/* The macOS 15 resize and zoom cursors, as on AppKit: each is cached, an
   edge or corner moving inward gives the cursor of the opposite one moving
   outward, the column and row cursors are the resize cursors, and no
   directions still give a cursor.  Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSCursor.h>

int main(int argc, const char **argv)
{
  START_SET("NSCursor frameResize")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSCursorFrameResizePosition positions[] = {
    NSCursorFrameResizePositionRight, NSCursorFrameResizePositionTopRight,
    NSCursorFrameResizePositionTop, NSCursorFrameResizePositionTopLeft
  };
  NSCursor *topLeft = [NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionTopLeft
    inDirections: NSCursorFrameResizeDirectionsAll];
  BOOL all = YES;
  int i;

  for (i = 0; i < 4; i++)
    {
      if ([NSCursor frameResizeCursorFromPosition: positions[i]
	inDirections: NSCursorFrameResizeDirectionsAll] == nil)
	all = NO;
    }
  PASS(all, "every position has a cursor");
  PASS(topLeft == [NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionTopLeft
    inDirections: NSCursorFrameResizeDirectionsAll],
    "the cursor is cached");
  PASS(topLeft == [NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionBottomRight
    inDirections: NSCursorFrameResizeDirectionsAll],
    "opposite corners share the two-way cursor");
  PASS([NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionTopLeft
    inDirections: NSCursorFrameResizeDirectionsInward]
    == [NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionBottomRight
    inDirections: NSCursorFrameResizeDirectionsOutward],
    "inward is outward from the opposite corner");
  PASS([NSCursor columnResizeCursorInDirections: NSHorizontalDirectionsAll]
    == [NSCursor columnResizeCursor]
    && [NSCursor rowResizeCursorInDirections: NSVerticalDirectionsAll]
    == [NSCursor rowResizeCursor],
    "all directions give the column and row resize cursors");
  PASS([NSCursor columnResizeCursorInDirections: NSHorizontalDirectionsLeft]
    == [NSCursor resizeLeftCursor],
    "one direction gives the resize cursor for it");
  PASS([NSCursor frameResizeCursorFromPosition:
    NSCursorFrameResizePositionTop inDirections: 0] != nil,
    "no directions still give a cursor");
  PASS([NSCursor zoomInCursor] != nil && [NSCursor zoomOutCursor] != nil
    && [NSCursor zoomInCursor] == [NSCursor zoomInCursor],
    "there are zoom cursors");

  END_SET("NSCursor frameResize")
  return 0;
}
