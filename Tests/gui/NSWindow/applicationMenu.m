#import <AppKit/AppKit.h>
#import "Testing.h"

@interface NSApplication (NibCompatibility)
- (void) _setMainMenu: (NSMenu *)menu;
@end

static NSWindow *makeWindow(Class windowClass)
{
  NSWindow *window = AUTORELEASE([[windowClass alloc]
    initWithContentRect: NSMakeRect(0, 0, 240, 160)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  [window setReleasedWhenClosed: NO];
  return window;
}

int main(void)
{
  START_SET("Application menus on Windows-style windows")

  NS_DURING
    {
      NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
      [defaults removeVolatileDomainForName: NSArgumentDomain];
      [defaults setVolatileDomain: @{ @"NSMenuInterfaceStyle": @"NSWindows95InterfaceStyle" }
                          forName: NSArgumentDomain];
      [NSApplication sharedApplication];

      NSWindow *early = makeWindow([NSWindow class]);
      NSWindow *late = makeWindow([NSWindow class]);
      NSWindow *custom = makeWindow([NSWindow class]);
      NSWindow *panel = makeWindow([NSPanel class]);
      NSMenu *first = AUTORELEASE([[NSMenu alloc] initWithTitle: @"First"]);
      NSMenu *second = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Second"]);
      NSMenu *local = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Local"]);

      [early orderFront: nil];
      [panel orderFront: nil];
      [custom setMenu: local];
      [custom orderFront: nil];
      PASS([early menu] == nil, "a window can open before the application has a menu");

      [NSApp setMainMenu: first];
      PASS([early menu] == first, "setting the main menu updates an already visible window");
      PASS([late menu] == nil, "a window that has not been shown has no automatic menu");

      [late orderFront: nil];
      PASS([late menu] == first, "ordering in a later window attaches the current main menu");
      PASS([panel menu] == nil, "an auxiliary panel stays menu-free");
      PASS([custom menu] == local, "an explicit window menu keeps its identity");

      [NSApp setMainMenu: second];
      PASS([early menu] == second && [late menu] == second,
        "replacing the main menu updates all windows using it");

      [NSApp _setMainMenu: first];
      PASS([early menu] == first && [late menu] == first && [custom menu] == local,
        "the nib-loading entry point replaces only the shared menu");

      [NSApp setMainMenu: nil];
      PASS([early menu] == nil && [late menu] == nil && [custom menu] == local,
        "clearing the main menu leaves explicit window menus in place");

      [early close];
      [late close];
      [custom close];
      [panel close];
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display or GNUstep theme provider available")
    else
      [localException raise];
  NS_ENDHANDLER

  END_SET("Application menus on Windows-style windows")
  return 0;
}
