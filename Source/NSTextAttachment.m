/** <title>NSTextAttachment</title>

   <abstract>Classes to represent text attachments.</abstract>
   
   NSTextAttachment is used to represent text attachments. When inline, 
   text attachments appear as the value of the NSAttachmentAttributeName 
   attached to the special character NSAttachmentCharacter.
   
   NSTextAttachment uses an object obeying the NSTextAttachmentCell 
   protocol to get input from the user and to display an image.

   NSTextAttachmentCell is a simple subclass of NSCell which provides 
   the NSTextAttachment protocol.

   Copyright (C) 2000 Free Software Foundation, Inc.

   Author: Fred Kiefer <FredKiefer@gmx.de>
   Date: June 2000
   
   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the 
   Free Software Foundation, 51 Franklin Street, Fifth Floor, 
   Boston, MA 02110-1301, USA.
*/

#import <Foundation/NSCoder.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#import "AppKit/NSCell.h"
#import "AppKit/NSFileWrapper.h"
#import "AppKit/NSFileWrapperExtensions.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSLayoutManager.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSTextContainer.h"
#import "AppKit/NSTextAttachment.h"
#import "AppKit/NSTextView.h"
#import "UniformTypeIdentifiers/UTType.h"
#import "UniformTypeIdentifiers/UTCoreTypes.h"


@implementation NSTextAttachmentCell

- (void)drawWithFrame: (NSRect)cellFrame 
	       inView: (NSView *)controlView 
       characterIndex: (NSUInteger)charIndex
{
  //  cellFrame.origin.y -= cellFrame.size.height;
  [self drawWithFrame: cellFrame 
	inView: controlView];
}

- (void)drawWithFrame: (NSRect)cellFrame 
	       inView: (NSView *)controlView 
       characterIndex: (NSUInteger)charIndex
	layoutManager: (NSLayoutManager *)layoutManager
{
  [self drawWithFrame: cellFrame 
	inView: controlView
	characterIndex: charIndex];
}

- (NSPoint)cellBaselineOffset
{
  return NSZeroPoint;
}

- (NSRect)cellFrameForTextContainer: (NSTextContainer *)textContainer 
	       proposedLineFragment: (NSRect)lineFrag
		      glyphPosition: (NSPoint)position 
		     characterIndex: (NSUInteger)charIndex
{
  NSRect aRect;
  
  aRect.origin = [self cellBaselineOffset];
  aRect.size = [self cellSize];
  return aRect;
}

- (BOOL)wantsToTrackMouse
{
  return YES;
}

- (BOOL)wantsToTrackMouseForEvent: (NSEvent *)theEvent 
			   inRect: (NSRect)cellFrame 
			   ofView: (NSView *)controlView
		 atCharacterIndex: (NSUInteger)charIndex
{
  return [self wantsToTrackMouse];
}

- (BOOL)trackMouse: (NSEvent *)theEvent 
	    inRect: (NSRect)cellFrame 
	    ofView: (NSView *)controlView 
      untilMouseUp: (BOOL)flag
{
  if ([controlView respondsToSelector: @selector(delegate)])
    {
      NSTextView *textView = (NSTextView*)controlView;
      id delegate = [textView delegate];
      NSEventType type = [theEvent type];
      
      if (type == NSLeftMouseUp)
        {
	  if ([theEvent clickCount] == 2)
	    {
	      if (delegate != nil && [delegate respondsToSelector: 
		@selector(textView:doubleClickedOnCell:inRect:)])
	        {
		  [delegate textView: textView 
			    doubleClickedOnCell: self 
			    inRect: cellFrame];
		  return YES;
		}
	    }
	  else
	    {
	      if (delegate != nil && [delegate respondsToSelector: 
		@selector(textView:clickedOnCell:inRect:)])
	        {
		  [delegate textView: textView 
			    clickedOnCell: self 
			    inRect: cellFrame];
		  return YES;
		}
	    }
	}
      else if (type == NSLeftMouseDragged)
        {
	  if (delegate != nil && [delegate respondsToSelector: 
	    @selector(textView:draggedCell:inRect:event:)])
	    {
	      [delegate textView: textView 
			draggedCell: self 
			inRect: cellFrame
			event: theEvent];
	      return YES;
	    }
	}
    }
     
  return [super trackMouse: theEvent 
		inRect: cellFrame 
		ofView: controlView 
		untilMouseUp: flag];
}

- (BOOL)trackMouse: (NSEvent *)theEvent 
	    inRect: (NSRect)cellFrame 
	    ofView: (NSView *)controlView
  atCharacterIndex: (NSUInteger)charIndex 
      untilMouseUp: (BOOL)flag
{
  if ([controlView respondsToSelector: @selector(delegate)])
    {
      NSTextView *textView = (NSTextView*)controlView;
      id delegate = [textView delegate];
      NSEventType type = [theEvent type];
      
      if (type == NSLeftMouseDown)
        { 
	  if ([theEvent clickCount] == 2)
	    {
              if (delegate != nil)
                {
                  if ([delegate respondsToSelector: 
                    @selector(textView:doubleClickedOnCell:inRect:atIndex:)])
                    {
                      [delegate textView: textView 
                                doubleClickedOnCell: self 
                                inRect: cellFrame
                                atIndex: charIndex];
                      return YES;
                    }
                  else if ([delegate respondsToSelector: 
                    @selector(textView:doubleClickedOnCell:inRect:)])
                    {
                      [delegate textView: textView 
                                doubleClickedOnCell: self 
                                inRect: cellFrame];
                      return YES;
                    }
                }
	    }
	  else
	    {
              if (delegate != nil)
                {
                  if ([delegate respondsToSelector: 
                    @selector(textView:clickedOnCell:inRect:atIndex:)])
                    {
                      [delegate textView: textView 
                                clickedOnCell: self 
                                inRect: cellFrame
                                atIndex: charIndex];
                      return YES;
                    }
                  else if ([delegate respondsToSelector: 
                    @selector(textView:clickedOnCell:inRect:)])
                    {
                      [delegate textView: textView 
                                clickedOnCell: self 
                                inRect: cellFrame];
                      return YES;
                    }
                }
	    }
	}
      else if (type == NSLeftMouseDragged)
        {
	  if (delegate != nil && [delegate respondsToSelector: 
	    @selector(textView:draggedCell:inRect:event:atIndex:)])
	    {
	      [delegate textView: textView 
			draggedCell: self 
			inRect: cellFrame
			event: theEvent
			atIndex: charIndex];
	      return YES;
	    }
	}
    }
  
  return [self trackMouse: theEvent 
	       inRect: cellFrame 
	       ofView: controlView 
	       untilMouseUp: flag];
}

- (void)setAttachment: (NSTextAttachment *)anObject
{
  // Do not retain the attachment
  _attachment = anObject;
}

- (NSTextAttachment *)attachment
{
  return _attachment;
}

//FIXME: I had to add those methods to keep the compiler quite. 
// This are already defined on the super class and should be taken from there.

- (NSSize)cellSize
{
  return [super cellSize];
}

- (void)highlight: (BOOL)flag 
	withFrame: (NSRect)cellFrame 
	   inView: (NSView *)controlView
{
  [super highlight: flag 
	 withFrame: cellFrame 
	 inView: controlView];
}

- (void)drawWithFrame: (NSRect)cellFrame inView: (NSView *)controlView
{
  [super drawWithFrame: cellFrame inView: controlView];
}

@end


/*
 * The cell of an attachment that has none of its own: it asks the attachment
 * for its bounds and image, and is an ordinary cell if there are none (e.g.
 * showing the icon of a file wrapper).
 */
@interface GSTextAttachmentDefaultCell : NSTextAttachmentCell
@end

@implementation GSTextAttachmentDefaultCell

- (Class) classForCoder
{
  return [NSTextAttachmentCell class];
}

- (NSRect) cellFrameForTextContainer: (NSTextContainer *)textContainer
		proposedLineFragment: (NSRect)lineFrag
		       glyphPosition: (NSPoint)position
		      characterIndex: (NSUInteger)charIndex
{
  NSRect bounds = NSZeroRect;

  if (_attachment != nil)
    {
      bounds = [_attachment attachmentBoundsForTextContainer: textContainer
					proposedLineFragment: lineFrag
					       glyphPosition: position
					      characterIndex: charIndex];
    }
  if (NSIsEmptyRect(bounds))
    {
      return [super cellFrameForTextContainer: textContainer
			 proposedLineFragment: lineFrag
				glyphPosition: position
			       characterIndex: charIndex];
    }
  return bounds;
}

- (void) drawWithFrame: (NSRect)cellFrame
		inView: (NSView *)controlView
	characterIndex: (NSUInteger)charIndex
	 layoutManager: (NSLayoutManager *)layoutManager
{
  NSTextContainer *container = nil;
  NSImage *image;

  if (layoutManager != nil)
    {
      NSUInteger glyph = [layoutManager
	glyphRangeForCharacterRange: NSMakeRange(charIndex, 1)
	       actualCharacterRange: NULL].location;

      container = [layoutManager textContainerForGlyphAtIndex: glyph
					       effectiveRange: NULL];
    }
  image = [_attachment imageForBounds: cellFrame
			textContainer: container
		       characterIndex: charIndex];
  if (image == nil)
    {
      [super drawWithFrame: cellFrame
		    inView: controlView
	    characterIndex: charIndex
	     layoutManager: layoutManager];
      return;
    }
  [image drawInRect: cellFrame
	   fromRect: NSZeroRect
	  operation: NSCompositeSourceOver
	   fraction: 1.0
     respectFlipped: YES
	      hints: nil];
}

@end


@implementation NSTextAttachment

- (id) init
{
  return [self initWithFileWrapper: nil];
}

/* Replaces the cell. The old one doesn't retain the attachment, so it must not
   keep pointing to it. */
- (void) _setCell: (id <NSTextAttachmentCell>)cell explicitly: (BOOL)flag
{
  if (_cell != cell
    && [_cell respondsToSelector: @selector(attachment)]
    && [_cell attachment] == self
    && [_cell respondsToSelector: @selector(setAttachment:)])
    {
      [_cell setAttachment: nil];
    }
  ASSIGN(_cell, cell);
  _taflags.cell_explicitly_set = flag;
  if ([_cell respondsToSelector: @selector(setAttachment:)])
    {
      [_cell setAttachment: self];
    }
}

- (void) _useDefaultCell
{
  GSTextAttachmentDefaultCell *cell;

  cell = [[GSTextAttachmentDefaultCell alloc] init];
  [self _setCell: cell explicitly: NO];
  RELEASE(cell);
}

- (void) dealloc
{
  [self _setCell: nil explicitly: NO];
  DESTROY(_fileWrapper);
  DESTROY(_image);
  DESTROY(_contentsImage);
  DESTROY(_contents);
  DESTROY(_fileType);
  [super dealloc];
}

- (id) initWithFileWrapper: (NSFileWrapper *)fileWrapper
{
  self = [super init];
  if (self != nil)
    {
      [self _useDefaultCell];
      [self setFileWrapper: fileWrapper];
    }
  return self;
}

- (id) initWithData: (NSData *)contentData ofType: (NSString *)uti
{
  self = [self initWithFileWrapper: nil];
  if (self != nil)
    {
      ASSIGNCOPY(_contents, contentData);
      ASSIGNCOPY(_fileType, uti);
    }
  return self;
}

- (void)setFileWrapper: (NSFileWrapper *)fileWrapper
{
  ASSIGN(_fileWrapper, fileWrapper);
  DESTROY(_image);
  DESTROY(_contentsImage);
  DESTROY(_contents);
  DESTROY(_fileType);
  // Reset the cell, so it shows the new attachment
  if ([_cell respondsToSelector: @selector(setAttachment:)] == YES)
    {
      [_cell setAttachment: self];
    }
  if (_taflags.cell_explicitly_set == 0)
    {
      if (fileWrapper != nil)
        {
          NSImage *icon = nil;
          NSString *fileName = [fileWrapper filename];
          
          if (fileName != nil)
            {
              // Try to set the image to the file wrapper content
              icon = [[NSImage alloc] initByReferencingFile: fileName];
            }
          if (icon == nil)
            icon = RETAIN([fileWrapper icon]);
          
          [(NSTextAttachmentCell*)_cell setImage: icon];
          RELEASE(icon);
        }
    }
}

- (NSFileWrapper *)fileWrapper
{
  if (_fileWrapper == nil)
    {
      /* Make one from the contents or the image, e.g. for writing RTFD. */
      NSData *data = nil;
      NSString *extension = nil;

      if (_contents != nil && _fileType != nil)
        {
          data = _contents;
          extension = [[UTType typeWithIdentifier: _fileType]
            preferredFilenameExtension];
        }
      else if (_image != nil)
        {
          data = [_image TIFFRepresentation];
          extension = @"tiff";
        }
      if (data != nil)
        {
          NSString *name = @"Attachment";

          if ([extension length] > 0)
            {
              name = [name stringByAppendingPathExtension: extension];
            }
          _fileWrapper = [[NSFileWrapper alloc]
            initRegularFileWithContents: data];
          [_fileWrapper setPreferredFilename: name];
        }
    }
  return _fileWrapper;
}

- (NSData *) contents
{
  return _contents;
}

- (void) setContents: (NSData *)contents
{
  ASSIGNCOPY(_contents, contents);
  DESTROY(_image);
  DESTROY(_contentsImage);
  DESTROY(_fileWrapper);
}

- (NSString *) fileType
{
  return _fileType;
}

- (void) setFileType: (NSString *)uti
{
  ASSIGNCOPY(_fileType, uti);
  DESTROY(_image);
  DESTROY(_contentsImage);
  DESTROY(_fileWrapper);
}

- (NSImage *) image
{
  return _image;
}

- (void) setImage: (NSImage *)image
{
  ASSIGN(_image, image);
  DESTROY(_contentsImage);
  DESTROY(_contents);
  DESTROY(_fileType);
  DESTROY(_fileWrapper);
  [self _useDefaultCell];
}

- (NSRect) bounds
{
  return _bounds;
}

- (void) setBounds: (NSRect)bounds
{
  _bounds = bounds;
}

/* The image, or one for the contents: the image they hold or else the icon of
   their type. Nil for an attachment with a file wrapper, whose icon is in the
   cell. */
- (NSImage *) _displayedImage
{
  if (_image != nil)
    {
      return _image;
    }
  if (_contentsImage == nil && _contents != nil)
    {
      _contentsImage = [[NSImage alloc] initWithData: _contents];
      if (_contentsImage == nil)
        {
          ASSIGN(_contentsImage, [[self fileWrapper] icon]);
        }
    }
  return _contentsImage;
}

- (NSImage *) imageForBounds: (NSRect)imageBounds
	       textContainer: (NSTextContainer *)textContainer
	      characterIndex: (NSUInteger)charIndex
{
  return [self _displayedImage];
}

- (NSRect) attachmentBoundsForTextContainer: (NSTextContainer *)textContainer
		       proposedLineFragment: (NSRect)lineFrag
			      glyphPosition: (NSPoint)position
			     characterIndex: (NSUInteger)charIndex
{
  NSRect bounds = _bounds;

  if (NSEqualRects(bounds, NSZeroRect))
    {
      NSImage *image = [self _displayedImage];

      if (image != nil)
        {
          bounds.size = [image size];
        }
    }
  return bounds;
}

- (id <NSTextAttachmentCell>)attachmentCell
{
  return _cell;
}

- (void)setAttachmentCell: (id <NSTextAttachmentCell>)cell
{
  [self _setCell: cell explicitly: YES];
}

/*
 * NSCoding protocol
 */
- (void) encodeWithCoder: (NSCoder*)aCoder
{
  if ([aCoder allowsKeyedCoding])
    {
      /* The wrapper made from the contents or the image isn't encoded. */
      if (_image == nil && _contents == nil)
        {
          [aCoder encodeObject: _fileWrapper forKey: @"NSFileWrapper"];
        }
      if (_cell != nil
        && (_taflags.cell_explicitly_set || (_image == nil && _contents == nil)))
        {
          [aCoder encodeObject: _cell forKey: @"NSCell"];
        }
      if (_image != nil)
        {
          [aCoder encodeObject: _image forKey: @"GSImage"];
        }
      if (_contents != nil)
        {
          [aCoder encodeObject: _contents forKey: @"GSContents"];
        }
      if (_fileType != nil)
        {
          [aCoder encodeObject: _fileType forKey: @"GSFileType"];
        }
      if (!NSEqualRects(_bounds, NSZeroRect))
        {
          [aCoder encodeRect: _bounds forKey: @"GSBounds"];
        }
    }
  else
    {
      [aCoder encodeObject: _fileWrapper];
      [aCoder encodeObject: _cell];
    }
}

- (id) initWithCoder: (NSCoder*)aDecoder
{
  if ([aDecoder allowsKeyedCoding])
    {
      [self _useDefaultCell];
      [self setFileWrapper: [aDecoder decodeObjectForKey: @"NSFileWrapper"]];
      if ([aDecoder containsValueForKey: @"GSImage"])
        {
          ASSIGN(_image, [aDecoder decodeObjectForKey: @"GSImage"]);
        }
      if ([aDecoder containsValueForKey: @"GSContents"])
        {
          ASSIGNCOPY(_contents, [aDecoder decodeObjectForKey: @"GSContents"]);
        }
      if ([aDecoder containsValueForKey: @"GSFileType"])
        {
          ASSIGNCOPY(_fileType, [aDecoder decodeObjectForKey: @"GSFileType"]);
        }
      if ([aDecoder containsValueForKey: @"GSBounds"])
        {
          _bounds = [aDecoder decodeRectForKey: @"GSBounds"];
        }
      if ([aDecoder containsValueForKey: @"NSCell"])
        {
          [self setAttachmentCell: [aDecoder decodeObjectForKey: @"NSCell"]];
        }
    }
  else
    {
      [aDecoder decodeValueOfObjCType: @encode(id) at: &_fileWrapper];
      [aDecoder decodeValueOfObjCType: @encode(id) at: &_cell];
      
      // Reconnect the cell, so the cell does not have to store the attachment
      if ([_cell respondsToSelector: @selector(setAttachment:)] == YES)
	{
	  [_cell setAttachment: self];
	}
    }
  return self;
}

@end
