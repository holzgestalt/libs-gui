/* -[NSView beginDraggingSessionWithItems:event:source:] hands the drag to
   -dragImage:at:offset:event:pasteboard:source:slideBack:.  The view here
   records what it is given and plays the drag view's part. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface DragView : NSView
{
@public
  NSImage *image;
  NSPoint at;
  id source;
  NSDragOperation localMask;
  NSDragOperation externalMask;
}
@end

@implementation DragView
- (BOOL) isFlipped
{
  return YES;
}

- (void) dragImage: (NSImage *)anImage
                at: (NSPoint)location
            offset: (NSSize)offset
             event: (NSEvent *)event
        pasteboard: (NSPasteboard *)pboard
            source: (id)aSource
         slideBack: (BOOL)slide
{
  image = anImage;
  at = location;
  source = aSource;
  localMask = [aSource draggingSourceOperationMaskForLocal: YES];
  externalMask = [aSource draggingSourceOperationMaskForLocal: NO];
  [aSource draggedImage: anImage beganAt: NSMakePoint(1, 2)];
  [aSource draggedImage: anImage movedTo: NSMakePoint(3, 4)];
  [aSource draggedImage: anImage endedAt: NSMakePoint(5, 6)
              operation: NSDragOperationMove];
}
@end

@interface Source : NSObject <NSDraggingSource>
{
@public
  NSMutableArray *calls;
  NSDragOperation operation;
  NSPoint end;
}
@end

@implementation Source
- (id) init
{
  calls = [NSMutableArray new];
  return self;
}

- (NSDragOperation) draggingSession: (NSDraggingSession *)session
  sourceOperationMaskForDraggingContext: (NSDraggingContext)context
{
  return context == NSDraggingContextWithinApplication
    ? NSDragOperationMove : NSDragOperationCopy;
}

- (void) draggingSession: (NSDraggingSession *)session
        willBeginAtPoint: (NSPoint)point
{
  [calls addObject: @"began"];
}

- (void) draggingSession: (NSDraggingSession *)session
            movedToPoint: (NSPoint)point
{
  [calls addObject: @"moved"];
}

- (void) draggingSession: (NSDraggingSession *)session
            endedAtPoint: (NSPoint)point
               operation: (NSDragOperation)op
{
  [calls addObject: @"ended"];
  operation = op;
  end = point;
}
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSDraggingSession")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  DragView *view = AUTORELEASE([[DragView alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 100)]);
  Source *source = AUTORELEASE([Source new]);
  NSImage *red = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(20, 10)]);
  NSDraggingItem *one = AUTORELEASE([[NSDraggingItem alloc]
    initWithPasteboardWriter: @"first"]);
  NSDraggingItem *two = AUTORELEASE([[NSDraggingItem alloc]
    initWithPasteboardWriter: @"second"]);
  NSDraggingSession *session;
  __block NSMutableArray *seen = [NSMutableArray array];

  [red lockFocus];
  [[NSColor redColor] set];
  NSRectFill(NSMakeRect(0, 0, 20, 10));
  [red unlockFocus];
  [one setDraggingFrame: NSMakeRect(10, 10, 20, 10) contents: red];
  [two setDraggingFrame: NSMakeRect(40, 30, 20, 10) contents: red];

  session = [view beginDraggingSessionWithItems:
    [NSArray arrayWithObjects: one, two, nil]
                                          event: nil
                                         source: source];
  PASS(session != nil, "a view begins a dragging session");
  PASS([view->source isKindOfClass: [NSDraggingSession class]],
    "the session is the drag's source");
  PASS_EQUAL([[session draggingPasteboard] name], NSDragPboard,
    "the items are dragged on the drag pasteboard");
  PASS_EQUAL([[session draggingPasteboard] stringForType: NSPasteboardTypeString],
    @"first", "the items are written to it");
  PASS(NSEqualSizes([view->image size], NSMakeSize(50, 30)),
    "the drag image covers the items");
  PASS(NSEqualPoints(view->at, NSMakePoint(10, 40)),
    "and is placed at their lower left corner in the flipped view");
  PASS(view->localMask == NSDragOperationMove
    && view->externalMask == NSDragOperationCopy,
    "the source gives the operations for each context");
  PASS_EQUAL(source->calls,
    ([NSArray arrayWithObjects: @"began", @"moved", @"ended", nil]),
    "the source hears the drag begin, move and end");
  PASS(source->operation == NSDragOperationMove
    && NSEqualPoints(source->end, NSMakePoint(5, 6)),
    "with the operation and where it ended");
  PASS(NSEqualPoints([session draggingLocation], NSMakePoint(5, 6)),
    "the session knows where the drag is");

  [session enumerateDraggingItemsWithOptions: 0
                                     forView: view
                                     classes: [NSArray arrayWithObject: [NSString class]]
                               searchOptions: nil
                                  usingBlock: ^(NSDraggingItem *item, NSInteger i, BOOL *stop) {
    [seen addObject: [item item]];
  }];
  PASS_EQUAL(seen, ([NSArray arrayWithObjects: @"first", @"second", nil]),
    "the session enumerates its items");
  END_SET("NSDraggingSession")

  DESTROY(arp);
  return 0;
}
