/* A menu item can be hidden.  Its key equivalent still works, and so do
   those of a hidden item's submenu.  The expected values are those of
   macOS.  Performing a key equivalent needs the backend, so that part is
   guarded. */
#import "Testing.h"
#import <Foundation/NSKeyedArchiver.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

@interface HiddenItemTarget : NSObject
{
@public
  int count;
}
- (void) go: (id)sender;
@end

@implementation HiddenItemTarget
- (void) go: (id)sender
{
  count++;
}
@end

static NSEvent *
commandKey(NSString *key)
{
  return [NSEvent keyEventWithType: NSKeyDown
                          location: NSZeroPoint
                     modifierFlags: NSCommandKeyMask
                         timestamp: 0
                      windowNumber: 0
                           context: nil
                        characters: key
       charactersIgnoringModifiers: key
                         isARepeat: NO
                           keyCode: 0];
}

int main(int argc, const char **argv)
{
  START_SET("NSMenuItem hidden")

  NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"M"]);
  NSMenu *sub = AUTORELEASE([[NSMenu alloc] initWithTitle: @"S"]);
  NSMenu *subsub = AUTORELEASE([[NSMenu alloc] initWithTitle: @"SS"]);
  NSMenuItem *item;
  NSMenuItem *parent;
  NSMenuItem *child;
  NSMenuItem *grandchild;
  NSMenuItem *decoded;
  NSData *data;

  item = [menu addItemWithTitle: @"Item" action: @selector(go:)
                  keyEquivalent: @"k"];
  PASS([item parentItem] == nil, "a top-level item has no parent item");
  PASS([item isHidden] == NO, "an item isn't hidden at first");
  PASS([item isHiddenOrHasHiddenAncestor] == NO,
       "nor has it a hidden ancestor");

  [item setHidden: YES];
  PASS([item isHidden] == YES, "an item can be hidden");
  PASS([item isHiddenOrHasHiddenAncestor] == YES,
       "a hidden item is hidden or has a hidden ancestor");
  PASS([item isEnabled] == YES, "hiding doesn't disable the item");

  parent = [menu addItemWithTitle: @"Sub" action: NULL keyEquivalent: @""];
  [parent setSubmenu: sub];
  child = [sub addItemWithTitle: @"Child" action: NULL keyEquivalent: @""];
  [child setSubmenu: subsub];
  grandchild = [subsub addItemWithTitle: @"Grandchild" action: @selector(go:)
                          keyEquivalent: @"j"];
  PASS([child parentItem] == parent && [grandchild parentItem] == child,
       "a submenu item reports its immediate parent item");
  [parent setSubmenu: nil];
  PASS([child parentItem] == nil && [sub supermenu] == nil,
       "removing the submenu clears its parent item and supermenu");
  [parent setSubmenu: sub];
  PASS([grandchild isHiddenOrHasHiddenAncestor] == NO,
       "no ancestor is hidden");
  [parent setHidden: YES];
  PASS([child isHidden] == NO && [child isHiddenOrHasHiddenAncestor] == YES,
       "an item in a hidden item's submenu has a hidden ancestor");
  PASS([grandchild isHiddenOrHasHiddenAncestor] == YES,
       "so does one further down");
  [parent setHidden: NO];

  data = [NSKeyedArchiver archivedDataWithRootObject: item];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS([decoded isHidden] == YES, "a keyed archive keeps the item hidden");
  data = [NSKeyedArchiver archivedDataWithRootObject: parent];
  decoded = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS([decoded isHidden] == NO, "and a shown item shown");

  item = AUTORELEASE([item copy]);
  PASS([item isHidden] == YES, "a copy is hidden too");

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
            isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  {
    HiddenItemTarget *target = AUTORELEASE([HiddenItemTarget new]);

    [[menu itemAtIndex: 0] setTarget: target];
    [grandchild setTarget: target];
    [parent setHidden: YES];
    PASS([menu performKeyEquivalent: commandKey(@"k")] && 1 == target->count,
         "a hidden item's key equivalent works");
    PASS([menu performKeyEquivalent: commandKey(@"j")] && 2 == target->count,
         "so does that of an item in a hidden item's submenu");
  }

  END_SET("NSMenuItem hidden")

  return 0;
}
