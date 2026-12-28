/* A menu delegate that implements -menuHasKeyEquivalent:forEvent:target:
   action: answers for its menu's key equivalents, as on macOS: the menu is
   neither filled nor searched, and the action it names is sent. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface KeyDelegate : NSObject
{
@public
  int asked, filled, performed;
  BOOL knows;
}
@end

@implementation KeyDelegate
- (BOOL) menuHasKeyEquivalent: (NSMenu *)menu
                     forEvent: (NSEvent *)event
                       target: (id *)target
                       action: (SEL *)action
{
  asked++;
  if (knows)
    {
      *target = self;
      *action = @selector(perform:);
    }
  return knows;
}
- (void) menuNeedsUpdate: (NSMenu *)menu
{
  filled++;
  [menu removeAllItems];
  [menu addItemWithTitle: @"Item" action: @selector(perform:)
           keyEquivalent: @"k"];
}
- (void) perform: (id)sender
{
  performed++;
}
@end

static NSEvent *
keyDown(NSString *characters)
{
  return [NSEvent keyEventWithType: NSKeyDown
                          location: NSZeroPoint
                     modifierFlags: NSCommandKeyMask
                         timestamp: 0
                      windowNumber: 0
                           context: nil
                        characters: characters
       charactersIgnoringModifiers: characters
                         isARepeat: NO
                           keyCode: 0];
}

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSMenu delegate key equivalents")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenu *menu = [[[NSMenu alloc] initWithTitle: @"Bundles"] autorelease];
  KeyDelegate *delegate = [[KeyDelegate new] autorelease];

  [menu setDelegate: delegate];
  PASS(![menu performKeyEquivalent: keyDown(@"k")],
    "a menu whose delegate has no key equivalent doesn't handle the key");
  PASS(delegate->asked == 1 && delegate->filled == 0 && [menu numberOfItems] == 0,
    "the delegate is asked and the menu isn't filled");

  delegate->knows = YES;
  PASS([menu performKeyEquivalent: keyDown(@"k")],
    "a menu whose delegate has the key equivalent handles the key");
  PASS(delegate->performed == 1 && delegate->filled == 0,
    "the delegate's action is sent without filling the menu");

  END_SET("NSMenu delegate key equivalents")

  DESTROY(arp);
  return 0;
}
