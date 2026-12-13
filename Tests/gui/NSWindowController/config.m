#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSURL.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSWindowController.h>
#import <AppKit/NSDocument.h>

/* State and round-trips for NSWindowController.  Creating a window needs a
   backend, so this keeps the usual guard. */

int
main(int argc, const char **argv)
{
  START_SET("NSWindowController config")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 200, 120)
                  styleMask: NSTitledWindowMask
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      NSWindowController *wc = AUTORELEASE([[NSWindowController alloc]
        initWithWindow: w]);

      PASS([wc window] == w, "initWithWindow: sets the window");
      PASS([wc isWindowLoaded] == YES,
        "a controller created with a window is already loaded");
      PASS([wc owner] == wc, "the default owner is the controller itself");

      /* shouldCascadeWindows defaults to YES; checked against AppKit. */
      PASS([wc shouldCascadeWindows] == YES,
        "shouldCascadeWindows defaults to YES");
      [wc setShouldCascadeWindows: NO];
      PASS([wc shouldCascadeWindows] == NO,
        "setShouldCascadeWindows: round-trips");

      [wc setWindowFrameAutosaveName: @"frame"];
      PASS([[wc windowFrameAutosaveName] isEqual: @"frame"],
        "windowFrameAutosaveName round-trips");
      PASS([[w frameAutosaveName] isEqual: @"frame"],
        "the name is forwarded to the window");

      [wc setDocumentEdited: YES];
      /* setDocumentEdited: forwards to the window's documentEdited flag. */
      PASS([w isDocumentEdited] == YES,
        "setDocumentEdited: marks the window edited");

      NSWindowController *manual = AUTORELEASE([[NSWindowController alloc] initWithWindow: nil]);
      NSWindow *other = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 100, 100)
        styleMask: NSTitledWindowMask backing: NSBackingStoreBuffered defer: YES]);
      [manual setWindow: other];
      PASS([manual isWindowLoaded], "assigning an existing window reports it loaded");
      NSDocument *document = AUTORELEASE([NSDocument new]);
      [document setFileURL: [NSURL fileURLWithPath: @"/tmp/LoadedDocument.xml"]];
      [document addWindowController: manual];
      /* NSWindow may decorate the file name with its represented directory. */
      PASS([[other title] rangeOfString: [document displayName]].location != NSNotFound
        && [[other representedFilename] isEqual: [document fileName]],
        "manually supplied windows synchronize their document title and represented file");
      [document removeWindowController: manual];
      [manual setWindow: nil];
      PASS(![manual isWindowLoaded], "clearing the window reports it unloaded");

      NSViewController *content = AUTORELEASE([NSViewController new]);
      NSView *view = AUTORELEASE([[NSView alloc]
        initWithFrame: NSMakeRect(0, 0, 160, 90)]);
      [content setView: view];

      [manual setContentViewController: content];
      PASS([manual contentViewController] == content && ![manual isWindowLoaded],
        "content can be set before the window is supplied");

      [manual setWindow: other];
      PASS([other contentViewController] == content
        && [manual contentViewController] == content && [other contentView] == view,
        "the supplied window installs the content controller and its view");
      PASS(NSEqualSizes([view frame].size, NSMakeSize(160, 90)),
        "installing a content controller sizes the window to its view");
      PASS([view nextResponder] == content,
        "the content controller is in the view's responder chain");

      [other setContentView: AUTORELEASE([NSView new])];
      PASS([manual contentViewController] == nil && [other contentViewController] == nil,
        "replacing the content view clears the controller");

      NSWindow *contentWindow = [NSWindow windowWithContentViewController: content];
      PASS([contentWindow contentViewController] == content && [contentWindow contentView] == view,
        "the convenience constructor installs the controller and its view");
      [contentWindow setContentViewController: nil];
      PASS([contentWindow contentViewController] == nil && [contentWindow contentView] != view,
        "clearing the content controller removes its view");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSWindowController config")
  return 0;
}
