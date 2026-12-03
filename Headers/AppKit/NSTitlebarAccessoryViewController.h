/* Definition of class NSTitlebarAccessoryViewController
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: 31-07-2020

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#ifndef _NSTitlebarAccessoryViewController_h_GNUSTEP_GUI_INCLUDE
#define _NSTitlebarAccessoryViewController_h_GNUSTEP_GUI_INCLUDE

#import <AppKit/NSLayoutConstraint.h>
#import <AppKit/NSViewController.h>

#if OS_API_VERSION(MAC_OS_X_VERSION_10_10, GS_API_LATEST)

#if	defined(__cplusplus)
extern "C" {
#endif

/**
 * Shows a view in the title area of a window, see
 * [NSWindow-addTitlebarAccessoryViewController:].
 * The view keeps its height, and the window grows to make room for it.
 */
APPKIT_EXPORT_CLASS
@interface NSTitlebarAccessoryViewController : NSViewController
{
@private
  NSLayoutAttribute _layoutAttribute;
  CGFloat _fullScreenMinHeight;
  BOOL _hidden;
  BOOL _automaticallyAdjustsSize;
}

/**
 * Where the view goes.  NSLayoutAttributeBottom, the default, and
 * NSLayoutAttributeTop give it the width of the window.  With
 * NSLayoutAttributeLeft, NSLayoutAttributeRight, NSLayoutAttributeLeading and
 * NSLayoutAttributeTrailing it keeps its width.  The title bar itself often
 * belongs to the window manager, so these views share a row below it.
 */
#if GS_HAS_DECLARED_PROPERTIES
@property NSLayoutAttribute layoutAttribute;
#else
- (NSLayoutAttribute) layoutAttribute;
- (void) setLayoutAttribute: (NSLayoutAttribute)attribute;
#endif

/**
 * Not used by GNUstep yet.
 */
#if GS_HAS_DECLARED_PROPERTIES
@property CGFloat fullScreenMinHeight;
#else
- (CGFloat) fullScreenMinHeight;
- (void) setFullScreenMinHeight: (CGFloat)height;
#endif

#if OS_API_VERSION(MAC_OS_X_VERSION_10_12, GS_API_LATEST)
/**
 * Hides the view and gives its space back, without removing the controller
 * from the window.
 */
#if GS_HAS_DECLARED_PROPERTIES
@property (getter=isHidden) BOOL hidden;
#else
- (BOOL) isHidden;
- (void) setHidden: (BOOL)flag;
#endif
#endif

#if OS_API_VERSION(MAC_OS_VERSION_11_0, GS_API_LATEST)
/**
 * Not used by GNUstep yet: the view always keeps its own height.
 */
#if GS_HAS_DECLARED_PROPERTIES
@property BOOL automaticallyAdjustsSize;
#else
- (BOOL) automaticallyAdjustsSize;
- (void) setAutomaticallyAdjustsSize: (BOOL)flag;
#endif
#endif

/**
 * Removes the receiver from its window.
 */
- (void) removeFromParentViewController;

@end

#if	defined(__cplusplus)
}
#endif

#endif	/* GS_API_MACOSX */

#endif	/* _NSTitlebarAccessoryViewController_h_GNUSTEP_GUI_INCLUDE */

