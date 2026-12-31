#import <AppKit/AppKit.h>
#import "Testing.h"

/* As in AppKit, a view-based table gives a new cell view its row's value:
   the data source's object value, or the row's object of bound content. */

@interface Source : NSObject
{
@public
  NSArray *values;
}
@end
@implementation Source
- (NSInteger) numberOfRowsInTableView: (NSTableView *)table
{
  return [values count];
}
- (id) tableView: (NSTableView *)table
  objectValueForTableColumn: (NSTableColumn *)column row: (NSInteger)row
{
  return [values objectAtIndex: row];
}
- (NSView *) tableView: (NSTableView *)table
    viewForTableColumn: (NSTableColumn *)column row: (NSInteger)row
{
  NSTextField *field = [table makeViewWithIdentifier: @"label" owner: self];
  if (field == nil)
    {
      field = AUTORELEASE([[NSTextField alloc] initWithFrame: NSZeroRect]);
      [field setIdentifier: @"label"];
    }
  return field;
}
@end

@interface CellViews : NSObject
@end
@implementation CellViews
- (NSView *) tableView: (NSTableView *)table
    viewForTableColumn: (NSTableColumn *)column row: (NSInteger)row
{
  return AUTORELEASE([[NSTableCellView alloc] initWithFrame: NSZeroRect]);
}
@end

int main(void)
{
  NSTableView *table;
  NSTableColumn *column;
  Source *source;
  NSTextField *field;
  NSArrayController *controller;
  NSDictionary *first, *second;
  CellViews *cells;

  START_SET("Cell view values")
  [NSApplication sharedApplication];

  table = AUTORELEASE([[NSTableView alloc] initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  [table addTableColumn: column];
  source = AUTORELEASE([Source new]);
  source->values = [NSArray arrayWithObjects: @"alpha", @"beta", nil];
  [table setDelegate: (id)source];
  [table setDataSource: (id)source];
  [table reloadData];
  field = [table viewAtColumn: 0 row: 1 makeIfNecessary: YES];
  PASS_EQUAL([field stringValue], @"beta",
             "a text field cell view shows the data source's value");
  source->values = [NSArray arrayWithObjects: @"gamma", @"delta", nil];
  [table reloadData];
  field = [table viewAtColumn: 0 row: 0 makeIfNecessary: YES];
  PASS_EQUAL([field stringValue], @"gamma", "reloading shows the new values");

  table = AUTORELEASE([[NSTableView alloc] initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  [table addTableColumn: column];
  first = [NSDictionary dictionaryWithObject: @"one" forKey: @"name"];
  second = [NSDictionary dictionaryWithObject: @"two" forKey: @"name"];
  controller = [[NSArrayController alloc] initWithContent:
    [NSArray arrayWithObjects: first, second, nil]];
  AUTORELEASE(controller);
  cells = AUTORELEASE([CellViews new]);
  [table setDelegate: (id)cells];
  [table bind: NSContentBinding toObject: controller
    withKeyPath: @"arrangedObjects" options: nil];
  [table reloadData];
  PASS([[table viewAtColumn: 0 row: 1 makeIfNecessary: YES] objectValue] == second,
       "an NSTableCellView of bound content has its row's object");
  [table unbind: NSContentBinding];
  END_SET("Cell view values")
  return 0;
}
