/* NSMenu's font and update properties, the Help menu, and the key
   equivalents of hidden items. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Target : NSObject
{
@public
  int count;
}
- (void) fired: (id)sender;
@end

@implementation Target
- (void) fired: (id)sender
{
  count++;
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenu properties")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Edit"]);
  NSMenuItem *item;
  Target *target = AUTORELEASE([Target new]);
  NSEvent *event;
  NSFont *font = [NSFont systemFontOfSize: 20];

  PASS_EQUAL([menu font], [NSFont menuFontOfSize: 0],
    "a menu has the menu font by default");
  [menu setFont: font];
  PASS_EQUAL([menu font], font, "a menu keeps the font it is given");
  PASS(([menu propertiesToUpdate] & NSMenuPropertyItemImage)
    && ([menu propertiesToUpdate] & NSMenuPropertyItemTitle),
    "a menu's delegate updates all properties of its items");

  [NSApp setHelpMenu: menu];
  PASS([NSApp helpMenu] == menu, "the application keeps its Help menu");
  [NSApp setHelpMenu: nil];

  item = [menu addItemWithTitle: @"Find" action: @selector(fired:)
                  keyEquivalent: @"f"];
  [item setTarget: target];
  event = [NSEvent keyEventWithType: NSKeyDown location: NSZeroPoint
    modifierFlags: NSCommandKeyMask timestamp: 0 windowNumber: 0
    context: nil characters: @"f" charactersIgnoringModifiers: @"f"
    isARepeat: NO keyCode: 0];
  PASS([menu performKeyEquivalent: event] && target->count == 1,
    "an item's key equivalent sends its action");
  [item setHidden: YES];
  PASS(![menu performKeyEquivalent: event] && target->count == 1,
    "a hidden item has no key equivalent");
  PASS(![item allowsKeyEquivalentWhenHidden],
    "unless it allows one, which it doesn't by default");
  [item setAllowsKeyEquivalentWhenHidden: YES];
  PASS([menu performKeyEquivalent: event] && target->count == 2,
    "a hidden item that allows its key equivalent sends its action");
  END_SET("NSMenu properties")

  DESTROY(arp);
  return 0;
}
