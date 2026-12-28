/* Equal paragraph styles have equal hashes, and the styles of different
   text table cells have different ones: attributed strings look their
   attributes up by hash, and TextMate gives each item of its menus a
   title laid out in a text table of its own. */
#include "Testing.h"

#import <Foundation/Foundation.h>
#import <AppKit/NSAttributedString.h>
#import <AppKit/NSParagraphStyle.h>
#import <AppKit/NSTextTable.h>

static NSAttributedString *
menuTitle(NSString *title)
{
  NSTextTable *table = AUTORELEASE([[NSTextTable alloc] init]);
  NSTextTableBlock *left = AUTORELEASE([[NSTextTableBlock alloc]
    initWithTable: table startingRow: 0 rowSpan: 1 startingColumn: 0 columnSpan: 1]);
  NSTextTableBlock *right = AUTORELEASE([[NSTextTableBlock alloc]
    initWithTable: table startingRow: 0 rowSpan: 1 startingColumn: 1 columnSpan: 1]);
  NSMutableParagraphStyle *leftStyle = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
  NSMutableParagraphStyle *rightStyle = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
  NSMutableAttributedString *string = AUTORELEASE([[NSMutableAttributedString alloc] init]);

  [table setNumberOfColumns: 2];
  [leftStyle setTextBlocks: [NSArray arrayWithObject: left]];
  [leftStyle setLineBreakMode: NSLineBreakByClipping];
  [rightStyle setTextBlocks: [NSArray arrayWithObject: right]];
  [rightStyle setAlignment: NSRightTextAlignment];
  [rightStyle setLineBreakMode: NSLineBreakByClipping];
  [string appendAttributedString: AUTORELEASE([[NSAttributedString alloc]
    initWithString: [title stringByAppendingString: @"\n"]
        attributes: [NSDictionary dictionaryWithObject: leftStyle
                                                forKey: NSParagraphStyleAttributeName]])];
  [string appendAttributedString: AUTORELEASE([[NSAttributedString alloc]
    initWithString: @"⌘K"
        attributes: [NSDictionary dictionaryWithObject: rightStyle
                                                forKey: NSParagraphStyleAttributeName]])];
  return string;
}

int main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  START_SET("NSParagraphStyle hash")

  NSMutableParagraphStyle *style = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
  NSTextTable *table = AUTORELEASE([[NSTextTable alloc] init]);
  NSTextTableBlock *block = AUTORELEASE([[NSTextTableBlock alloc]
    initWithTable: table startingRow: 0 rowSpan: 1 startingColumn: 0 columnSpan: 1]);
  NSTextTableBlock *other = AUTORELEASE([[NSTextTableBlock alloc]
    initWithTable: table startingRow: 0 rowSpan: 1 startingColumn: 0 columnSpan: 1]);
  NSMutableParagraphStyle *copy;

  [style setTextBlocks: [NSArray arrayWithObject: block]];
  [style setTailIndent: -12];
  copy = AUTORELEASE([style mutableCopy]);
  PASS([style isEqual: copy] && [style hash] == [copy hash],
    "equal styles have equal hashes");
  [copy setTextBlocks: [NSArray arrayWithObject: other]];
  PASS(![style isEqual: copy] && [style hash] != [copy hash],
    "the styles of different text blocks have different hashes");

  {
    NSMutableArray *titles = [NSMutableArray array];
    NSDate *start = [NSDate date];
    NSUInteger i;

    for (i = 0; i < 5000; i++)
      {
        [titles addObject: menuTitle([NSString stringWithFormat: @"Item %lu",
          (unsigned long)i])];
      }
    printf("made 5000 menu titles in %.2f s\n", -[start timeIntervalSinceNow]);
    PASS(-[start timeIntervalSinceNow] < 5.0,
      "menu titles in text tables of their own are made quickly");
  }

  END_SET("NSParagraphStyle hash")
  DESTROY(arp);
  return 0;
}
