/* As in AppKit, a table made in code is view-based when its delegate makes
   its views, as TextMate's choosers do. A table from an archive keeps its
   mode: a cell-based one stays cell-based with such a delegate. */
#import "Testing.h"
#import <AppKit/AppKit.h>

@interface Views : NSObject
{
@public
  NSInteger made;
}
@end
@implementation Views
- (NSInteger) numberOfRowsInTableView: (NSTableView *)table { return 3; }
- (id) tableView: (NSTableView *)table objectValueForTableColumn: (NSTableColumn *)column
             row: (NSInteger)row
{
  return @"text";
}
- (NSView *) tableView: (NSTableView *)table viewForTableColumn: (NSTableColumn *)column
                   row: (NSInteger)row
{
  made++;
  NSTextField *field = AUTORELEASE([[NSTextField alloc] initWithFrame: NSMakeRect(0, 0, 100, 20)]);
  [field setStringValue: [NSString stringWithFormat: @"Row %ld", (long)row]];
  return field;
}
@end

static NSTableView *table(void)
{
  NSTableView *table = AUTORELEASE([[NSTableView alloc] initWithFrame: NSMakeRect(0, 0, 200, 100)]);
  [table addTableColumn: AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"])];
  [table setHeaderView: nil];
  return table;
}

static void show(NSTableView *table, Views *views)
{
  NSWindow *window = AUTORELEASE([[NSWindow alloc] initWithContentRect: NSMakeRect(0, 0, 200, 100)
    styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO]);
  [table setDataSource: views];
  [table setDelegate: views];
  [[window contentView] addSubview: table];
  [table reloadData];
  [table display];
}

int main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  START_SET("NSTableView view-based in code")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  Views *views = AUTORELEASE([Views new]);
  NSTableView *made = table();
  show(made, views);
  PASS(views->made > 0, "the delegate makes the views of a table made in code");
  PASS([[made subviews] count] > 0, "the table shows them");

  NSData *archive = [NSKeyedArchiver archivedDataWithRootObject: table()];
  NSTableView *decoded = [NSKeyedUnarchiver unarchiveObjectWithData: archive];
  Views *others = AUTORELEASE([Views new]);
  show(decoded, others);
  PASS(others->made == 0 && [[decoded subviews] count] == 0,
       "a cell-based table from an archive stays cell-based");

  END_SET("NSTableView view-based in code")
  DESTROY(arp);
  return 0;
}
