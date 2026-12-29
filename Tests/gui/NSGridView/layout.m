/* NSGridView lays out its cells as AppKit does: a column is as wide as
   its widest view, or its width when set, a row as tall as its tallest;
   cells are placed by their placements, rows with a baseline alignment
   line up their views' first baselines, merged cells span their columns,
   and the fitting size is the grid's.  TextMate's preference panes are
   such grids: labels on the trailing side of a fixed column, controls
   next to them, and separators across.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSBox.h>
#include <AppKit/NSGridView.h>
#include <AppKit/NSView.h>

@interface SizedView : NSView
{
  NSSize _size;
  CGFloat _baseline;
}
+ (id) viewWithSize: (NSSize)size baseline: (CGFloat)baseline;
@end

@implementation SizedView
+ (id) viewWithSize: (NSSize)size baseline: (CGFloat)baseline
{
  SizedView *view = AUTORELEASE([[self alloc] initWithFrame: NSZeroRect]);

  view->_size = size;
  view->_baseline = baseline;
  return view;
}

- (NSSize) intrinsicContentSize
{
  return _size;
}

- (CGFloat) firstBaselineOffsetFromTop
{
  return _baseline;
}
@end

static CGFloat
baseline(NSView *view)
{
  return NSMinY([view frame]) + [view firstBaselineOffsetFromTop];
}

int
main(int argc, char **argv)
{
  START_SET("NSGridView layout")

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
      NSView *label = [SizedView viewWithSize: NSMakeSize(80, 17) baseline: 13];
      NSView *popUp = [SizedView viewWithSize: NSMakeSize(150, 26) baseline: 17];
      NSView *check = [SizedView viewWithSize: NSMakeSize(120, 18) baseline: 14];
      NSView *field = [SizedView viewWithSize: NSMakeSize(300, 22) baseline: 16];
      NSView *other = [SizedView viewWithSize: NSMakeSize(60, 17) baseline: 13];
      NSBox *separator = AUTORELEASE([[NSBox alloc] initWithFrame: NSZeroRect]);
      NSView *empty = [NSGridCell emptyContentView];
      NSGridView *g;
      NSSize fitting;

      [separator setBoxType: NSBoxSeparator];
      g = [NSGridView gridViewWithViews:
        [NSArray arrayWithObjects:
          [NSArray arrayWithObjects: label, popUp, nil],
          [NSArray arrayWithObjects: empty, check, nil],
          [NSArray array],
          [NSArray arrayWithObjects: other, field, nil], nil]];

      [g setRowAlignment: NSGridRowAlignmentFirstBaseline];
      [g setRowSpacing: 8];
      [g setColumnSpacing: 6];
      [[g rowAtIndex: 0] setTopPadding: 20];
      [[g rowAtIndex: 3] setBottomPadding: 20];
      [[g columnAtIndex: 0] setXPlacement: NSGridCellPlacementTrailing];
      [[g columnAtIndex: 0] setLeadingPadding: 8];
      [[g columnAtIndex: 0] setWidth: 200];
      [[g columnAtIndex: 1] setTrailingPadding: 8];

      [g mergeCellsInHorizontalRange: NSMakeRange(0, 2) verticalRange: NSMakeRange(2, 1)];
      [[g cellAtColumnIndex: 0 rowIndex: 2] setContentView: separator];
      [[g cellAtColumnIndex: 0 rowIndex: 2] setXPlacement: NSGridCellPlacementFill];
      [[g cellAtColumnIndex: 0 rowIndex: 2] setYPlacement: NSGridCellPlacementCenter];
      [[g rowAtIndex: 2] setTopPadding: 12];
      [[g rowAtIndex: 2] setBottomPadding: 12];
      [[g rowAtIndex: 2] setRowAlignment: NSGridRowAlignmentNone];

      fitting = [g fittingSize];
      // 8 + 200 + 6 + 300 + 8 wide; rows 26, 18, 1, 22 tall with paddings
      // 20 + 12 + 12 + 20 and three spacings of 8.
      PASS(fitting.width == 522, "the fitting width is the columns' (%g)", fitting.width);
      PASS(fitting.height == 26 + 18 + 1 + 22 + 64 + 24,
           "the fitting height is the rows' (%g)", fitting.height);

      [g setFrame: NSMakeRect(0, 0, fitting.width, fitting.height)];
      PASS([g isFlipped], "the grid is flipped");
      PASS(NSMaxX([label frame]) == 208 && NSWidth([label frame]) == 80,
           "a trailing label ends at its fixed column's trailing edge");
      PASS(NSMinX([popUp frame]) == 214 && NSMinX([check frame]) == 214,
           "the second column starts after the first and the spacing");
      PASS(baseline(label) == baseline(popUp) && NSMinY([popUp frame]) == 20,
           "a row lines up its first baselines below its top padding");
      PASS(NSMinY([check frame]) == 20 + 26 + 8, "the next row follows the spacing");
      PASS(NSMinX([separator frame]) == 8 && NSWidth([separator frame]) == 506
           && NSHeight([separator frame]) == 1,
           "a merged separator spans both columns");
      PASS(NSMinY([separator frame]) == 20 + 26 + 8 + 18 + 8 + 12,
           "the separator lies inside its row's paddings");
      PASS(baseline(other) == baseline(field), "the last row lines up its baselines");
      PASS([separator superview] == g && [label superview] == g
           && [empty superview] != g,
           "the grid shows its views but not the empty content view");
      PASS([g cellForView: separator] == [g cellAtColumnIndex: 0 rowIndex: 2],
           "the merged cell holds the separator");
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

  END_SET("NSGridView layout")

  return 0;
}
