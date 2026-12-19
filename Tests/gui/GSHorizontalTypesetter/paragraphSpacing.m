/* Also: paragraphSpacingBefore does the same before a paragraph, except at the
   top of the container, and U+2028 starts a line but not a paragraph.

   GSHorizontalTypesetter applies a paragraph's paragraphSpacing as vertical
   space after the paragraph: the line fragment that begins the following
   paragraph is pushed down by that amount.  This is checked by laying out two
   paragraphs and comparing the second paragraph's y origin with and without
   the spacing.  It used to be ignored.  The typesetter uses the font backend,
   so the set is skipped when the backend is unavailable.
*/
#include "Testing.h"

#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSGeometry.h>
#include <Foundation/NSValue.h>
#include <Foundation/NSDictionary.h>

#include <AppKit/NSApplication.h>
#include <AppKit/NSAttributedString.h>
#include <AppKit/NSFont.h>
#include <AppKit/NSTextStorage.h>
#include <AppKit/NSLayoutManager.h>
#include <AppKit/NSTextContainer.h>
#include <AppKit/NSParagraphStyle.h>
#include <AppKit/NSStringDrawing.h>
#include <AppKit/NSText.h>

/* Lays out two paragraphs with the given paragraph spacing and returns the
   y origin of the line fragment that starts the second paragraph. */
static CGFloat
secondParagraphY(CGFloat spacing)
{
  NSFont *font = [NSFont userFontOfSize: 12.0];
  NSMutableParagraphStyle *ps = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
  [ps setParagraphSpacing: spacing];
  NSDictionary *attrs = [NSDictionary dictionaryWithObjectsAndKeys:
    font, NSFontAttributeName, ps, NSParagraphStyleAttributeName, nil];

  NSTextStorage *ts = AUTORELEASE([[NSTextStorage alloc]
    initWithString: @"aaa\nbbb" attributes: attrs]);
  NSLayoutManager *lm = AUTORELEASE([[NSLayoutManager alloc] init]);
  [ts addLayoutManager: lm];
  NSTextContainer *tc = AUTORELEASE([[NSTextContainer alloc]
    initWithContainerSize: NSMakeSize(200, 1000)]);
  [tc setLineFragmentPadding: 0.0];
  [lm addTextContainer: tc];
  [lm glyphRangeForTextContainer: tc];

  /* Glyph 5 is in the second paragraph ("bbb" after the newline at index 3). */
  NSRange r;
  NSRect frag = [lm lineFragmentRectForGlyphAtIndex: 5 effectiveRange: &r];
  return frag.origin.y;
}

/* Lays out string with spacing before and after its paragraphs, and returns
   the fragment of the glyph. */
static NSRect
fragment(NSString *string, NSUInteger glyph, CGFloat before, CGFloat after)
{
  NSMutableParagraphStyle *ps = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
  NSDictionary *attrs;
  NSTextStorage *ts;
  NSLayoutManager *lm = AUTORELEASE([[NSLayoutManager alloc] init]);
  NSTextContainer *tc = AUTORELEASE([[NSTextContainer alloc]
    initWithContainerSize: NSMakeSize(200, 1000)]);

  [ps setParagraphSpacingBefore: before];
  [ps setParagraphSpacing: after];
  [ps setFirstLineHeadIndent: 30.0];
  [ps setHeadIndent: 10.0];
  attrs = [NSDictionary dictionaryWithObjectsAndKeys:
    [NSFont userFontOfSize: 12.0], NSFontAttributeName,
    ps, NSParagraphStyleAttributeName, nil];
  ts = AUTORELEASE([[NSTextStorage alloc] initWithString: string
                                              attributes: attrs]);
  [ts addLayoutManager: lm];
  [tc setLineFragmentPadding: 0.0];
  [lm addTextContainer: tc];
  [lm glyphRangeForTextContainer: tc];
  if (glyph == NSNotFound)
    {
      return [lm extraLineFragmentRect];
    }
  return [lm lineFragmentRectForGlyphAtIndex: glyph effectiveRange: NULL];
}

int
main(int argc, char **argv)
{
  START_SET("GSHorizontalTypesetter paragraphSpacing")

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

  NS_DURING
    {
      CGFloat none = secondParagraphY(0.0);
      CGFloat spaced = secondParagraphY(20.0);

      PASS(none > 0.0,
           "the second paragraph is below the first without extra spacing");
      PASS(spaced - none == 20.0,
           "paragraphSpacing pushes the next paragraph down by that amount");

      PASS(fragment(@"aaa\nbbb", 0, 20.0, 5.0).origin.y == 0.0,
           "there is no spacing before the first paragraph");
      PASS(fragment(@"aaa\nbbb", 5, 20.0, 5.0).origin.y
           - fragment(@"aaa\nbbb", 5, 0.0, 0.0).origin.y == 25.0,
           "paragraphSpacingBefore adds to the paragraphSpacing");
      PASS(fragment(@"aaa\n", NSNotFound, 20.0, 5.0).origin.y
           - fragment(@"aaa\n", NSNotFound, 0.0, 0.0).origin.y == 25.0,
           "the extra line fragment is spaced like a paragraph");

      {
        NSString *separated = [NSString stringWithFormat: @"aaa%Cbbb",
          (unichar)NSLineSeparatorCharacter];
        NSString *trailing = [NSString stringWithFormat: @"aaa%C",
          (unichar)NSLineSeparatorCharacter];
        NSRect first = fragment(separated, 0, 20.0, 5.0);
        NSRect second = fragment(separated, 5, 20.0, 5.0);

        PASS(second.origin.y == NSMaxY(first),
             "a line separator starts a line without paragraph spacing");
        PASS(first.origin.x == 30.0 && second.origin.x == 10.0,
             "the line after a separator has the headIndent");
        PASS(fragment(trailing, NSNotFound, 20.0, 5.0).origin.y
             == NSMaxY(first),
             "a trailing line separator gives an extra line fragment");
      }
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException]
        || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
        SKIP("No display available")
      else
        [localException raise];
    }
  NS_ENDHANDLER

  END_SET("GSHorizontalTypesetter paragraphSpacing")

  return 0;
}
