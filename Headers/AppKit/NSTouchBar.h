/** <title>NSTouchBar</title>

    <abstract>Touch-sensitive control bar for modern Mac hardware support</abstract>

    NSTouchBar provides a framework for creating and managing touch-sensitive
    control bars that can be displayed on supporting hardware such as the
    MacBook Pro Touch Bar. It enables applications to present contextual
    controls and shortcuts that adapt to the current application state.

    The Touch Bar system provides:
    * Dynamic, contextual user interface elements
    * Touch-optimized controls and interactions
    * Integration with the responder chain for context-sensitive content
    * Support for standard controls like buttons, sliders, and text fields
    * Custom item creation and layout management

    NSTouchBar works by:
    * Automatically detecting available touch bar hardware
    * Managing item lifecycles and display coordination
    * Providing delegate methods for dynamic content updates
    * Supporting customization and user personalization
    * Gracefully degrading when touch hardware is unavailable

    Applications can use Touch Bars to:
    * Provide quick access to commonly used functions
    * Display contextual information and controls
    * Enhance productivity with touch-optimized interactions
    * Create adaptive interfaces that respond to user workflow

    Copyright (C) 2020 Free Software Foundation, Inc.

    By: Gregory Casamento
    Date: Mon Jan 20 10:35:18 EST 2020

    This file is part of the GNUstep Library.

    This library is free software; you can redistribute it and/or
    modify it under the terms of the GNU Lesser General Public
    License as published by the Free Software Foundation; either
    version 2.1 of the License, or (at your option) any later version.

    This library is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
    Library General Public License for more details.

    You should have received a copy of the GNU Lesser General Public
    License along with this library; if not, write to the Free
    Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
    Boston, MA 02110 USA.
*/

#ifndef _NSTouchBar_h_GNUSTEP_GUI_INCLUDE
#define _NSTouchBar_h_GNUSTEP_GUI_INCLUDE
#import <AppKit/AppKitDefines.h>

#import <Foundation/NSObject.h>
#import <AppKit/NSTouchBarItem.h>

@class NSArray;
@class NSMutableDictionary;
@class NSSet;
@class NSString;
@class NSTouchBar;

typedef NSString *NSTouchBarCustomizationIdentifier;

#if OS_API_VERSION(MAC_OS_X_VERSION_10_12, GS_API_LATEST)

#if	defined(__cplusplus)
extern "C" {
#endif

@protocol NSTouchBarDelegate <NSObject>
#if GS_PROTOCOLS_HAVE_OPTIONAL
@optional
#endif
/** Returns the item for an identifier the bar has no template item for. */
- (NSTouchBarItem *) touchBar: (NSTouchBar *)touchBar
        makeItemForIdentifier: (NSTouchBarItemIdentifier)identifier;
@end

/**
 * A bar of controls, which macOS shows on a MacBook's Touch Bar.  GNUstep
 * keeps the bar's items and makes them from its delegate, but has no Touch
 * Bar to show them on, so a bar is never visible.
 */
APPKIT_EXPORT_CLASS
@interface NSTouchBar : NSObject
{
  NSTouchBarCustomizationIdentifier _customizationIdentifier;
  NSArray *_customizationAllowedItemIdentifiers;
  NSArray *_customizationRequiredItemIdentifiers;
  NSArray *_defaultItemIdentifiers;
  NSTouchBarItemIdentifier _principalItemIdentifier;
  NSTouchBarItemIdentifier _escapeKeyReplacementItemIdentifier;
  NSSet *_templateItems;
  NSMutableDictionary *_items;
  id<NSTouchBarDelegate> _delegate;
}

@property (copy) NSTouchBarCustomizationIdentifier customizationIdentifier;
@property (copy) NSArray *customizationAllowedItemIdentifiers;
@property (copy) NSArray *customizationRequiredItemIdentifiers;
@property (copy) NSArray *defaultItemIdentifiers;
/** The identifiers shown: the default ones, as there is no customization. */
@property (readonly, copy) NSArray *itemIdentifiers;
@property (copy) NSTouchBarItemIdentifier principalItemIdentifier;
@property (copy) NSTouchBarItemIdentifier escapeKeyReplacementItemIdentifier;
@property (copy) NSSet *templateItems;
@property (assign) id<NSTouchBarDelegate> delegate;
/** NO: GNUstep has no Touch Bar. */
@property (readonly, getter=isVisible) BOOL visible;

/** The item of the identifier: a template item, else the delegate's, which
 * is kept. */
- (NSTouchBarItem *) itemForIdentifier: (NSTouchBarItemIdentifier)identifier;

#if OS_API_VERSION(MAC_OS_X_VERSION_10_13, GS_API_LATEST)
/** Whether the application adds Customize Touch Bar… to its View menu. */
+ (BOOL) isAutomaticCustomizeTouchBarMenuItemEnabled;
+ (void) setAutomaticCustomizeTouchBarMenuItemEnabled: (BOOL)flag;
#endif
@end

/** Objects that make a Touch Bar, such as responders. */
@protocol NSTouchBarProvider <NSObject>
@property (readonly, strong) NSTouchBar *touchBar;
@end

#if	defined(__cplusplus)
}
#endif

#endif	/* GS_API_MACOSX */

#endif	/* _NSTouchBar_h_GNUSTEP_GUI_INCLUDE */

