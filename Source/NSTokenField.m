/** <title>NSTokenField</title>

   <abstract>
   Token field control class for token entry.  The default token is ",".
   </abstract>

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

#import <Foundation/NSNotification.h>
#import "AppKit/NSApplication.h"
#import "AppKit/NSCursor.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSTokenField.h"
#import "AppKit/NSTokenFieldCell.h"
#import "AppKit/NSWindow.h"
#import "AppKit/NSKeyValueBinding.h"
#import "AppKit/NSTextAttachment.h"
#import "AppKit/NSTextStorage.h"
#import "AppKit/NSTextView.h"
#import "GSBindingHelpers.h"

@interface NSTokenFieldCell (GSTokens)
- (NSAttributedString *) _attributedStringForObjects: (NSArray *)objects;
- (NSArray *) _objectsFromAttributedString: (NSAttributedString *)string;
- (NSArray *) _shouldAddObjects: (NSArray *)objects atIndex: (NSUInteger)index;
@end

/* NSTextField's, which passes the command to its delegate. */
@interface NSTextField (GSTokenFieldEditing)
- (BOOL) textView: (NSTextView *)textView doCommandBySelector: (SEL)command;
@end

static NSNotificationCenter *nc = nil;

/*
 * Class variables
 */
static Class usedCellClass;
static Class tokenFieldCellClass;

@implementation NSTokenField

//
// Class methods
//
+ (void) initialize
{
  if (self == [NSTokenField class])
    {
      [self setVersion: 1];
      tokenFieldCellClass = [NSTokenFieldCell class];
      usedCellClass = tokenFieldCellClass;
      nc = [NSNotificationCenter defaultCenter];

      [self exposeBinding: NSEditableBinding];
      [self exposeBinding: NSTextColorBinding];
    }
}

- (id) initWithFrame: (NSRect)frame
{
  if((self = [super initWithFrame: frame]) == nil)
    {
      return nil;
    }

  // initialize...
  [_cell setControlView: self];
  [_cell setTokenStyle: NSDefaultTokenStyle];
  [_cell setCompletionDelay: [[_cell class] defaultCompletionDelay]];
  [_cell setTokenizingCharacterSet: [[_cell class] defaultTokenizingCharacterSet]];
  [_cell setObjectValue: [NSArray array]];

  return self;
}

- (id) initWithCoder: (NSCoder *)aDecoder
{
  if ((self = [super initWithCoder: aDecoder]) != nil)
    {
      [_cell setControlView: self];
    }
  return self;
}

- (void) setDelegate: (id<NSTokenFieldDelegate>)anObject
{
  [super setDelegate: anObject];
  /* The tokens' titles and menus come from the new delegate. */
  [_cell setObjectValue: [_cell objectValue]];
  [self setNeedsDisplay: YES];
}

- (id<NSTokenFieldDelegate>) delegate
{
  return (id<NSTokenFieldDelegate>)[super delegate];
}

/*
 * Editing: the field editor holds the tokens as attachments and the text
 * typed between them.
 */

/* The value is read from the field editor, the text between the tokens
 * turned into objects, without changing what is edited. */
- (void) validateEditing
{
  if (_text_object != nil && [_text_object isKindOfClass: [NSTextView class]])
    {
      NSTextStorage *storage = [(NSTextView *)_text_object textStorage];

      [_cell setObjectValue: [_cell _objectsFromAttributedString: storage]];
    }
  else
    {
      [super validateEditing];
    }
}

/* Turns the text of the field editor into tokens: the pieces ended by a
 * tokenizing character, and with all, the rest as well. */
- (BOOL) _tokenizeEditorText: (BOOL)all
{
  NSTextView *textView = (NSTextView *)_text_object;
  NSTextStorage *storage;
  NSString *text;
  NSMutableCharacterSet *separators;
  NSMutableAttributedString *result;
  NSRange selection;
  NSUInteger length;
  NSUInteger after;
  NSUInteger tokens = 0;
  NSUInteger start = 0;
  NSUInteger i;
  BOOL changed = NO;

  if (![textView isKindOfClass: [NSTextView class]])
    {
      return NO;
    }
  storage = [textView textStorage];
  text = [storage string];
  length = [text length];
  selection = [textView selectedRange];
  after = length - MIN(NSMaxRange(selection), length);
  separators = AUTORELEASE([[self tokenizingCharacterSet] mutableCopy]);
  if (separators == nil)
    {
      separators = AUTORELEASE([NSMutableCharacterSet new]);
    }
  [separators formUnionWithCharacterSet: [NSCharacterSet newlineCharacterSet]];
  result = AUTORELEASE([NSMutableAttributedString new]);

  for (i = 0; i <= length; i++)
    {
      unichar c = i < length ? [text characterAtIndex: i] : 0;
      BOOL attachment = (i < length && c == NSAttachmentCharacter);
      BOOL separator = (i < length && [separators characterIsMember: c]);

      if (i == length || attachment || separator)
        {
          NSRange piece = NSMakeRange(start, i - start);

          if (separator || (all && piece.length > 0))
            {
              NSAttributedString *pieceString = [storage attributedSubstringFromRange: piece];
              NSArray *objects = [_cell _objectsFromAttributedString: pieceString];

              objects = [_cell _shouldAddObjects: objects atIndex: tokens];
              [result appendAttributedString: [_cell _attributedStringForObjects: objects]];
              tokens += [objects count];
              changed = YES;
            }
          else if (piece.length > 0)
            {
              [result appendAttributedString: [storage attributedSubstringFromRange: piece]];
            }
          if (attachment)
            {
              [result appendAttributedString:
                [storage attributedSubstringFromRange: NSMakeRange(i, 1)]];
              tokens++;
            }
          start = i + 1;
        }
    }

  if (changed)
    {
      NSDictionary *typing = [textView typingAttributes];

      [storage setAttributedString: result];
      [textView setSelectedRange:
        NSMakeRange([result length] - MIN(after, [result length]), 0)];
      [textView setTypingAttributes: typing];
    }
  return changed;
}

- (void) textDidChange: (NSNotification *)aNotification
{
  NSString *text = [_text_object string];
  NSMutableCharacterSet *separators = [NSMutableCharacterSet newlineCharacterSet];

  if ([self tokenizingCharacterSet] != nil)
    {
      [separators formUnionWithCharacterSet: [self tokenizingCharacterSet]];
    }
  if ([text rangeOfCharacterFromSet: separators].location != NSNotFound)
    {
      [self _tokenizeEditorText: NO];
    }
  [super textDidChange: aNotification];
}

/* Return turns the typed text into tokens and leaves the field being
 * edited; with no text to turn, it ends editing as in a text field. */
- (BOOL) textView: (NSTextView *)textView doCommandBySelector: (SEL)command
{
  if ([super textView: textView doCommandBySelector: command])
    {
      return YES;
    }
  if (command == @selector(insertNewline:))
    {
      NSString *text = [[textView string] stringByReplacingOccurrencesOfString:
        [NSString stringWithCharacters: (unichar[]){NSAttachmentCharacter} length: 1]
                                                                    withString: @""];

      if ([[text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceCharacterSet]] length] > 0
          && [self _tokenizeEditorText: YES])
        {
          [super textDidChange:
            [NSNotification notificationWithName: NSTextDidChangeNotification
                                          object: textView]];
          [self sendAction: [self action] to: [self target]];
          return YES;
        }
    }
  return NO;
}

/*
 * Setting the Cell class
 */
+ (Class) cellClass
{
  return usedCellClass;
}

+ (void) setCellClass: (Class)factoryId
{
  usedCellClass = factoryId ? factoryId : tokenFieldCellClass;
}

// Style...
- (NSTokenStyle)tokenStyle
{
  return [_cell tokenStyle];
}

- (void)setTokenStyle:(NSTokenStyle)style
{
  [_cell setTokenStyle: style];
}

// Completion delay...
+ (NSTimeInterval)defaultCompletionDelay
{
  return [usedCellClass defaultCompletionDelay];
}

- (NSTimeInterval)completionDelay
{
  return [_cell completionDelay];
}

- (void)setCompletionDelay:(NSTimeInterval)delay
{
  [_cell setCompletionDelay: delay];
}

// Character set...
+ (NSCharacterSet *)defaultTokenizingCharacterSet
{
  return [usedCellClass defaultTokenizingCharacterSet];
}

- (void)setTokenizingCharacterSet:(NSCharacterSet *)characterSet
{
  [_cell setTokenizingCharacterSet: characterSet];
}

- (NSCharacterSet *)tokenizingCharacterSet
{
  return [_cell tokenizingCharacterSet];
}
@end
