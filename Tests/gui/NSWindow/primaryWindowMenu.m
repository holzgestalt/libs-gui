/* With Windows-style menus, once an application marks windows as primary
   (NSWindowCollectionBehaviorFullScreenPrimary), only those show the main
   menu. A separate test, as the marking holds for the application. */
#import <AppKit/AppKit.h>
#import "Testing.h"

static NSWindow *makeWindow(void)
{
  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 240, 160)
              styleMask: NSTitledWindowMask
                backing: NSBackingStoreBuffered
                  defer: YES]);
  [window setReleasedWhenClosed: NO];
  return window;
}

int main(void)
{
  START_SET("Application menus on primary windows")

  NS_DURING
    {
      NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
      [defaults removeVolatileDomainForName: NSArgumentDomain];
      [defaults setVolatileDomain: @{ @"NSMenuInterfaceStyle": @"NSWindows95InterfaceStyle" }
                          forName: NSArgumentDomain];
      [NSApplication sharedApplication];

      NSMenu *menu = AUTORELEASE([[NSMenu alloc] initWithTitle: @"Main"]);
      NSWindow *editor = makeWindow();
      NSWindow *document = makeWindow();
      NSWindow *later = makeWindow();

      [NSApp setMainMenu: menu];
      [editor orderFront: nil];
      PASS([editor menu] == menu, "without primary windows every window shows the menu");

      PASS([document collectionBehavior] == 0, "a window has the default behaviour");
      [document setCollectionBehavior: NSWindowCollectionBehaviorFullScreenPrimary];
      PASS([document collectionBehavior] == NSWindowCollectionBehaviorFullScreenPrimary,
        "the behaviour is kept");
      [document orderFront: nil];
      PASS([document menu] == menu, "a primary window shows the menu");
      PASS([editor menu] == nil, "a window open already loses it");

      [later orderFront: nil];
      PASS([later menu] == nil, "a window shown later has none");
      [later setCollectionBehavior: NSWindowCollectionBehaviorFullScreenPrimary];
      PASS([later menu] == menu, "marking a visible window primary gives it the menu");
      [later setCollectionBehavior: NSWindowCollectionBehaviorFullScreenAuxiliary];
      PASS([later menu] == nil, "and unmarking takes it away");

      [editor close];
      [document close];
      [later close];
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display or GNUstep theme provider available")
    else
      [localException raise];
  NS_ENDHANDLER

  END_SET("Application menus on primary windows")
  return 0;
}
