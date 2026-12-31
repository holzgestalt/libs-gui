#import <AppKit/AppKit.h>
#import "Testing.h"

@interface NSTableView (BindingVisibility)
- (id) _objectValueForTableColumn: (NSTableColumn *)column row: (NSInteger)row;
@end

@interface ArrayLength : NSValueTransformer
@end
@implementation ArrayLength
- (id) transformedValue: (id)value
{
  return [NSNumber numberWithUnsignedInteger: [value count]];
}
@end

@interface BoundTable : NSTableView
{
@public
  NSUInteger reloads;
}
@end

@implementation BoundTable
- (void) reloadData
{
  reloads++;
  [super reloadData];
}
@end

int main(void)
{
  NSWindow *window;
  NSView *container;
  BoundTable *table;
  NSTableColumn *column;
  NSTableColumn *tags;
  NSTableView *detached;
  NSTableColumn *other;
  NSArrayController *controller;
  NSMutableDictionary *first, *second;
  NSRect frame = NSMakeRect(0, 0, 300, 200);
  NSUInteger before;

  START_SET("Table binding visibility")
  [NSApplication sharedApplication];
  window = AUTORELEASE([[NSWindow alloc] initWithContentRect: frame
    styleMask: NSBorderlessWindowMask backing: NSBackingStoreBuffered defer: NO]);
  container = AUTORELEASE([[NSView alloc] initWithFrame: frame]);
  table = AUTORELEASE([[BoundTable alloc] initWithFrame: frame]);
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  tags = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"tags"]);
  first = [NSMutableDictionary dictionaryWithObject: @"one" forKey: @"name"];
  second = [NSMutableDictionary dictionaryWithObject: @"two" forKey: @"name"];
  [first setObject: [NSArray array] forKey: @"tags"];
  [second setObject: [NSArray arrayWithObjects: @"a", @"b", nil] forKey: @"tags"];
  controller = AUTORELEASE([[NSArrayController alloc] initWithContent:
    [NSArray arrayWithObject: first]]);
  [table addTableColumn: column];
  [container addSubview: table];
  [column bind: NSValueBinding toObject: controller
    withKeyPath: @"arrangedObjects.name" options: nil];
  [tags bind: NSValueBinding toObject: controller
    withKeyPath: @"arrangedObjects.tags"
    options: [NSDictionary dictionaryWithObject: AUTORELEASE([ArrayLength new])
                                         forKey: NSValueTransformerBindingOption]];
  [table addTableColumn: tags];
  [table bind: NSSelectionIndexesBinding toObject: controller
    withKeyPath: @"selectionIndexes" options: nil];

  before = table->reloads;
  [controller setContent: [NSArray arrayWithObjects: first, second, nil]];
  [controller setSelectionIndexes: [NSIndexSet indexSetWithIndex: 1]];
  PASS(table->reloads == before && [table numberOfRows] == 2,
       "a detached table can report its current count without reloading");
  [window setContentView: container];
  PASS(table->reloads == before + 1 && [table selectedRow] == 1,
       "attachment refreshes the rows once and restores the current selection");
  PASS_EQUAL([table _objectValueForTableColumn: column row: 1], @"two",
       "the new row has the current bound value");
  PASS_EQUAL([table _objectValueForTableColumn: tags row: 1], [NSNumber numberWithInt: 2],
       "the transformer receives the array-valued property of one row");

  [container setHidden: YES];
  before = table->reloads;
  [controller setContent: [NSArray arrayWithObject: second]];
  [controller setSelectionIndexes: [NSIndexSet indexSetWithIndex: 0]];
  PASS(table->reloads == before, "a hidden ancestor suspends row updates");
  [container setHidden: NO];
  PASS(table->reloads == before + 1 && [table selectedRow] == 0,
       "unhiding refreshes the content and selection");
  [second setObject: @"updated" forKey: @"name"];
  PASS(table->reloads == before + 2, "visible rows receive live changes");

  [container removeFromSuperview];
  before = table->reloads;
  [controller setContent: [NSArray arrayWithObject: first]];
  PASS(table->reloads == before && [column infoForBinding: NSValueBinding] != nil,
       "detaching preserves the binding without reloading");
  [window setContentView: container];
  PASS_EQUAL([table _objectValueForTableColumn: column row: 0], @"one",
       "reattachment displays the replacement content");
  [controller setContent: [NSArray arrayWithObjects: first, second, nil]];
  [table setHidden: YES];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
     byExtendingSelection: NO];
  PASS([controller selectionIndex] == 1,
       "a hidden table's selection reaches the controller");
  [controller setSelectionIndexes: [NSIndexSet indexSetWithIndex: 0]];
  PASS([table selectedRow] == 0,
       "a hidden table follows the controller's selection");
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1]
     byExtendingSelection: NO];
  [table setHidden: NO];
  PASS([table selectedRow] == 1 && [controller selectionIndex] == 1,
       "showing the table keeps the selection made while hidden");

  detached = AUTORELEASE([[NSTableView alloc] initWithFrame: frame]);
  other = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  [detached addTableColumn: other];
  [other bind: NSValueBinding toObject: controller
    withKeyPath: @"arrangedObjects.name" options: nil];
  [detached bind: NSSelectionIndexesBinding toObject: controller
    withKeyPath: @"selectionIndexes" options: nil];
  PASS([detached selectedRow] == 1,
       "a table bound outside a window takes the controller's selection");
  PASS_RUNS([detached selectRowIndexes: [NSIndexSet indexSetWithIndex: 0]
               byExtendingSelection: NO],
       "a table that was never in a window can select its rows");
  PASS([detached selectedRow] == 0 && [controller selectionIndex] == 0,
       "its selection reaches the controller");
  [other unbind: NSValueBinding];
  [detached unbind: NSContentBinding];
  [detached unbind: NSSelectionIndexesBinding];

  [table setHidden: YES];
  [column unbind: NSValueBinding];
  [tags unbind: NSValueBinding];
  [table unbind: NSContentBinding];
  [table unbind: NSSelectionIndexesBinding];
  [table setHidden: NO];
  PASS([column infoForBinding: NSValueBinding] == nil,
       "a binding removed while hidden stays removed");
  END_SET("Table binding visibility")
  return 0;
}
