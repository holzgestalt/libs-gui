/* A view controller commits and discards the editors that registered with
   it, as on macOS: TextMate's preferences window commits the shown pane
   before it switches to another one.
*/
#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSString.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSKeyValueBinding.h>
#include <AppKit/NSViewController.h>

@interface Editor : NSObject
{
@public
  BOOL accepts;
  int commits;
  int discards;
}
@end

@implementation Editor
- (BOOL) commitEditing
{
  commits++;
  return accepts;
}

- (void) discardEditing
{
  discards++;
}
@end

@interface CommitDelegate : NSObject
{
@public
  id editor;
  BOOL didCommit;
  void *context;
}
@end

@implementation CommitDelegate
- (void) editor: (id)anEditor didCommit: (BOOL)flag contextInfo: (void *)info
{
  editor = anEditor;
  didCommit = flag;
  context = info;
}
@end

int
main(int argc, char **argv)
{
  START_SET("NSViewController editing")

  NSViewController *vc;
  Editor *first, *second;
  CommitDelegate *delegate;

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

  vc = AUTORELEASE([[NSViewController alloc] initWithNibName: nil bundle: nil]);
  PASS([vc commitEditing], "a view controller without editors commits");
  PASS_RUNS([vc discardEditing], "a view controller without editors discards");

  first = AUTORELEASE([Editor new]);
  second = AUTORELEASE([Editor new]);
  first->accepts = YES;
  second->accepts = YES;
  [vc objectDidBeginEditing: first];
  [vc objectDidBeginEditing: second];
  PASS([vc commitEditing] && first->commits == 1 && second->commits == 1,
       "committing commits every editor");

  second->accepts = NO;
  PASS(![vc commitEditing], "committing fails when an editor fails");

  [vc discardEditing];
  PASS(first->discards == 1 && second->discards == 1,
       "discarding discards every editor");

  [vc objectDidEndEditing: second];
  PASS([vc commitEditing] && second->commits == 2,
       "an editor that ended editing is no longer committed");

  delegate = AUTORELEASE([CommitDelegate new]);
  [vc commitEditingWithDelegate: delegate
              didCommitSelector: @selector(editor:didCommit:contextInfo:)
                    contextInfo: (void *)vc];
  PASS(delegate->editor == vc && delegate->didCommit && delegate->context == (void *)vc,
       "the delegate learns that the view controller committed");

  END_SET("NSViewController editing")

  return 0;
}
