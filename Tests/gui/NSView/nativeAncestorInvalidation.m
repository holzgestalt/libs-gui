/* A view a theme draws natively has a peer.  A view inside it without a
   peer of its own is drawn by that ancestor's native view, so marking it
   as needing display has to reach the ancestor's peer, over whole pixels,
   since what the view drew last may have touched the pixels its edges
   cross.  AppKit's own display has nothing to do for it then.
*/
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSDate.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSRunLoop.h>
#include <Foundation/NSValue.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSView.h>
#include <GNUstepGUI/GSNativeView.h>

/* What the peer was asked to redraw. */
static NSMutableArray *views;
static NSMutableArray *rects;

@interface Peer : NSObject <GSNativeViewPeer>
@end

@implementation Peer
- (void) invalidateNativeView: (NSView *)view inRect: (NSRect)rect
{
  [views addObject: view];
  [rects addObject: [NSValue valueWithRect: rect]];
}
- (BOOL) ownsLayoutForNativeView: (NSView *)view { return NO; }
- (void) layoutNativeView: (NSView *)view { }
- (BOOL) focusNativeView: (NSView *)view { return NO; }
@end

/* Marks the view, and runs the run loop, which is where marking from
   another thread than AppKit's takes effect. */
static void
mark(NSView *view, NSRect rect)
{
  [view setNeedsDisplayInRect: rect];
  [[NSRunLoop currentRunLoop] runUntilDate:
    [NSDate dateWithTimeIntervalSinceNow: 0.01]];
}

int
main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  views = [NSMutableArray new];
  rects = [NSMutableArray new];
  NSView *native;
  NSView *middle;
  NSView *item;
  Peer *peer;
  NSRect r;

  START_SET("NSView invalidation of native ancestors")

  /* This makes this thread AppKit's, even where the application can't be
     made for want of a backend or theme. */
  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
    }
  NS_ENDHANDLER

  native = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(0, 0, 400, 300)]);
  middle = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(20, 10, 300, 200)]);
  item = AUTORELEASE([[NSView alloc]
    initWithFrame: NSMakeRect(10.5, 20.25, 100.5, 50)]);
  [native addSubview: middle];
  [middle addSubview: item];
  peer = AUTORELEASE([Peer new]);
  GSSetNativeViewPeer(native, peer);
  /* Adding the views marked them. */
  [middle setNeedsDisplay: NO];
  [item setNeedsDisplay: NO];

  mark(item, [item bounds]);
  PASS([views count] == 1 && [views lastObject] == native,
       "marking a view without a peer reaches its native ancestor's peer");
  r = [[rects lastObject] rectValue];
  PASS(NSEqualRects(r, NSMakeRect(30, 30, 101, 51)),
       "over the whole pixels the view covers in the ancestor");
  PASS([item needsDisplay] == NO && [middle needsDisplay] == NO,
       "AppKit's own display has nothing to do for it");

  mark(item, NSMakeRect(500, 500, 10, 10));
  PASS([views count] == 1,
       "an area outside the view reaches nothing");

  GSSetNativeViewPeer(middle, peer);
  mark(item, [item bounds]);
  PASS([views count] == 2 && [views lastObject] == middle,
       "the nearest ancestor with a peer is the one asked");

  GSSetNativeViewPeer(middle, nil);
  GSSetNativeViewPeer(native, nil);
  mark(item, [item bounds]);
  PASS([views count] == 2 && [item needsDisplay],
       "without a native ancestor AppKit displays the view itself");

  END_SET("NSView invalidation of native ancestors")

  DESTROY(arp);
  return 0;
}
