/* Rows and items dragged from table and outline views are written with
   their data sources' pasteboard writers, and the drag runs in a session
   the views are the source of.  A real drag needs the mouse, so the test
   starts it with the table view's private method, and the views record
   what the session hands to -dragImage:... and play the drag view's
   part. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface NSTableView (DragStart)
- (BOOL) _startDragOperationWithEvent: (NSEvent *)event;
- (void) _registerPrototypeViews: (NSArray *)views;
@end

static void
playDrag(id source, NSImage *image)
{
  [source draggedImage: image beganAt: NSMakePoint(1, 2)];
  [source draggedImage: image endedAt: NSMakePoint(5, 6)
             operation: NSDragOperationCopy];
}

@interface DragTable : NSTableView
{
@public
  id source;
}
@end

@implementation DragTable
- (void) dragImage: (NSImage *)image at: (NSPoint)p offset: (NSSize)o
             event: (NSEvent *)e pasteboard: (NSPasteboard *)pb
            source: (id)s slideBack: (BOOL)slide
{
  source = s;
  playDrag(s, image);
}
@end

@interface DragOutline : NSOutlineView
{
@public
  id source;
}
@end

@implementation DragOutline
- (void) dragImage: (NSImage *)image at: (NSPoint)p offset: (NSSize)o
             event: (NSEvent *)e pasteboard: (NSPasteboard *)pb
            source: (id)s slideBack: (BOOL)slide
{
  source = s;
  playDrag(s, image);
}
@end

@interface Rows : NSObject
{
@public
  NSMutableArray *names;
  NSIndexSet *began;
  NSDragOperation ended;
  NSArray *beganItems;
}
@end

@implementation Rows
- (id) init
{
  names = [[NSMutableArray alloc] initWithObjects: @"one", @"two", @"three", nil];
  ended = NSDragOperationNone;
  return self;
}
- (NSInteger) numberOfRowsInTableView: (NSTableView *)t
{
  return [names count];
}
- (id) tableView: (NSTableView *)t objectValueForTableColumn: (NSTableColumn *)c
             row: (NSInteger)row
{
  return [names objectAtIndex: row];
}
- (id<NSPasteboardWriting>) tableView: (NSTableView *)t
               pasteboardWriterForRow: (NSInteger)row
{
  return [NSURL fileURLWithPath:
    [@"/tmp" stringByAppendingPathComponent: [names objectAtIndex: row]]];
}
- (NSView *) tableView: (NSTableView *)t viewForTableColumn: (NSTableColumn *)c
                    row: (NSInteger)row
{
  return AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 10, 10)]);
}
- (void) tableView: (NSTableView *)t draggingSession: (NSDraggingSession *)s
  willBeginAtPoint: (NSPoint)p forRowIndexes: (NSIndexSet *)rows
{
  began = [rows copy];
}
- (void) tableView: (NSTableView *)t draggingSession: (NSDraggingSession *)s
      endedAtPoint: (NSPoint)p operation: (NSDragOperation)op
{
  ended = op;
}

/* As an outline's data source: the names are the root's children. */
- (NSInteger) outlineView: (NSOutlineView *)o numberOfChildrenOfItem: (id)item
{
  return item == nil ? [names count] : 0;
}
- (id) outlineView: (NSOutlineView *)o child: (NSInteger)i ofItem: (id)item
{
  return [names objectAtIndex: i];
}
- (BOOL) outlineView: (NSOutlineView *)o isItemExpandable: (id)item
{
  return NO;
}
- (id) outlineView: (NSOutlineView *)o objectValueForTableColumn: (NSTableColumn *)c
            byItem: (id)item
{
  return item;
}
- (id<NSPasteboardWriting>) outlineView: (NSOutlineView *)o
                pasteboardWriterForItem: (id)item
{
  return [item uppercaseString];
}
- (void) outlineView: (NSOutlineView *)o draggingSession: (NSDraggingSession *)s
    willBeginAtPoint: (NSPoint)p forItems: (NSArray *)items
{
  beganItems = [items copy];
}
- (void) outlineView: (NSOutlineView *)o draggingSession: (NSDraggingSession *)s
        endedAtPoint: (NSPoint)p operation: (NSDragOperation)op
{
  ended = op;
}
@end

static NSArray *
dragged(Class c)
{
  return [[NSPasteboard pasteboardWithName: NSDragPboard]
    readObjectsForClasses: [NSArray arrayWithObject: c]
                  options: nil];
}

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("table and outline drags")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 200, 200)
              styleMask: NSWindowStyleMaskBorderless
                backing: NSBackingStoreBuffered
                  defer: NO]);
  DragTable *table = AUTORELEASE([[DragTable alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 200)]);
  DragOutline *outline = AUTORELEASE([[DragOutline alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 200)]);
  Rows *rows = AUTORELEASE([Rows new]);
  NSEvent *event = [NSEvent mouseEventWithType: NSLeftMouseDragged
                                      location: NSMakePoint(10, 190)
                                 modifierFlags: 0
                                     timestamp: 0
                                  windowNumber: [window windowNumber]
                                       context: nil
                                   eventNumber: 0
                                    clickCount: 1
                                      pressure: 1];
  NSTableColumn *column;

  [window setReleasedWhenClosed: NO];
  [[window contentView] addSubview: table];
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  [table addTableColumn: column];
  [table setDataSource: (id)rows];
  [table setAllowsMultipleSelection: YES];
  [table reloadData];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 0]
     byExtendingSelection: NO];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 2]
     byExtendingSelection: YES];

  PASS([table _startDragOperationWithEvent: event], "a table view drags its rows");
  PASS([table->source isKindOfClass: [NSDraggingSession class]],
    "in a dragging session");
  PASS_EQUAL(dragged([NSURL class]), ([NSArray arrayWithObjects:
    [NSURL fileURLWithPath: @"/tmp/one"], [NSURL fileURLWithPath: @"/tmp/three"], nil]),
    "the rows' pasteboard writers are on the drag pasteboard");
  PASS_EQUAL(rows->began, [table selectedRowIndexes],
    "the data source hears which rows the drag began with");
  PASS(rows->ended == NSDragOperationCopy, "and how it ended");

  [table removeFromSuperview];
  [[window contentView] addSubview: outline];
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  [outline addTableColumn: column];
  [outline setOutlineTableColumn: column];
  rows->ended = NSDragOperationNone;
  [outline setDataSource: (id)rows];
  [outline reloadData];
  [outline selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
       byExtendingSelection: NO];

  PASS([outline _startDragOperationWithEvent: event], "an outline view drags its items");
  PASS_EQUAL(dragged([NSString class]), [NSArray arrayWithObject: @"TWO"],
    "the items' pasteboard writers are on the drag pasteboard");
  PASS_EQUAL(rows->beganItems, [NSArray arrayWithObject: @"two"],
    "the data source hears which items the drag began with");
  PASS(rows->ended == NSDragOperationCopy, "and how it ended");

  [rows->names removeObjectAtIndex: 2];
  [rows->names insertObject: @"three" atIndex: 0];
  [outline moveItemAtIndex: 2 inParent: nil toIndex: 0 inParent: nil];
  PASS_EQUAL([outline itemAtRow: 0], @"three", "a moved item is in its new place");
  PASS([outline numberOfRows] == 3, "and only there");
  END_SET("table and outline drags")

  START_SET("row views")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER
  NSTableView *table = AUTORELEASE([[NSTableView alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 200)]);
  Rows *rows = AUTORELEASE([Rows new]);
  __block NSMutableArray *seen = [NSMutableArray array];

  [table addTableColumn: AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"])];
  [table setDataSource: (id)rows];
  [table setDelegate: (id)rows];
  [table _registerPrototypeViews: [NSArray array]];
  [table reloadData];
  [table rowViewAtRow: 2 makeIfNecessary: YES];
  [table rowViewAtRow: 0 makeIfNecessary: YES];
  [table enumerateAvailableRowViewsUsingBlock: ^(NSTableRowView *view, NSInteger row) {
    [seen addObject: [NSNumber numberWithInteger: row]];
  }];
  PASS_EQUAL(seen, ([NSArray arrayWithObjects:
    [NSNumber numberWithInt: 0], [NSNumber numberWithInt: 2], nil]),
    "a table view enumerates its row views in the order of their rows");
  END_SET("row views")

  DESTROY(arp);
  return 0;
}
