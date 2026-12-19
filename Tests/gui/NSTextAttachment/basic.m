/* Coverage for NSTextAttachment: the default attachment cell, the file
 * wrapper round-trip, and the attachment cell round-trip with its back
 * reference to the attachment.  Setting a file wrapper reaches the file
 * icon, so the set uses the backend and is skipped when it is unavailable.
 */
#include "Testing.h"
#include <Foundation/Foundation.h>
#include <AppKit/NSApplication.h>
#include <AppKit/NSAttributedString.h>
#include <AppKit/NSBitmapImageRep.h>
#include <AppKit/NSGraphics.h>
#include <AppKit/NSImage.h>
#include <AppKit/NSTextAttachment.h>

/* Fits its image into the line. */
@interface FittingAttachment : NSTextAttachment
@end

@implementation FittingAttachment
- (NSRect) attachmentBoundsForTextContainer: (NSTextContainer *)textContainer
                       proposedLineFragment: (NSRect)lineFrag
                              glyphPosition: (NSPoint)position
                             characterIndex: (NSUInteger)charIndex
{
  return NSMakeRect(0, -2, lineFrag.size.width, 7);
}
@end

static NSRect
cellFrame(NSTextAttachment *a)
{
  return [[a attachmentCell] cellFrameForTextContainer: nil
                                  proposedLineFragment: NSMakeRect(0, 0, 100, 20)
                                         glyphPosition: NSZeroPoint
                                        characterIndex: 0];
}

int
main(int argc, char **argv)
{
  START_SET("NSTextAttachment")

  NSData *data = [@"hello" dataUsingEncoding: NSUTF8StringEncoding];
  NSFileWrapper *fw = AUTORELEASE([[NSFileWrapper alloc]
    initRegularFileWithContents: data]);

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

  {
    NSTextAttachment *a = AUTORELEASE([[NSTextAttachment alloc]
      initWithFileWrapper: nil]);

    PASS([a fileWrapper] == nil, "an attachment with no wrapper has none");
    PASS([(id)[a attachmentCell] isKindOfClass: [NSTextAttachmentCell class]],
         "an attachment has a text attachment cell by default");
  }

  {
    NSTextAttachment *a = AUTORELEASE([[NSTextAttachment alloc]
      initWithFileWrapper: fw]);

    PASS([a fileWrapper] == fw, "initWithFileWrapper: stores the wrapper");
    PASS([(id)[a attachmentCell] isKindOfClass: [NSTextAttachmentCell class]],
         "an attachment from a wrapper still has a cell");
  }

  {
    NSTextAttachment *a = AUTORELEASE([[NSTextAttachment alloc] init]);

    [a setFileWrapper: fw];
    PASS([a fileWrapper] == fw, "setFileWrapper: round trips");
  }

  {
    NSTextAttachment *a = AUTORELEASE([[NSTextAttachment alloc] init]);
    NSTextAttachmentCell *cell = AUTORELEASE([[NSTextAttachmentCell alloc] init]);

    [a setAttachmentCell: cell];
    PASS([a attachmentCell] == cell, "setAttachmentCell: round trips");
    PASS([cell attachment] == a,
         "setAttachmentCell: points the cell back at the attachment");
  }

  {
    NSBitmapImageRep *rep = AUTORELEASE([[NSBitmapImageRep alloc]
      initWithBitmapDataPlanes: NULL pixelsWide: 20 pixelsHigh: 10
      bitsPerSample: 8 samplesPerPixel: 4 hasAlpha: YES isPlanar: NO
      colorSpaceName: NSDeviceRGBColorSpace bytesPerRow: 0 bitsPerPixel: 0]);
    NSData *tiff = [rep TIFFRepresentation];
    NSImage *image = AUTORELEASE([[NSImage alloc]
      initWithSize: NSMakeSize(16, 12)]);
    NSTextAttachment *a = AUTORELEASE([[NSTextAttachment alloc]
      initWithData: nil ofType: @"public.tiff"]);

    PASS([a image] == nil && [a contents] == nil && [a fileWrapper] == nil,
         "an attachment without data is empty");
    PASS([[a fileType] isEqual: @"public.tiff"], "the file type is stored");

    [a setContents: tiff];
    PASS([[a contents] isEqual: tiff] && [a image] == nil,
         "setContents: stores the data and sets no image");
    PASS(NSEqualRects(cellFrame(a), NSMakeRect(0, 0, 20, 10)),
         "the contents' image gives the layout size");
    PASS([[[a fileWrapper] regularFileContents] isEqual: tiff],
         "the file wrapper is made from the contents");

    [a setImage: image];
    PASS([a image] == image && [a contents] == nil && [a fileType] == nil,
         "setImage: replaces the contents");
    PASS([a imageForBounds: NSZeroRect textContainer: nil characterIndex: 0]
         == image, "imageForBounds:... returns the image");
    PASS(NSEqualRects(cellFrame(a), NSMakeRect(0, 0, 16, 12)),
         "the image gives the layout size");
    [a setBounds: NSMakeRect(0, -4, 40, 30)];
    PASS(NSEqualRects(cellFrame(a), NSMakeRect(0, -4, 40, 30)),
         "the bounds override the image size");

    [a setFileWrapper: fw];
    PASS([a image] == nil && [a fileWrapper] == fw,
         "setFileWrapper: replaces the image");

    a = AUTORELEASE([[FittingAttachment alloc] init]);
    [a setImage: image];
    PASS(NSEqualRects(cellFrame(a), NSMakeRect(0, -2, 100, 7)),
         "a subclass can override the layout bounds");
  }

  END_SET("NSTextAttachment")

  return 0;
}
