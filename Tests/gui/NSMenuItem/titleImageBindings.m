/* A menu item's title and image follow the bindings, as TextMate's folder
   pop-up shows the current folder's name and icon through them. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSKeyValueBinding.h>
#import <AppKit/NSMenuItem.h>

@interface Folder : NSObject
{
  NSString *name;
  NSImage *icon;
}
@end
@implementation Folder
- (void) dealloc { [name release]; [icon release]; [super dealloc]; }
- (NSString *) name { return name; }
- (void) setName: (NSString *)aName { ASSIGN(name, aName); }
- (NSImage *) icon { return icon; }
- (void) setIcon: (NSImage *)anIcon { ASSIGN(icon, anIcon); }
@end

int main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  START_SET("NSMenuItem title and image bindings")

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

  Folder *folder = AUTORELEASE([Folder new]);
  NSImage *icon = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(16, 16)]);
  NSMenuItem *item = AUTORELEASE([[NSMenuItem alloc] initWithTitle: @""
    action: NULL keyEquivalent: @""]);

  [folder setName: @"proj"];
  [item bind: NSTitleBinding toObject: folder withKeyPath: @"name" options: nil];
  [item bind: NSImageBinding toObject: folder withKeyPath: @"icon" options: nil];
  PASS_EQUAL([item title], @"proj", "the title is the bound value");
  [folder setName: @"src"];
  [folder setIcon: icon];
  PASS_EQUAL([item title], @"src", "the title follows the bound value");
  PASS([item image] == icon, "the image follows the bound value");
  [item unbind: NSTitleBinding];
  [item unbind: NSImageBinding];

  END_SET("NSMenuItem title and image bindings")
  DESTROY(arp);
  return 0;
}
