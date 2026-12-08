/* NSSplitViewItem conforms to NSAnimatablePropertyContainer, as on macOS:
   its -animator passes properties on to the item.  GNUstep doesn't
   animate, so the item takes the new value at once.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>

#include <AppKit/NSAnimationContext.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSSplitView.h>
#include <AppKit/NSSplitViewController.h>
#include <AppKit/NSSplitViewItem.h>
#include <AppKit/NSView.h>
#include <AppKit/NSViewController.h>

static NSViewController *
controllerWithView(void)
{
  NSViewController *vc = AUTORELEASE([[NSViewController alloc] init]);
  [vc setView: AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)])];
  return vc;
}

int
main()
{
  START_SET("NSSplitViewItem animator")

  NSSplitViewItem *side;
  NSSplitViewController *svc;
  id animator;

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

  side = [NSSplitViewItem sidebarWithViewController: controllerWithView()];
  PASS([side conformsToProtocol: @protocol(NSAnimatablePropertyContainer)],
    "conforms to NSAnimatablePropertyContainer");
  animator = [side animator];
  PASS(animator != nil && [animator isKindOfClass: [NSSplitViewItem class]],
    "has an animator of its class");

  svc = AUTORELEASE([[NSSplitViewController alloc] init]);
  [svc addSplitViewItem: side];
  [svc addSplitViewItem:
    [NSSplitViewItem splitViewItemWithViewController: controllerWithView()]];
  [[svc view] setFrame: NSMakeRect(0, 0, 400, 200)];

  [NSAnimationContext runAnimationGroup: ^(NSAnimationContext *context) {
    [context setDuration: 0];
    [side animator].collapsed = YES;
  } completionHandler: nil];
  PASS([side isCollapsed], "collapsing through the animator collapses it");

  [side animator].collapsed = NO;
  PASS(![side isCollapsed], "and so does expanding");

  [[side animator] setHoldingPriority: 300];
  PASS([side holdingPriority] == 300, "other properties are set too");

  PASS([[side animations] count] == 0, "it has no animations at first");

  END_SET("NSSplitViewItem animator")

  return 0;
}
