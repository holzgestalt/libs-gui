/* NSGridView rows of different lengths: as in AppKit, the grid has as many
   columns as its longest row, and a shorter row, such as an empty one used
   for a separator, gets empty cells for the rest.  TextMate's preferences
   build their panes so.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSArray.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSGridView.h>
#include <AppKit/NSView.h>

int
main(int argc, char **argv)
{
  START_SET("NSGridView short rows")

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
      NSView *a = AUTORELEASE([NSView new]);
      NSView *b = AUTORELEASE([NSView new]);
      NSView *c = AUTORELEASE([NSView new]);
      NSView *d = AUTORELEASE([NSView new]);
      NSGridView *g = [NSGridView gridViewWithViews:
        [NSArray arrayWithObjects: [NSArray arrayWithObjects: a, b, nil],
          [NSArray array], [NSArray arrayWithObjects: c, nil], nil]];

      PASS([g numberOfColumns] == 2 && [g numberOfRows] == 3,
           "a grid with an empty row has its rows and columns");
      PASS([[g cellAtColumnIndex: 1 rowIndex: 0] contentView] == b,
           "a full row's cells hold its views");
      PASS([g cellAtColumnIndex: 1 rowIndex: 1] != nil
           && [[g cellAtColumnIndex: 0 rowIndex: 1] contentView] == nil,
           "an empty row has empty cells");
      PASS([[g cellAtColumnIndex: 0 rowIndex: 2] contentView] == c
           && [[g cellAtColumnIndex: 1 rowIndex: 2] contentView] == nil,
           "a short row is filled with empty cells");

      g = [NSGridView gridViewWithViews:
        [NSArray arrayWithObjects: [NSArray arrayWithObjects: a, nil],
          [NSArray arrayWithObjects: b, c, d, nil], nil]];
      PASS([g numberOfColumns] == 3, "a longer later row adds columns");
      PASS([[g cellAtColumnIndex: 2 rowIndex: 1] contentView] == d
           && [[g cellAtColumnIndex: 2 rowIndex: 0] contentView] == nil,
           "the first row gets empty cells for the later row's columns");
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

  END_SET("NSGridView short rows")

  return 0;
}
