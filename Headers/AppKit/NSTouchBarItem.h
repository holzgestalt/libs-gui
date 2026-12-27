/* Definition of class NSTouchBarItem
   Copyright (C) 2019 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Thu Dec  5 12:45:10 EST 2019

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the 
   Free Software Foundation, 51 Franklin Street, Fifth Floor, 
   Boston, MA 02110-1301, USA.
*/

#ifndef _NSTouchBarItem_h_GNUSTEP_GUI_INCLUDE
#define _NSTouchBarItem_h_GNUSTEP_GUI_INCLUDE
#import <AppKit/AppKitDefines.h>

#import <Foundation/NSObject.h>

@class NSString;
@class NSView;
@class NSViewController;

typedef NSString *NSTouchBarItemIdentifier;

#if OS_API_VERSION(MAC_OS_X_VERSION_10_12, GS_API_LATEST)

#if	defined(__cplusplus)
extern "C" {
#endif

typedef float NSTouchBarItemPriority;

APPKIT_EXPORT const NSTouchBarItemPriority NSTouchBarItemPriorityHigh;
APPKIT_EXPORT const NSTouchBarItemPriority NSTouchBarItemPriorityNormal;
APPKIT_EXPORT const NSTouchBarItemPriority NSTouchBarItemPriorityLow;

APPKIT_EXPORT NSTouchBarItemIdentifier NSTouchBarItemIdentifierFixedSpaceSmall;
APPKIT_EXPORT NSTouchBarItemIdentifier NSTouchBarItemIdentifierFixedSpaceLarge;
APPKIT_EXPORT NSTouchBarItemIdentifier NSTouchBarItemIdentifierFlexibleSpace;
APPKIT_EXPORT NSTouchBarItemIdentifier NSTouchBarItemIdentifierOtherItemsProxy;
APPKIT_EXPORT NSTouchBarItemIdentifier NSTouchBarItemIdentifierCandidateList;

/** An item of a Touch Bar. */
APPKIT_EXPORT_CLASS
@interface NSTouchBarItem : NSObject
{
  NSTouchBarItemIdentifier _identifier;
  NSTouchBarItemPriority _visibilityPriority;
}

- (instancetype) initWithIdentifier: (NSTouchBarItemIdentifier)identifier;

@property (readonly, copy) NSTouchBarItemIdentifier identifier;
@property NSTouchBarItemPriority visibilityPriority;
/** The item's view: none here, subclasses have one. */
@property (readonly) NSView *view;
@property (readonly) NSViewController *viewController;
@property (readonly, copy) NSString *customizationLabel;
/** NO: GNUstep has no Touch Bar. */
@property (readonly, getter=isVisible) BOOL visible;
@end

#if	defined(__cplusplus)
}
#endif

#endif	/* GS_API_MACOSX */

#endif	/* _NSTouchBarItem_h_GNUSTEP_GUI_INCLUDE */

