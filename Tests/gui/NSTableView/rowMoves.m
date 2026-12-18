#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableView.h>
#import <GNUstepGUI/GSTheme.h>

@interface MovingTable : NSTableView
- (void) setTestPeer: (id<GSNativeTableView>)peer;
@end

@implementation MovingTable
- (void) setTestPeer: (id<GSNativeTableView>)peer
{
  ASSIGN(_nativeTableView, peer);
}
@end

@interface MovePeer : NSObject <GSNativeTableView>
{
@public
  NSTableView *table;
  BOOL handlesMove;
  NSInteger moves;
  NSInteger reloads;
  NSInteger oldRow;
  NSInteger newRow;
  NSIndexSet *selection;
}
@end

@implementation MovePeer
- (BOOL) update { return YES; }
- (void) reloadData { reloads++; }
- (void) scrollRowToVisible: (NSInteger)row {}
- (void) invalidate {}
- (void) dealloc
{
  RELEASE(selection);
  [super dealloc];
}
- (BOOL) moveRowAtIndex: (NSInteger)oldIndex toIndex: (NSInteger)newIndex
{
  moves++;
  oldRow = oldIndex;
  newRow = newIndex;
  ASSIGN(selection, [table selectedRowIndexes]);
  return handlesMove;
}
@end

@interface MoveSource : NSObject
{
@public
  NSMutableArray *values;
}
@end

@implementation MoveSource
- (id) init
{
  self = [super init];
  if (self != nil)
    values = [[NSMutableArray alloc] initWithObjects: @"A", @"B", @"C", @"D", @"E", nil];
  return self;
}
- (void) dealloc
{
  RELEASE(values);
  [super dealloc];
}
- (NSInteger) numberOfRowsInTableView: (NSTableView *)table
{
  return [values count];
}
- (id) tableView: (NSTableView *)table objectValueForTableColumn: (NSTableColumn *)col
            row: (NSInteger)row
{
  return [values objectAtIndex: row];
}
@end

static void
moveRow(MovingTable *table, MoveSource *source, NSInteger from, NSInteger to)
{
  id value = RETAIN([source->values objectAtIndex: from]);
  [source->values removeObjectAtIndex: from];
  [source->values insertObject: value atIndex: to];
  RELEASE(value);
  [table moveRowAtIndex: from toIndex: to];
}

int main(void)
{
  START_SET("NSTableView row moves")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
    else
      [localException raise];
  NS_ENDHANDLER

  MovingTable *table = AUTORELEASE([[MovingTable alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 200)]);
  NSTableColumn *column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"text"]);
  MoveSource *source = AUTORELEASE([[MoveSource alloc] init]);
  MovePeer *peer = AUTORELEASE([[MovePeer alloc] init]);

  [table addTableColumn: column];
  [table setDataSource: source];
  [table setAllowsMultipleSelection: YES];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 1] byExtendingSelection: NO];
  [table selectRowIndexes: [NSIndexSet indexSetWithIndex: 3] byExtendingSelection: YES];
  peer->table = table;
  peer->handlesMove = YES;
  [table setTestPeer: peer];

  moveRow(table, source, 1, 4);
  PASS(peer->moves == 1 && peer->oldRow == 1 && peer->newRow == 4 && peer->reloads == 0,
       "a native theme peer receives a row move without a reload");
  PASS([peer->selection containsIndex: 2] && [peer->selection containsIndex: 4]
       && [peer->selection count] == 2 && [table selectedRow] == 2,
       "selection follows the original items before the peer moves them");

  [table beginUpdates];
  moveRow(table, source, 3, 0);
  [table beginUpdates];
  moveRow(table, source, 4, 2);
  [table endUpdates];
  [table endUpdates];
  PASS(peer->moves == 3 && peer->reloads == 0 && [table selectedRow] == 4
       && [[table selectedRowIndexes] containsIndex: 2],
       "nested row moves retain their theme handling and selection order");

  [table moveRowAtIndex: 2 toIndex: 2];
  PASS(peer->moves == 3 && peer->reloads == 0, "moving a row to itself does nothing");

  peer->handlesMove = NO;
  moveRow(table, source, 2, 0);
  PASS(peer->reloads == 1 && [table numberOfRows] == 5
       && [[table selectedRowIndexes] containsIndex: 0],
       "a theme which declines a row move uses the ordinary reload path");

  END_SET("NSTableView row moves")
  return 0;
}
