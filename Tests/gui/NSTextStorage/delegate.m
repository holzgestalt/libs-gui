/* NSTextStorageDelegate is a protocol, as on macOS.  -processEditing
   calls textStorage:willProcessEditing:range:changeInLength: after the
   will-process notification and textStorage:didProcessEditing:... after
   the did-process one, with the edited mask, range and change in length.
   Every assertion was checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSString.h>
#import <AppKit/NSTextStorage.h>

@interface StorageDelegate : NSObject <NSTextStorageDelegate>
{
@public
  NSMutableArray *calls;
}
@end

@implementation StorageDelegate
- (id) init
{
  if ((self = [super init]) != nil)
    calls = [NSMutableArray new];
  return self;
}
- (void) dealloc
{
  RELEASE(calls);
  [super dealloc];
}
- (void) note: (NSNotification *)n
{
  [calls addObject: [n name]];
}
- (void) textStorage: (NSTextStorage *)s
  willProcessEditing: (NSTextStorageEditActions)mask
	       range: (NSRange)r
      changeInLength: (NSInteger)delta
{
  [calls addObject: [NSString stringWithFormat: @"will %lu %@ %ld",
    (unsigned long)mask, NSStringFromRange(r), (long)delta]];
}
- (void) textStorage: (NSTextStorage *)s
   didProcessEditing: (NSTextStorageEditActions)mask
	       range: (NSRange)r
      changeInLength: (NSInteger)delta
{
  [calls addObject: [NSString stringWithFormat: @"did %lu %@ %ld",
    (unsigned long)mask, NSStringFromRange(r), (long)delta]];
}
@end

int main(int argc, const char **argv)
{
  START_SET("NSTextStorage delegate protocol")

  NSTextStorage *s = AUTORELEASE([[NSTextStorage alloc]
    initWithString: @"hello"]);
  StorageDelegate *d = AUTORELEASE([StorageDelegate new]);
  NSArray *expected;

  PASS([StorageDelegate conformsToProtocol: @protocol(NSTextStorageDelegate)],
    "a class can conform to NSTextStorageDelegate");

  [s setDelegate: d];
  [[NSNotificationCenter defaultCenter] addObserver: d
    selector: @selector(note:) name: nil object: s];

  [s replaceCharactersInRange: NSMakeRange(1, 2) withString: @"XYZ"];
  expected = [NSArray arrayWithObjects:
    NSTextStorageWillProcessEditingNotification, @"will 2 {1, 3} 1",
    NSTextStorageDidProcessEditingNotification, @"did 2 {1, 3} 1", nil];
  PASS_EQUAL(d->calls, expected,
    "a character edit is reported after each notification");

  [d->calls removeAllObjects];
  [s beginEditing];
  [s replaceCharactersInRange: NSMakeRange(0, 1) withString: @""];
  [s addAttribute: @"k" value: @"v" range: NSMakeRange(3, 1)];
  [s endEditing];
  expected = [NSArray arrayWithObjects:
    NSTextStorageWillProcessEditingNotification, @"will 3 {0, 4} -1",
    NSTextStorageDidProcessEditingNotification, @"did 3 {0, 4} -1", nil];
  PASS_EQUAL(d->calls, expected,
    "a grouped edit reports both kinds of change once");

  [[NSNotificationCenter defaultCenter] removeObserver: d];
  [s setDelegate: nil];
  END_SET("NSTextStorage delegate protocol")
  return 0;
}
