/* Coverage for the NSTextInputClient forms of text entry in NSTextView
 * (-insertText:replacementRange: and -firstRectForCharacterRange:actualRange:),
 * for a text container that overrides the line fragment method without
 * directions, and for lineHeightMultiple.  Layout uses the font backend, so
 * the sets are skipped when it is unavailable.
 */
#include "Testing.h"
#include <math.h>
#include <Foundation/NSAutoreleasePool.h>
#include <AppKit/AppKit.h>

#define SAME(a, b) (fabs((double)(a) - (double)(b)) < 0.01)

@interface RecordingTextView : NSTextView
{
@public
  int calls;
}
@end

@implementation RecordingTextView
- (void) insertText: (id)string replacementRange: (NSRange)range
{
  calls++;
  [super insertText: string replacementRange: range];
}
@end

/* Leaves 40 points free at the left, as for line numbers. */
@interface InsetContainer : NSTextContainer
@end

@implementation InsetContainer
- (NSRect) lineFragmentRectForProposedRect: (NSRect)proposed
                                   atIndex: (NSUInteger)index
                          writingDirection: (NSWritingDirection)direction
                             remainingRect: (NSRect *)remaining
{
  NSRect rect = [super lineFragmentRectForProposedRect: proposed
                                               atIndex: index
                                      writingDirection: direction
                                         remainingRect: remaining];
  rect.origin.x += 40;
  rect.size.width -= 40;
  return rect;
}
@end

static NSRect
firstLine(NSTextContainer *container, CGFloat multiple)
{
  NSMutableParagraphStyle *style = AUTORELEASE([NSMutableParagraphStyle new]);
  NSDictionary *attributes;
  NSTextStorage *storage;
  NSLayoutManager *manager = AUTORELEASE([NSLayoutManager new]);

  [style setLineHeightMultiple: multiple];
  attributes = [NSDictionary dictionaryWithObjectsAndKeys:
    [NSFont userFontOfSize: 12], NSFontAttributeName,
    style, NSParagraphStyleAttributeName, nil];
  storage = [[NSTextStorage alloc] initWithString: @"first\nsecond"
                                       attributes: attributes];
  AUTORELEASE(storage);
  [storage addLayoutManager: manager];
  [manager addTextContainer: container];
  return [manager lineFragmentRectForGlyphAtIndex: 0 effectiveRange: NULL];
}

int
main(int argc, char **argv)
{
  START_SET("text entry and layout")
    RecordingTextView *view;
    NSTextContainer *plain, *inset, *tall;
    NSRect one, two, rect;
    NSRange actual;

  NS_DURING
    {
      [NSApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name]
        isEqualToString: NSInternalInconsistencyException])
        SKIP("It looks like GNUstep backend is not yet installed")
    }
  NS_ENDHANDLER

    view = AUTORELEASE([[RecordingTextView alloc]
      initWithFrame: NSMakeRect(0, 0, 200, 100)]);
    [view insertText: @"hello world"];
    PASS(view->calls == 1,
      "-insertText: goes through -insertText:replacementRange:");
    PASS_EQUAL([view string], @"hello world", "the text is inserted");

    [view setSelectedRange: NSMakeRange(0, 5)];
    [view insertText: @"there" replacementRange: NSMakeRange(6, 5)];
    PASS_EQUAL([view string], @"hello there",
      "a given range is replaced instead of the selection");
    [view setSelectedRange: NSMakeRange(0, 5)];
    [view insertText: @"hi" replacementRange: NSMakeRange(NSNotFound, 0)];
    PASS_EQUAL([view string], @"hi there",
      "the selection is replaced without a range");
    [view insertText: @"!" replacementRange: NSMakeRange(8, 100)];
    PASS_EQUAL([view string], @"hi there!",
      "a range past the end is limited to the text");
    [view setEditable: NO];
    [view insertText: @"x" replacementRange: NSMakeRange(0, 1)];
    PASS_EQUAL([view string], @"hi there!",
      "text that can't be edited is left alone");

    rect = [view firstRectForCharacterRange: NSMakeRange(3, 0)
                                actualRange: &actual];
    PASS(rect.size.height > 0 && NSEqualRanges(actual, NSMakeRange(3, 0)),
      "an empty range has the rectangle of the insertion point");

    plain = AUTORELEASE([[NSTextContainer alloc]
      initWithSize: NSMakeSize(200, 1000)]);
    PASS(NSEqualSizes([plain size], NSMakeSize(200, 1000)),
      "-initWithSize: sets the size");
    inset = AUTORELEASE([[InsetContainer alloc]
      initWithSize: NSMakeSize(200, 1000)]);
    tall = AUTORELEASE([[NSTextContainer alloc]
      initWithSize: NSMakeSize(200, 1000)]);
    one = firstLine(plain, 0);
    two = firstLine(inset, 0);
    PASS(SAME(NSMinX(two), NSMinX(one) + 40) && SAME(NSMaxX(two), NSMaxX(one)),
      "the line fragments of an overridden container are used");
    two = firstLine(tall, 1.5);
    PASS(SAME(NSHeight(two), NSHeight(one) * 1.5),
      "lineHeightMultiple scales the line height");
  END_SET("text entry and layout")

  return 0;
}
