/* A Touch Bar keeps its identifiers and makes its items from its delegate. */
#import <AppKit/AppKit.h>
#import "Testing.h"

@interface BarMaker : NSResponder <NSTouchBarDelegate>
{
@public
  NSUInteger made;
  NSUInteger bars;
}
@end

@implementation BarMaker
- (NSTouchBar *) makeTouchBar
{
  NSTouchBar *bar = AUTORELEASE([NSTouchBar new]);

  bars++;
  bar.delegate = self;
  bar.defaultItemIdentifiers = [NSArray arrayWithObjects:
    @"one", NSTouchBarItemIdentifierFlexibleSpace, nil];
  return bar;
}

- (NSTouchBarItem *) touchBar: (NSTouchBar *)touchBar
        makeItemForIdentifier: (NSTouchBarItemIdentifier)identifier
{
  NSCustomTouchBarItem *item;

  if (![identifier isEqual: @"one"])
    return nil;
  made++;
  item = AUTORELEASE([[NSCustomTouchBarItem alloc] initWithIdentifier: identifier]);
  item.customizationLabel = @"One";
  item.visibilityPriority = NSTouchBarItemPriorityHigh;
  return item;
}
@end

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  BarMaker *maker = AUTORELEASE([BarMaker new]);
  NSTouchBar *bar;
  NSCustomTouchBarItem *item;
  NSCustomTouchBarItem *template;

  PASS([[NSResponder new] makeTouchBar] == nil
    && [AUTORELEASE([NSResponder new]) touchBar] == nil,
    "a responder makes no Touch Bar");
  bar = maker.touchBar;
  PASS(bar != nil && maker.touchBar == bar && maker->bars == 1,
    "a responder keeps the Touch Bar it makes");
  PASS_EQUAL(bar.itemIdentifiers, bar.defaultItemIdentifiers,
    "a bar shows its default items");
  PASS(!bar.visible, "but is never visible");

  item = (NSCustomTouchBarItem *)[bar itemForIdentifier: @"one"];
  PASS_EQUAL(item.identifier, @"one", "the delegate makes an item");
  PASS([bar itemForIdentifier: @"one"] == item && maker->made == 1,
    "which the bar keeps");
  PASS(item.visibilityPriority == NSTouchBarItemPriorityHigh
    && [item.customizationLabel isEqual: @"One"],
    "with its priority and label");
  PASS([bar itemForIdentifier: @"two"] == nil, "an unknown item is nil");

  template = AUTORELEASE([[NSCustomTouchBarItem alloc] initWithIdentifier: @"two"]);
  template.view = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
  bar.templateItems = [NSSet setWithObject: template];
  PASS([bar itemForIdentifier: @"two"] == template && template.view != nil,
    "template items come first");

  maker.touchBar = nil;
  PASS(maker.touchBar != bar && maker->bars == 2,
    "a responder whose bar is taken away makes a new one");
  [arp release];
  return 0;
}
