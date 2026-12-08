/* NSMarkedClauseSegmentAttributeName is declared and has the value it has
   on macOS.  Checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSString.h>
#import <AppKit/NSAttributedString.h>

int main(int argc, const char **argv)
{
  START_SET("NSMarkedClauseSegmentAttributeName")

  PASS_EQUAL(NSMarkedClauseSegmentAttributeName, @"NSMarkedClauseSegment",
    "NSMarkedClauseSegmentAttributeName has macOS's value");

  END_SET("NSMarkedClauseSegmentAttributeName")
  return 0;
}
