/* NSSegmentStyleSeparated has macOS's value and is kept by the cell. */
#import <AppKit/AppKit.h>
#import "Testing.h"

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSSegmentedCell *cell;
  NSSegmentedCell *decoded;

  START_SET("NSSegmentStyleSeparated")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  cell = AUTORELEASE([[NSSegmentedCell alloc] init]);

  PASS(NSSegmentStyleSeparated == 8, "NSSegmentStyleSeparated is 8");
  [cell setSegmentStyle: NSSegmentStyleSeparated];
  PASS([cell segmentStyle] == NSSegmentStyleSeparated, "a cell keeps the style");
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData:
    [NSKeyedArchiver archivedDataWithRootObject: cell]];
  PASS([decoded segmentStyle] == NSSegmentStyleSeparated,
    "and archives it");
  END_SET("NSSegmentStyleSeparated")
  [arp release];
  return 0;
}
