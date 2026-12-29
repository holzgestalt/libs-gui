#import <AppKit/AppKit.h>
#import "Testing.h"

/* As in AppKit, a window's title follows its content view controller's
   title: TextMate's preferences window shows the selected pane's name so,
   set as the window appears. */

@interface TitledController : NSViewController
@end
@implementation TitledController
- (void) loadView
{
  [self setView: AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0,0,200,100)])];
}
- (void) viewWillAppear
{
  [self setTitle: @"Files"];
}
@end

int main(void)
{
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  [NSApplication sharedApplication];
  NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,300,200)
    styleMask:NSTitledWindowMask backing:NSBackingStoreBuffered defer:NO];
  [window setReleasedWhenClosed:NO];
  [window setTitle:@"Window"];

  TitledController *controller = AUTORELEASE([[TitledController alloc] initWithNibName:nil bundle:nil]);
  [window setContentViewController:controller];
  PASS_EQUAL([window title], @"Window", "a controller without a title leaves the window's at first");
  [window orderFront:nil];
  PASS_EQUAL([window title], @"Files", "the window takes the title its controller sets as it appears");
  [controller setTitle:@"Projects"];
  PASS_EQUAL([window title], @"Projects", "the window follows its controller's title");
  [controller setTitle:nil];
  PASS_EQUAL([window title], @"Projects", "a controller without a title leaves the window's");

  [window setContentViewController:nil];
  [controller setTitle:@"Bundles"];
  PASS_EQUAL([window title], @"Projects", "a former controller no longer sets the title");

  [window close]; [window release]; [pool drain]; return 0;
}
