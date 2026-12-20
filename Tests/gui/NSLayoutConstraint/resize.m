#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSLayoutConstraint.h>
#import <AppKit/NSLayoutAnchor.h>

int
main(int argc, const char **argv)
{
  START_SET("NSLayoutConstraint resize reflow")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 300, 200)
                  styleMask: NSWindowStyleMaskBorderless
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      NSView *content = [w contentView];

      NSView *sub = AUTORELEASE([[NSView alloc]
        initWithFrame: NSMakeRect(0, 0, 0, 0)]);
      [sub setTranslatesAutoresizingMaskIntoConstraints: NO];
      [content addSubview: sub];

      /* Subview sized relative to the content view, inset from two edges. */
      [[[sub leftAnchor] constraintEqualToAnchor: [content leftAnchor]
                                        constant: 20.0] setActive: YES];
      [[[sub bottomAnchor] constraintEqualToAnchor: [content bottomAnchor]
                                          constant: -10.0] setActive: YES];
      [[[sub widthAnchor] constraintEqualToAnchor: [content widthAnchor]
                                         constant: -50.0] setActive: YES];
      [[[sub heightAnchor] constraintEqualToAnchor: [content heightAnchor]
                                          constant: -25.0] setActive: YES];

      [w layoutIfNeeded];
      NSRect before = [sub frame];
      PASS(fabs(before.size.width - 250.0) < 0.01
        && fabs(before.size.height - 175.0) < 0.01,
        "the subview tracks the initial content size");

      /* Resizing the window reflows the subview without an explicit layout. */
      [w setContentSize: NSMakeSize(400, 300)];
      NSRect after = [sub frame];
      PASS(fabs(after.origin.x - 20.0) < 0.01
        && fabs(after.origin.y - 10.0) < 0.01,
        "the subview keeps its insets after a resize");
      PASS(fabs(after.size.width - 350.0) < 0.01
        && fabs(after.size.height - 275.0) < 0.01,
        "the subview reflows to the new content size");

      /* Both frame-managed views move in the solver's top-down coordinates
         when the window height changes, and their required alignment must
         stay satisfied throughout the frame import. */
      NSWindow *alignedWindow = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 300, 200)
                  styleMask: NSWindowStyleMaskBorderless
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      NSView *alignedContent = [alignedWindow contentView];
      NSView *left = AUTORELEASE([[NSView alloc]
        initWithFrame: NSMakeRect(20, 40, 50, 20)]);
      NSView *right = AUTORELEASE([[NSView alloc]
        initWithFrame: NSMakeRect(120, 40, 50, 20)]);
      [left setTranslatesAutoresizingMaskIntoConstraints: YES];
      [right setTranslatesAutoresizingMaskIntoConstraints: YES];
      [left setAutoresizingMask: NSViewNotSizable];
      [right setAutoresizingMask: NSViewNotSizable];
      [alignedContent addSubview: left];
      [alignedContent addSubview: right];
      [[[left topAnchor] constraintEqualToAnchor: [right topAnchor]] setActive: YES];
      [alignedWindow layoutIfNeeded];

      PASS_RUNS([alignedWindow setContentSize: NSMakeSize(400, 300)],
        "aligned frame-managed views are updated together on resize");
      PASS(fabs(NSMinY([left frame]) - 40.0) < 0.01
        && fabs(NSMinY([right frame]) - 40.0) < 0.01,
        "frame-managed views preserve their bottom positions and alignment");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSLayoutConstraint resize reflow")
  return 0;
}
