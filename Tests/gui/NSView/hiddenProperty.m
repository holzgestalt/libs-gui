/* NSView's hidden and hiddenOrHasHiddenAncestor are properties, as on
   macOS, so they can be read with dot syntax.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>

int
main(int argc, char **argv)
{
  START_SET("NSView hidden property")

  NSView	*parent;
  NSView	*child;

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
  child = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  [parent addSubview: child];

  PASS(parent.hidden == NO, "a view isn't hidden at first");
  parent.hidden = YES;
  PASS(parent.hidden == YES && [parent isHidden],
    "hidden can be set and read with dot syntax");
  PASS(child.hidden == NO && child.hiddenOrHasHiddenAncestor == YES,
    "a subview of a hidden view has a hidden ancestor");
  parent.hidden = NO;
  PASS(child.hiddenOrHasHiddenAncestor == NO,
    "and none once it is shown");

  END_SET("NSView hidden property")

  return 0;
}
