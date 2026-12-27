/* When the split view collapses an item's view, as dragging its divider
   does, observers of the item's collapsed property hear of it. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Observer : NSObject
{
@public
  NSInteger changes;
}
@end

@implementation Observer
- (void) observeValueForKeyPath: (NSString *)path ofObject: (id)object
                         change: (NSDictionary *)change context: (void *)context
{
  changes++;
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSSplitViewController collapsed")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSSplitViewController *controller = AUTORELEASE([NSSplitViewController new]);
  NSViewController *left = AUTORELEASE([NSViewController new]);
  NSViewController *right = AUTORELEASE([NSViewController new]);
  NSSplitViewItem *item;
  Observer *observer = AUTORELEASE([Observer new]);
  NSSplitView *splitView;

  [left setView: AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 100, 100)])];
  [right setView: AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 100, 100)])];
  item = [NSSplitViewItem splitViewItemWithViewController: left];
  [item setCanCollapse: YES];
  [controller addSplitViewItem: item];
  [controller addSplitViewItem: [NSSplitViewItem splitViewItemWithViewController: right]];
  splitView = [controller splitView];
  [splitView setFrame: NSMakeRect(0, 0, 201, 100)];
  [splitView adjustSubviews];
  PASS(![item isCollapsed], "the item starts expanded");

  [item addObserver: observer forKeyPath: @"collapsed" options: 0 context: NULL];
  [[left view] setFrame: NSZeroRect];
  [[NSNotificationCenter defaultCenter]
    postNotificationName: NSSplitViewDidResizeSubviewsNotification
                  object: splitView];
  PASS([item isCollapsed], "the split view collapsed its view");
  PASS(observer->changes == 1, "observers of collapsed hear of it");
  [[NSNotificationCenter defaultCenter]
    postNotificationName: NSSplitViewDidResizeSubviewsNotification
                  object: splitView];
  PASS(observer->changes == 1, "but only when it changes");
  [item removeObserver: observer forKeyPath: @"collapsed"];
  END_SET("NSSplitViewController collapsed")

  DESTROY(arp);
  return 0;
}
