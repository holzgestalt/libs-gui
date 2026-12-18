#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSOutlineView.h>
#import <AppKit/NSTableColumn.h>
#import <GNUstepGUI/GSTheme.h>

@interface UpdatedOutline : NSOutlineView
- (void) setTestPeer: (id<GSNativeTableView>)peer;
@end

@implementation UpdatedOutline
- (void) setTestPeer: (id<GSNativeTableView>)peer
{
  ASSIGN(_nativeTableView, peer);
}
@end

@interface OutlineUpdatePeer : NSObject <GSNativeTableView>
{
@public
  NSUInteger changes;
  NSUInteger reloads;
  NSUInteger lastAnimation;
  BOOL lastInsert;
  id lastParent;
}
@end

@implementation OutlineUpdatePeer
- (BOOL) update { return YES; }
- (void) reloadData { reloads++; }
- (void) scrollRowToVisible: (NSInteger)row {}
- (void) invalidate {}
- (void) outlineItemsWillChangeAtIndexes: (NSIndexSet *)indexes
                              inParent: (id)parent
                             inserting: (BOOL)inserting
                        withAnimation: (NSUInteger)animationOptions
{
  changes++;
  lastParent = parent;
  lastInsert = inserting;
  lastAnimation = animationOptions;
}
@end

@interface UpdatedTree : NSObject
{
@public
  NSMutableArray *roots;
  NSMutableArray *children;
  NSUInteger reads;
}
@end

@implementation UpdatedTree
- (id) init
{
  self = [super init];
  if (self != nil)
    {
      roots = [[NSMutableArray alloc] initWithObjects: @"Group", @"After", nil];
      children = [[NSMutableArray alloc] initWithObjects: @"A", @"Branch", @"B", nil];
    }
  return self;
}
- (void) dealloc
{
  RELEASE(roots);
  RELEASE(children);
  [super dealloc];
}
- (NSArray *) childrenOfItem: (id)item
{
  if (item == nil) return roots;
  if ([item isEqual: @"Group"]) return children;
  if ([item isEqual: @"Branch"]) return [NSArray arrayWithObject: @"Leaf"];
  return [NSArray array];
}
- (NSInteger) outlineView: (NSOutlineView *)view numberOfChildrenOfItem: (id)item
{
  reads++;
  return [[self childrenOfItem: item] count];
}
- (id) outlineView: (NSOutlineView *)view child: (NSInteger)index ofItem: (id)item
{
  reads++;
  return [[self childrenOfItem: item] objectAtIndex: index];
}
- (BOOL) outlineView: (NSOutlineView *)view isItemExpandable: (id)item
{
  return [item isEqual: @"Group"] || [item isEqual: @"Branch"];
}
@end

int main(void)
{
  START_SET("NSOutlineView item updates")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
    else
      [localException raise];
  NS_ENDHANDLER

  UpdatedOutline *view = AUTORELEASE([[UpdatedOutline alloc]
    initWithFrame: NSMakeRect(0, 0, 200, 200)]);
  NSTableColumn *column = AUTORELEASE([[NSTableColumn alloc] initWithIdentifier: @"name"]);
  UpdatedTree *source = AUTORELEASE([[UpdatedTree alloc] init]);
  OutlineUpdatePeer *peer = AUTORELEASE([[OutlineUpdatePeer alloc] init]);

  [view addTableColumn: column];
  [view setOutlineTableColumn: column];
  [view setDataSource: source];
  [view expandItem: @"Group"];
  [view expandItem: @"Branch"];
  [view setTestPeer: peer];
  [view selectRowIndexes: [NSIndexSet indexSetWithIndex: [view rowForItem: @"B"]]
    byExtendingSelection: NO];

  [source->children removeObjectAtIndex: 0];
  [view removeItemsAtIndexes: [NSIndexSet indexSetWithIndex: 0] inParent: @"Group"
    withAnimation: NSTableViewAnimationSlideUp];
  PASS([view rowForItem: @"A"] == -1 && [[view itemAtRow: [view selectedRow]] isEqual: @"B"],
       "removing a sibling preserves the selected item");
  PASS([peer->lastParent isEqual: @"Group"] && !peer->lastInsert && peer->changes == 1
       && peer->lastAnimation == NSTableViewAnimationSlideUp && peer->reloads == 1,
       "the theme receives the removal and its animation options");

  NSUInteger reads = source->reads;
  NSUInteger reloads = peer->reloads;
  [view beginUpdates];
  [source->children removeObjectAtIndex: 0];
  [view removeItemsAtIndexes: [NSIndexSet indexSetWithIndex: 0] inParent: @"Group"
    withAnimation: NSTableViewAnimationSlideUp];
  [source->children addObject: @"Branch"];
  [view insertItemsAtIndexes: [NSIndexSet indexSetWithIndex: 1] inParent: @"Group"
    withAnimation: NSTableViewAnimationEffectGap];
  PASS(source->reads == reads && peer->reloads == reloads,
       "a batch defers data source reads and native reloads");
  [view endUpdates];
  PASS(peer->reloads == reloads + 1 && peer->lastInsert
       && peer->lastAnimation == NSTableViewAnimationEffectGap,
       "a batch refreshes the theme once with the requested update information");
  PASS([view childIndexForItem: @"Branch"] == 1 && [view isItemExpanded: @"Branch"]
       && [view rowForItem: @"Leaf"] == [view rowForItem: @"Branch"] + 1
       && [[view itemAtRow: [view selectedRow]] isEqual: @"B"],
       "reordering an expanded item preserves its descendants and selected items");

  [view collapseItem: @"Group"];
  [source->children insertObject: @"New" atIndex: 0];
  [view insertItemsAtIndexes: [NSIndexSet indexSetWithIndex: 0] inParent: @"Group"
    withAnimation: NSTableViewAnimationEffectGap];
  PASS([view numberOfRows] == 2, "inserting into a collapsed item keeps its children hidden");
  [view expandItem: @"Group"];
  PASS([view childIndexForItem: @"New"] == 0, "expanding a changed parent uses its updated children");

  [source->roots insertObject: @"Root" atIndex: 0];
  [view insertItemsAtIndexes: [NSIndexSet indexSetWithIndex: 0] inParent: nil
    withAnimation: NSTableViewAnimationEffectNone];
  PASS([[view itemAtRow: 0] isEqual: @"Root"], "a nil parent inserts at the root level");
  PASS_EXCEPTION(({ [view removeItemsAtIndexes: [NSIndexSet indexSetWithIndex: 99]
    inParent: @"Group" withAnimation: NSTableViewAnimationEffectNone]; }), NSRangeException,
    "an invalid child index is rejected");

  END_SET("NSOutlineView item updates")
  return 0;
}
