/* NSMenuItem keeps an attributed title as macOS does: setting it sets the
   title to its string, setting the title keeps it, and nil clears it but
   keeps the title.  It is copied, and kept by copies and keyed archives.
   Every assertion was checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSArchiver.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSKeyedArchiver.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSMenuItem.h>

int main(int argc, const char **argv)
{
  START_SET("NSMenuItem attributedTitle")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSMenuItem *item = AUTORELEASE([[NSMenuItem alloc]
    initWithTitle: @"Open" action: NULL keyEquivalent: @""]);
  NSMutableAttributedString *m;
  NSMenuItem *copy;
  NSData *data;

  PASS(item.attributedTitle == nil, "has no attributed title at first");

  m = AUTORELEASE([[NSMutableAttributedString alloc] initWithString: @"Bold"]);
  item.attributedTitle = m;
  PASS_EQUAL(item.title, @"Bold", "the title becomes its string");
  [m appendAttributedString: AUTORELEASE([[NSAttributedString alloc]
    initWithString: @"X"])];
  PASS_EQUAL(item.attributedTitle.string, @"Bold", "it is copied");

  item.title = @"New";
  PASS_EQUAL(item.attributedTitle.string, @"Bold",
    "setting the title keeps it");

  copy = AUTORELEASE([item copy]);
  PASS_EQUAL(copy.attributedTitle.string, @"Bold", "a copy keeps it");

  data = [NSKeyedArchiver archivedDataWithRootObject: item];
  copy = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS_EQUAL(copy.attributedTitle.string, @"Bold",
    "a keyed archive keeps it");

  item.attributedTitle = nil;
  PASS(item.attributedTitle == nil, "it can be cleared");
  PASS_EQUAL(item.title, @"New", "clearing it keeps the title");

  END_SET("NSMenuItem attributedTitle")
  return 0;
}
