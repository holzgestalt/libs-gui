/* NSViewController conforms to NSUserInterfaceItemIdentification, as on
   macOS: it has an identifier, which it copies and keeps when archived.
   A plain view is created for the archive, so the theme and font backend
   is used; that part is skipped when the backend is unavailable.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSKeyedArchiver.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <AppKit/NSViewController.h>

@interface IdentifierViewController : NSViewController
@end

@implementation IdentifierViewController
- (void) loadView
{
  [self setView: AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 20, 20)])];
}
@end

int
main(int argc, char **argv)
{
  START_SET("NSViewController identifier")

  NSViewController *vc;
  NSMutableString *m;

  vc = AUTORELEASE([[NSViewController alloc] initWithNibName: nil
                                                      bundle: nil]);
  PASS([vc conformsToProtocol: @protocol(NSUserInterfaceItemIdentification)],
    "conforms to NSUserInterfaceItemIdentification");
  PASS([vc identifier] == nil, "has no identifier at first");

  m = [NSMutableString stringWithString: @"canvas"];
  [vc setIdentifier: m];
  [m appendString: @"X"];
  PASS_EQUAL([vc identifier], @"canvas", "copies the identifier");

  [vc setIdentifier: nil];
  PASS([vc identifier] == nil, "the identifier can be cleared");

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
      IdentifierViewController *ivc;
      NSViewController *copy;
      NSData *data;

      ivc = AUTORELEASE([[IdentifierViewController alloc]
        initWithNibName: nil bundle: nil]);
      [ivc setIdentifier: @"sidebar"];
      data = [NSKeyedArchiver archivedDataWithRootObject: ivc];
      copy = [NSKeyedUnarchiver unarchiveObjectWithData: data];
      PASS_EQUAL([copy identifier], @"sidebar",
        "the identifier is kept in a keyed archive");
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

  END_SET("NSViewController identifier")

  return 0;
}
