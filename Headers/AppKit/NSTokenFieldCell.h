/* 
   NSTokenFieldCell.h

   Cell class for the token field entry control

   Copyright (C) 2008 Free Software Foundation, Inc.

   Author: Gregory Casamento <greg.casamento@gmail.com>
   Date: 2008
   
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

#ifndef _GNUstep_H_NSTokenFieldCell
#define _GNUstep_H_NSTokenFieldCell
#import <AppKit/AppKitDefines.h>

#import <Foundation/NSDate.h>
#import <AppKit/NSTextFieldCell.h>

@class NSArray;
@class NSCharacterSet;
@class NSMenu;
@class NSPasteboard;
@class NSTokenFieldCell;

typedef enum _NSTokenStyle
{  
  NSTokenStyleDefault = 0,
  NSTokenStyleNone = 1,
  NSTokenStyleRounded = 2,
  NSTokenStyleSquared = 3,
  NSTokenStylePlainSquared = 4,
  NSDefaultTokenStyle = NSTokenStyleDefault,
  NSPlainTextTokenStyle = NSTokenStyleNone,
  NSRoundedTokenStyle = NSTokenStyleRounded
} NSTokenStyle;

/**
 * The delegate of a token field cell turns the text the user types into
 * the objects the tokens represent, and back. A token field's delegate
 * has the same methods, as tokenField:..., in NSTokenFieldDelegate.
 */
@protocol NSTokenFieldCellDelegate <NSObject>
@optional
- (NSArray *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
     completionsForSubstring: (NSString *)substring
                indexOfToken: (NSInteger)tokenIndex
         indexOfSelectedItem: (NSInteger *)selectedIndex;
/** Returns the objects to add, of the ones the user typed or pasted at
 * index; the default adds all of them. */
- (NSArray *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
            shouldAddObjects: (NSArray *)tokens
                     atIndex: (NSUInteger)index;
/** The title of the token of representedObject; the default is the object
 * itself if it is a string, else its description. */
- (NSString *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
 displayStringForRepresentedObject: (id)representedObject;
- (NSString *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
 editingStringForRepresentedObject: (id)representedObject;
/** The object of a token the user typed; the default is the string. */
- (id) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
 representedObjectForEditingString: (NSString *)editingString;
- (BOOL) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
 writeRepresentedObjects: (NSArray *)objects
           toPasteboard: (NSPasteboard *)pboard;
- (NSArray *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
          readFromPasteboard: (NSPasteboard *)pboard;
/** The menu of a token, shown when it is clicked. */
- (NSMenu *) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
   menuForRepresentedObject: (id)representedObject;
- (BOOL) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
 hasMenuForRepresentedObject: (id)representedObject;
- (NSTokenStyle) tokenFieldCell: (NSTokenFieldCell *)tokenFieldCell
      styleForRepresentedObject: (id)representedObject;
@end

/**
 * A text field cell whose value is an array of objects, each shown as a
 * token. While the cell is edited, the tokens are attachments in the field
 * editor's text: the text typed between them becomes tokens when a
 * character of the tokenizing character set or Return is typed, and when
 * the value is read.
 */
APPKIT_EXPORT_CLASS
@interface NSTokenFieldCell : NSTextFieldCell <NSCoding>
{
  NSTokenStyle tokenStyle;
  NSTimeInterval completionDelay;
  NSCharacterSet *tokenizingCharacterSet;
  id _delegate;
}

// Style...
- (NSTokenStyle)tokenStyle;
- (void)setTokenStyle:(NSTokenStyle)style;

// Completion delay...
+ (NSTimeInterval)defaultCompletionDelay;
- (NSTimeInterval)completionDelay;
- (void)setCompletionDelay:(NSTimeInterval)delay;

// Character set...
+ (NSCharacterSet *)defaultTokenizingCharacterSet;
- (void)setTokenizingCharacterSet:(NSCharacterSet *)characterSet;
- (NSCharacterSet *)tokenizingCharacterSet;

// Delegate...
- (id<NSTokenFieldCellDelegate>) delegate;
- (void) setDelegate: (id<NSTokenFieldCellDelegate>)delegate;
@end

#endif // _GNUstep_H_NSTokenFieldCell
