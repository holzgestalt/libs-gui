/* -layout sets the alert's window up, and the alert keeps that window. */
#import <AppKit/AppKit.h>
#import "Testing.h"

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSAlert *alert;
  NSTextField *field;
  NSWindow *window;
  NSView *extra;

  START_SET("NSAlert layout")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  alert = AUTORELEASE([NSAlert new]);
  [alert setMessageText: @"Set Wrap Column"];
  [alert addButtonWithTitle: @"OK"];
  [alert addButtonWithTitle: @"Cancel"];
  field = AUTORELEASE([[NSTextField alloc] initWithFrame: NSMakeRect(0, 0, 100, 22)]);
  [alert setAccessoryView: field];

  window = [alert window];
  [alert layout];
  PASS(window != nil && [alert window] == window,
    "the alert lays out the window it has");
  PASS([field window] == window, "with the accessory view in it");
  extra = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]);
  [[window contentView] addSubview: extra];
  [alert layout];
  PASS([alert window] == window, "laying it out again keeps the window");
  PASS([extra window] == window, "and what was done to it");
  END_SET("NSAlert layout")
  [arp release];
  return 0;
}
