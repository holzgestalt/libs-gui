/* As on macOS, a browser is enabled whether or not it has a selection:
   NSControl's enabled state is its selected cell's, which left a browser
   without a selection disabled. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface Rows : NSObject
@end
@implementation Rows
- (NSInteger) browser: (NSBrowser *)browser numberOfRowsInColumn: (NSInteger)column
{
  return 3;
}
- (void) browser: (NSBrowser *)browser willDisplayCell: (id)cell
           atRow: (NSInteger)row column: (NSInteger)column
{
  [cell setStringValue: @"row"];
  [cell setLeaf: YES];
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSBrowser enabled")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  Rows *rows = AUTORELEASE([Rows new]);
  NSBrowser *browser = AUTORELEASE([[NSBrowser alloc] initWithFrame: NSMakeRect(0, 0, 300, 200)]);

  PASS([browser isEnabled], "a new browser is enabled");
  [browser setDelegate: (id)rows];
  [browser loadColumnZero];
  PASS([browser selectedCell] == nil && [browser isEnabled],
    "a browser without a selection is enabled");
  [browser setEnabled: NO];
  PASS(![browser isEnabled], "a browser can be disabled");
  PASS(![[browser matrixInColumn: 0] isEnabled], "with its columns");
  [browser selectRow: 1 inColumn: 0];
  PASS(![browser isEnabled], "a selection doesn't enable it");
  [browser setEnabled: YES];
  PASS([browser isEnabled] && [[browser matrixInColumn: 0] isEnabled], "and it can be enabled again");

  END_SET("NSBrowser enabled")
  [arp release];
  return 0;
}
