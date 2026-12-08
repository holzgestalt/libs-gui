/* -[NSPrintOperation jobTitle]: nil at first, when the view's
   -printJobTitle is used, and a copy of what it is set to.  The expected
   values are those of macOS.  Making a print operation needs the
   backend, so the body is guarded.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSPrintOperation.h>
#include <AppKit/NSView.h>

int
main(int argc, char **argv)
{
  START_SET("NSPrintOperation jobTitle")

  NSView		*view;
  NSPrintOperation	*op;
  NSMutableString	*m;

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
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  op = [NSPrintOperation printOperationWithView: view];
  PASS([op jobTitle] == nil, "a print operation has no job title at first");

  m = [NSMutableString stringWithString: @"Glyph Report"];
  [op setJobTitle: m];
  [m appendString: @"X"];
  PASS_EQUAL([op jobTitle], @"Glyph Report", "copies the job title");

  [op setJobTitle: nil];
  PASS([op jobTitle] == nil, "the job title can be cleared");

  END_SET("NSPrintOperation jobTitle")

  return 0;
}
