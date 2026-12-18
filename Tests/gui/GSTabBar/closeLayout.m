#import <AppKit/AppKit.h>
#import <GNUstepGUI/GSTabBar.h>
#import "Testing.h"

/* ProjectCenter closes the editor itself and updates the bar from its
 * delegate, including selecting the active editor again. */
@interface ClosingDelegate : NSObject <GSTabBarDelegate>
@end

@implementation ClosingDelegate
- (BOOL) tabBar: (GSTabBar *)bar shouldCloseItem: (GSTabBarItem *)item
{
  [bar removeItem: item];
  [bar selectItem: [bar selectedItem]];
  return NO;
}
@end

static NSEvent *
mouseEvent(GSTabBar *bar, NSEventType type, NSPoint point)
{
  return [NSEvent mouseEventWithType: type
                           location: [bar convertPoint: point toView: nil]
                      modifierFlags: 0 timestamp: 0
                       windowNumber: [[bar window] windowNumber]
                            context: nil eventNumber: 0 clickCount: 1 pressure: 1];
}

static void
clickClose(GSTabBar *bar, NSPoint point)
{
  [NSApp postEvent: mouseEvent(bar, NSEventTypeLeftMouseUp, point) atStart: YES];
  [bar mouseDown: mouseEvent(bar, NSEventTypeLeftMouseDown, point)];
}

static void
mouseExit(GSTabBar *bar)
{
  [bar mouseExited: [NSEvent enterExitEventWithType: NSEventTypeMouseExited
    location: [bar convertPoint: NSMakePoint(-10, -10) toView: nil]
    modifierFlags: 0 timestamp: 0 windowNumber: [[bar window] windowNumber]
    context: nil eventNumber: 0 trackingNumber: 0 userData: NULL]];
}

static void
addTabs(GSTabBar *bar, NSUInteger count)
{
  NSUInteger i;

  for (i = 0; i < count; i++)
    [bar addItem: [GSTabBarItem itemWithTitle: [NSString stringWithFormat: @"Tab %lu",
                                                (unsigned long)i]]];
}

int main(void)
{
  START_SET("GSTabBar closing layout")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    SKIP("GNUstep backend is unavailable");
  NS_ENDHANDLER

  NSWindow *window = [[NSWindow alloc] initWithContentRect: NSMakeRect(0, 0, 600, 60)
    styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO];
  GSTabBar *bar = [[GSTabBar alloc] initWithFrame: NSMakeRect(0, 0, 600, [GSTabBar defaultHeight])];
  ClosingDelegate *delegate = [ClosingDelegate new];
  NSRect close;
  NSPoint point;
  CGFloat width;
  CGFloat rightEdge;

  [[window contentView] addSubview: bar];
  addTabs(bar, 5);
  [bar selectItemAtIndex: 2];
  width = NSWidth([bar rectForItemAtIndex: 0]);
  close = [bar closeButtonRectForItemAtIndex: 2];
  point = NSMakePoint(NSMidX(close), NSMidY(close));
  [bar mouseMoved: mouseEvent(bar, NSEventTypeMouseMoved, point)];
  clickClose(bar, point);
  PASS([bar numberOfItems] == 4 && NSEqualRects(close, [bar closeButtonRectForItemAtIndex: 2]),
       "closing a selected tab puts the next close button under the mouse");
  PASS(NSWidth([bar rectForItemAtIndex: 0]) == width,
       "the remaining tabs keep their widths");
  [bar setFrameSize: [bar frame].size];
  PASS(NSEqualRects(close, [bar closeButtonRectForItemAtIndex: 2]),
       "laying out the unchanged frame keeps the close button in place");
  clickClose(bar, point);
  PASS([bar numberOfItems] == 3 && NSEqualRects(close, [bar closeButtonRectForItemAtIndex: 2]),
       "a second click at the same point closes the next tab");

  mouseExit(bar);
  PASS(NSWidth([bar rectForItemAtIndex: 0]) > width,
       "the tabs expand when the mouse leaves");
  width = NSWidth([bar rectForItemAtIndex: 0]);
  [bar removeItemAtIndex: 2];
  PASS(NSWidth([bar rectForItemAtIndex: 0]) > width,
       "a tab removed with the mouse outside immediately shares the space");

  [bar removeAllItems];
  [bar setFrameSize: NSMakeSize(420, [GSTabBar defaultHeight])];
  addTabs(bar, 8);
  [bar scrollItemToVisible: [bar itemAtIndex: 7]];
  rightEdge = NSMaxX([bar rectForItemAtIndex: 7]);
  [bar setDelegate: delegate];
  close = [bar closeButtonRectForItemAtIndex: 5];
  point = NSMakePoint(NSMidX(close), NSMidY(close));
  [bar mouseMoved: mouseEvent(bar, NSEventTypeMouseMoved, point)];
  clickClose(bar, point);
  PASS([bar numberOfItems] == 7 && NSEqualRects(close, [bar closeButtonRectForItemAtIndex: 5]),
       "closing an unselected tab through the delegate preserves a scrolled layout");
  clickClose(bar, point);
  PASS([bar numberOfItems] == 6 && NSEqualRects(close, [bar closeButtonRectForItemAtIndex: 5]),
       "the next unselected tab can be closed without moving the mouse");
  mouseExit(bar);
  PASS(NSMaxX([bar rectForItemAtIndex: 5]) == rightEdge,
       "the scroll position is clamped again when the mouse leaves");

  [bar setDelegate: nil];
  RELEASE(delegate);
  RELEASE(bar);
  RELEASE(window);

  END_SET("GSTabBar closing layout")
  return 0;
}
