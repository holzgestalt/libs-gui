/** <title>NSTokenFieldCell</title>

   <abstract>Cell class for the token field entry control</abstract>

   Copyright (C) 2008 Free Software Foundation, Inc.

   Author: Gregory Casamento <greg.casamento@gmail.com>
   Date: July 2008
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

#include "config.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSCharacterSet.h>
#import "AppKit/NSAttributedString.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSControl.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSFont.h"
#import "AppKit/NSMenu.h"
#import "AppKit/NSStringDrawing.h"
#import "AppKit/NSTextAttachment.h"
#import "AppKit/NSTextStorage.h"
#import "AppKit/NSTextView.h"
#import "AppKit/NSTokenField.h"
#import "AppKit/NSTokenFieldCell.h"

@interface NSTokenFieldCell (GSTokens)
- (NSAttributedString *) _attributedStringForObjects: (NSArray *)objects;
- (NSArray *) _objectsFromAttributedString: (NSAttributedString *)string;
- (NSString *) _displayStringForRepresentedObject: (id)object;
- (id) _representedObjectForEditingString: (NSString *)string;
- (NSArray *) _shouldAddObjects: (NSArray *)objects atIndex: (NSUInteger)index;
- (BOOL) _hasMenuForRepresentedObject: (id)object;
- (NSMenu *) _menuForRepresentedObject: (id)object;
- (NSTokenStyle) _styleForRepresentedObject: (id)object;
@end

/* A token in the field editor and in the cell's contents: an attachment
 * cell that draws its object's display string in a box, and shows the
 * object's menu when it is clicked. */
@interface GSTokenAttachmentCell : NSTextAttachmentCell
{
  @public
  NSTokenFieldCell *owner;       // not retained
  NSString *title;
  NSFont *font;
  NSTokenStyle style;
  BOOL hasMenu;
}
@end

@implementation GSTokenAttachmentCell

- (void) dealloc
{
  RELEASE(title);
  RELEASE(font);
  [super dealloc];
}

- (NSDictionary *) _titleAttributesSelected: (BOOL)selected
{
  NSColor *color = [NSColor labelColor];

  if (selected && style != NSTokenStyleNone)
    {
      color = [NSColor alternateSelectedControlTextColor];
    }
  return [NSDictionary dictionaryWithObjectsAndKeys:
                         font, NSFontAttributeName,
                       color, NSForegroundColorAttributeName, nil];
}

- (CGFloat) _padding
{
  return style == NSTokenStyleNone ? 1 : 3;
}

- (NSSize) cellSize
{
  NSSize size = [title sizeWithAttributes: [self _titleAttributesSelected: NO]];

  size.width = ceil(size.width) + 2 * [self _padding] + (hasMenu ? 8 : 0) + 2;
  size.height = ceil([font ascender] - [font descender]);
  return size;
}

- (NSPoint) cellBaselineOffset
{
  return NSMakePoint(0, floor([font descender]));
}

- (void) drawWithFrame: (NSRect)cellFrame
                inView: (NSView *)controlView
              selected: (BOOL)selected
{
  NSRect box = NSInsetRect(cellFrame, 1.5, 0.5);
  NSDictionary *attributes = [self _titleAttributesSelected: selected];
  NSSize size = [title sizeWithAttributes: attributes];
  CGFloat radius = (style == NSTokenStyleSquared || style == NSTokenStylePlainSquared)
    ? 2 : NSHeight(box) / 2;
  NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect: box
                                                       xRadius: radius
                                                       yRadius: radius];
  NSColor *accent = [NSColor controlAccentColor];
  BOOL flipped = [controlView isFlipped];

  if (style != NSTokenStyleNone)
    {
      if (selected)
        {
          [accent setFill];
          [path fill];
        }
      else if (style != NSTokenStylePlainSquared)
        {
          [[accent colorWithAlphaComponent: 0.18] setFill];
          [path fill];
          [[accent colorWithAlphaComponent: 0.45] setStroke];
          [path setLineWidth: 1];
          [path stroke];
        }
    }
  [title drawAtPoint: NSMakePoint(NSMinX(box) + [self _padding],
                                  floor(NSMidY(box) - size.height / 2))
      withAttributes: attributes];
  if (hasMenu)
    {
      NSBezierPath *chevron = [NSBezierPath bezierPath];
      CGFloat x = NSMaxX(box) - [self _padding] - 3;
      CGFloat y = NSMidY(box);
      CGFloat d = flipped ? -1 : 1;

      [chevron setLineWidth: 1.1];
      [chevron setLineCapStyle: NSRoundLineCapStyle];
      [chevron setLineJoinStyle: NSRoundLineJoinStyle];
      [chevron moveToPoint: NSMakePoint(x - 2.5, y + 1.2 * d)];
      [chevron lineToPoint: NSMakePoint(x, y - 1.3 * d)];
      [chevron lineToPoint: NSMakePoint(x + 2.5, y + 1.2 * d)];
      [[attributes objectForKey: NSForegroundColorAttributeName] setStroke];
      [chevron stroke];
    }
}

- (void) drawWithFrame: (NSRect)cellFrame inView: (NSView *)controlView
{
  [self drawWithFrame: cellFrame inView: controlView selected: NO];
}

- (void) drawWithFrame: (NSRect)cellFrame
                inView: (NSView *)controlView
        characterIndex: (NSUInteger)charIndex
         layoutManager: (NSLayoutManager *)layoutManager
{
  BOOL selected = NO;

  /* Selected tokens of the field editor are drawn in the accent colour. */
  if ([controlView isKindOfClass: [NSTextView class]]
      && [[controlView window] firstResponder] == controlView)
    {
      NSRange range = [(NSTextView *)controlView selectedRange];

      selected = range.length > 0 && NSLocationInRange(charIndex, range);
    }
  [self drawWithFrame: cellFrame inView: controlView selected: selected];
}

- (BOOL) wantsToTrackMouse
{
  return hasMenu;
}

- (BOOL) wantsToTrackMouseForEvent: (NSEvent *)theEvent
                            inRect: (NSRect)cellFrame
                            ofView: (NSView *)controlView
                  atCharacterIndex: (NSUInteger)charIndex
{
  return hasMenu;
}

/* A click on a token with a menu shows the menu under it. */
- (BOOL) trackMouse: (NSEvent *)theEvent
             inRect: (NSRect)cellFrame
             ofView: (NSView *)controlView
   atCharacterIndex: (NSUInteger)charIndex
       untilMouseUp: (BOOL)flag
{
  NSMenu *menu = [owner _menuForRepresentedObject: [self representedObject]];
  NSPoint location;

  if (menu == nil)
    {
      return NO;
    }
  if ([controlView isKindOfClass: [NSTextView class]])
    {
      [(NSTextView *)controlView setSelectedRange: NSMakeRange(charIndex, 1)];
    }
  location = NSMakePoint(NSMinX(cellFrame),
                         [controlView isFlipped] ? NSMaxY(cellFrame) + 2 : NSMinY(cellFrame) - 2);
  [menu popUpMenuPositioningItem: nil atLocation: location inView: controlView];
  return YES;
}

- (BOOL) trackMouse: (NSEvent *)theEvent
             inRect: (NSRect)cellFrame
             ofView: (NSView *)controlView
       untilMouseUp: (BOOL)flag
{
  return [self trackMouse: theEvent
                   inRect: cellFrame
                   ofView: controlView
         atCharacterIndex: NSNotFound
             untilMouseUp: flag];
}

@end

@implementation NSTokenFieldCell
+ (void) initialize
{
  if (self == [NSTokenFieldCell class])
    {
      [self setVersion: 2];
    }
}

- (id) initTextCell: (NSString*)aString
{
  self = [super initTextCell: @""];
  if (self != nil)
    {
      ASSIGN(tokenizingCharacterSet,
        [[self class] defaultTokenizingCharacterSet]);
      completionDelay = [[self class] defaultCompletionDelay];
      [self setObjectValue: aString];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(tokenizingCharacterSet);
  [super dealloc];
}

//
// NSCoding protocol
//
- (void) encodeWithCoder: (NSCoder*)aCoder
{
  [super encodeWithCoder: aCoder];

  if ([aCoder allowsKeyedCoding])
    {
      [aCoder encodeInt: tokenStyle forKey: @"NSTokenStyle"];
      [aCoder encodeDouble: completionDelay forKey: @"NSCompletionDelay"];
      [aCoder encodeObject: tokenizingCharacterSet
                    forKey: @"NSTokenizingCharacterSet"];
    }
  else
    {
      [aCoder encodeValueOfObjCType: @encode(NSTokenStyle) at: &tokenStyle];
      [aCoder encodeValueOfObjCType: @encode(NSTimeInterval)
                                 at: &completionDelay];
      [aCoder encodeObject: tokenizingCharacterSet];
    }
}

- (id) initWithCoder: (NSCoder*)aDecoder
{
  self = [super initWithCoder: aDecoder];
  if (self == nil)
    {
      return nil;
    }

  if ([aDecoder allowsKeyedCoding])
    {
      if ([aDecoder containsValueForKey: @"NSTokenStyle"])
        {
          tokenStyle = [aDecoder decodeIntForKey: @"NSTokenStyle"];
        }
      if ([aDecoder containsValueForKey: @"NSCompletionDelay"])
        {
          completionDelay = [aDecoder decodeDoubleForKey: @"NSCompletionDelay"];
        }
      if ([aDecoder containsValueForKey: @"NSTokenizingCharacterSet"])
        {
          ASSIGN(tokenizingCharacterSet,
            [aDecoder decodeObjectForKey: @"NSTokenizingCharacterSet"]);
        }
    }
  else if ([aDecoder versionForClassName: @"NSTokenFieldCell"] >= 2)
    {
      [aDecoder decodeValueOfObjCType: @encode(NSTokenStyle) at: &tokenStyle];
      [aDecoder decodeValueOfObjCType: @encode(NSTimeInterval)
                                   at: &completionDelay];
      ASSIGN(tokenizingCharacterSet, [aDecoder decodeObject]);
    }

  return self;
}
// Style...
- (NSTokenStyle)tokenStyle
{
  return tokenStyle;
}

- (void)setTokenStyle:(NSTokenStyle)style
{
  tokenStyle = style;
}

// Completion delay...
+ (NSTimeInterval)defaultCompletionDelay
{
  return 0;
}

- (NSTimeInterval)completionDelay
{
  return completionDelay;
}

- (void)setCompletionDelay:(NSTimeInterval)delay
{
  completionDelay = delay;
}

// Character set...
+ (NSCharacterSet *)defaultTokenizingCharacterSet
{
  return [NSCharacterSet characterSetWithCharactersInString: @","];
}

- (void)setTokenizingCharacterSet:(NSCharacterSet *)characterSet
{
  ASSIGN(tokenizingCharacterSet, characterSet);
}

- (NSCharacterSet *)tokenizingCharacterSet
{
  return tokenizingCharacterSet;
}
// Delegate...
- (id<NSTokenFieldCellDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<NSTokenFieldCellDelegate>)delegate
{
  _delegate = delegate;
}

// Value: an array of the tokens' objects...
- (void) setObjectValue: (id)object
{
  NSArray *objects;

  if (object == nil)
    {
      objects = [NSArray array];
    }
  else if ([object isKindOfClass: [NSArray class]])
    {
      objects = AUTORELEASE([object copy]);
    }
  else if ([object isKindOfClass: [NSAttributedString class]])
    {
      objects = [self _objectsFromAttributedString: object];
    }
  else if ([object isKindOfClass: [NSString class]])
    {
      objects = [self _objectsFromAttributedString:
        AUTORELEASE([[NSAttributedString alloc] initWithString: object])];
    }
  else
    {
      objects = [NSArray arrayWithObject: object];
    }

  ASSIGN(_object_value, objects);
  ASSIGN(_contents, [self _attributedStringForObjects: objects]);
  _cell.contents_is_attributed_string = YES;
  _cell.has_valid_object_value = YES;
}

- (id) objectValue
{
  id value = [super objectValue];

  return value != nil ? value : [NSArray array];
}

- (void) setStringValue: (NSString *)aString
{
  [self setObjectValue: aString];
}

- (void) setAttributedStringValue: (NSAttributedString *)attribStr
{
  [self setObjectValue: attribStr];
}

/* The display strings of the tokens, separated by the first tokenizing
 * character, as in Cocoa. */
- (NSString *) stringValue
{
  NSArray *objects = [self objectValue];
  NSMutableArray *strings = [NSMutableArray arrayWithCapacity: [objects count]];
  NSString *separator = @", ";
  NSUInteger i;

  for (i = 0; i < [objects count]; i++)
    {
      [strings addObject: [self _displayStringForRepresentedObject: [objects objectAtIndex: i]]];
    }
  if ([tokenizingCharacterSet characterIsMember: ';'])
    {
      separator = @"; ";
    }
  return [strings componentsJoinedByString: separator];
}

/* The tokens, or the placeholder when there are none. */
- (NSAttributedString *) _drawAttributedString
{
  if ([[self objectValue] count] == 0)
    {
      return [super _drawAttributedString];
    }
  return _contents;
}

/* The field editor gets the tokens as attachments. */
- (void) _updateFieldEditor: (NSText *)textObject
{
  NSMutableAttributedString *string;

  string = AUTORELEASE([[self _attributedStringForObjects: [self objectValue]] mutableCopy]);
  [string addAttribute: NSForegroundColorAttributeName
                 value: [self textColor] ? [self textColor] : [NSColor textColor]
                 range: NSMakeRange(0, [string length])];
  if ([textObject isKindOfClass: [NSTextView class]])
    {
      [[(NSTextView *)textObject textStorage] setAttributedString: string];
    }
  else
    {
      [textObject setString: [string string]];
    }
}

@end

@implementation NSTokenFieldCell (GSTokens)

/* The delegate of the token field, with the tokenField: methods, or the
 * cell's, with the tokenFieldCell: ones. */
- (NSTokenField *) _tokenField
{
  if ([_control_view isKindOfClass: [NSTokenField class]])
    {
      return (NSTokenField *)_control_view;
    }
  return nil;
}

- (NSString *) _displayStringForRepresentedObject: (id)object
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];
  NSString *string = nil;

  if (field && [delegate respondsToSelector:
    @selector(tokenField:displayStringForRepresentedObject:)])
    {
      string = [delegate tokenField: field displayStringForRepresentedObject: object];
    }
  else if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:displayStringForRepresentedObject:)])
    {
      string = [_delegate tokenFieldCell: self displayStringForRepresentedObject: object];
    }
  if (string == nil)
    {
      string = [object isKindOfClass: [NSString class]] ? object : [object description];
    }
  return string;
}

- (id) _representedObjectForEditingString: (NSString *)string
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];

  if (field && [delegate respondsToSelector:
    @selector(tokenField:representedObjectForEditingString:)])
    {
      return [delegate tokenField: field representedObjectForEditingString: string];
    }
  if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:representedObjectForEditingString:)])
    {
      return [_delegate tokenFieldCell: self representedObjectForEditingString: string];
    }
  return string;
}

- (NSArray *) _shouldAddObjects: (NSArray *)objects atIndex: (NSUInteger)index
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];

  if (field && [delegate respondsToSelector:
    @selector(tokenField:shouldAddObjects:atIndex:)])
    {
      return [delegate tokenField: field shouldAddObjects: objects atIndex: index];
    }
  if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:shouldAddObjects:atIndex:)])
    {
      return [_delegate tokenFieldCell: self shouldAddObjects: objects atIndex: index];
    }
  return objects;
}

- (BOOL) _hasMenuForRepresentedObject: (id)object
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];

  if (field && [delegate respondsToSelector:
    @selector(tokenField:hasMenuForRepresentedObject:)])
    {
      return [delegate tokenField: field hasMenuForRepresentedObject: object];
    }
  if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:hasMenuForRepresentedObject:)])
    {
      return [_delegate tokenFieldCell: self hasMenuForRepresentedObject: object];
    }
  return NO;
}

- (NSMenu *) _menuForRepresentedObject: (id)object
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];

  if (field && [delegate respondsToSelector:
    @selector(tokenField:menuForRepresentedObject:)])
    {
      return [delegate tokenField: field menuForRepresentedObject: object];
    }
  if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:menuForRepresentedObject:)])
    {
      return [_delegate tokenFieldCell: self menuForRepresentedObject: object];
    }
  return nil;
}

- (NSTokenStyle) _styleForRepresentedObject: (id)object
{
  NSTokenField *field = [self _tokenField];
  id delegate = [field delegate];
  NSTokenStyle style = tokenStyle;

  if (field && [delegate respondsToSelector:
    @selector(tokenField:styleForRepresentedObject:)])
    {
      style = [delegate tokenField: field styleForRepresentedObject: object];
    }
  else if ([_delegate respondsToSelector:
    @selector(tokenFieldCell:styleForRepresentedObject:)])
    {
      style = [_delegate tokenFieldCell: self styleForRepresentedObject: object];
    }
  return style == NSTokenStyleDefault ? NSTokenStyleRounded : style;
}

/* One attachment for each object. */
- (NSAttributedString *) _attributedStringForObjects: (NSArray *)objects
{
  NSMutableAttributedString *string = AUTORELEASE([NSMutableAttributedString new]);
  NSFont *font = [self font] ? [self font] : [NSFont systemFontOfSize: 0];
  NSUInteger i;

  for (i = 0; i < [objects count]; i++)
    {
      id object = [objects objectAtIndex: i];
      GSTokenAttachmentCell *cell = AUTORELEASE([GSTokenAttachmentCell new]);
      NSTextAttachment *attachment = AUTORELEASE([NSTextAttachment new]);

      cell->owner = self;
      ASSIGN(cell->title, [self _displayStringForRepresentedObject: object]);
      ASSIGN(cell->font, font);
      cell->style = [self _styleForRepresentedObject: object];
      cell->hasMenu = [self _hasMenuForRepresentedObject: object];
      [cell setRepresentedObject: object];
      [attachment setAttachmentCell: cell];
      [string appendAttributedString:
        [NSAttributedString attributedStringWithAttachment: attachment]];
    }
  [string addAttribute: NSFontAttributeName
                 value: font
                 range: NSMakeRange(0, [string length])];
  return string;
}

/* The objects of the tokens, and of the text between them: split at the
 * tokenizing characters and newlines, trimmed, each piece is given to the
 * delegate. */
- (NSArray *) _objectsFromAttributedString: (NSAttributedString *)string
{
  NSMutableArray *objects = [NSMutableArray array];
  NSString *text = [string string];
  NSMutableCharacterSet *separators = AUTORELEASE([tokenizingCharacterSet mutableCopy]);
  NSCharacterSet *spaces = [NSCharacterSet whitespaceCharacterSet];
  NSUInteger length = [text length];
  NSUInteger start = 0;
  NSUInteger i;

  if (separators == nil)
    {
      separators = AUTORELEASE([NSMutableCharacterSet new]);
    }
  [separators formUnionWithCharacterSet: [NSCharacterSet newlineCharacterSet]];
  for (i = 0; i <= length; i++)
    {
      unichar c = i < length ? [text characterAtIndex: i] : 0;
      BOOL attachment = (i < length && c == NSAttachmentCharacter);

      if (i == length || attachment || [separators characterIsMember: c])
        {
          if (i > start)
            {
              NSString *piece = [[text substringWithRange: NSMakeRange(start, i - start)]
                                  stringByTrimmingCharactersInSet: spaces];

              if ([piece length] > 0)
                {
                  id object = [self _representedObjectForEditingString: piece];

                  if (object != nil)
                    {
                      [objects addObject: object];
                    }
                }
            }
          if (attachment)
            {
              id cell = [[string attribute: NSAttachmentAttributeName
                                   atIndex: i
                            effectiveRange: NULL] attachmentCell];

              if ([cell isKindOfClass: [GSTokenAttachmentCell class]]
                  && [cell representedObject] != nil)
                {
                  [objects addObject: [cell representedObject]];
                }
            }
          start = i + 1;
        }
    }
  return objects;
}

@end
