/* Interface of class NSSplitViewItem
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Mon 20 Jul 2020 12:56:20 AM EDT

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

#ifndef _NSSplitViewItem_h_GNUSTEP_GUI_INCLUDE
#define _NSSplitViewItem_h_GNUSTEP_GUI_INCLUDE

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/AppKitDefines.h>
#import <AppKit/NSAnimationContext.h>

#if OS_API_VERSION(MAC_OS_X_VERSION_10_10, GS_API_LATEST)

#if	defined(__cplusplus)
extern "C" {
#endif

/** Describes the visual and layout role of a split view item. */
typedef NS_ENUM(NSInteger, NSSplitViewItemBehavior)
{
 /** Standard split view item behavior. */
 NSSplitViewItemBehaviorDefault,
 /** Sidebar behavior, intended for a primary navigation pane. */
 NSSplitViewItemBehaviorSidebar,
 /** Content-list behavior, intended for a list pane next to detail content. */
 NSSplitViewItemBehaviorContentList
};

/** Describes how a split view item chooses space when it collapses. */
typedef NS_ENUM(NSInteger, NSSplitViewItemCollapseBehavior)
{
 /** Uses the default collapse behavior for the item's role. */
 NSSplitViewItemCollapseBehaviorDefault,
 /** Resizes sibling items while keeping the split view size fixed. */
 NSSplitViewItemCollapseBehaviorPreferResizingSiblingsWithFixedSplitView,
 /** Resizes the split view while keeping sibling item sizes fixed. */
 NSSplitViewItemCollapseBehaviorPreferResizingSplitViewWithFixedSiblings,
 /** Uses constraints to determine the collapsed layout. */
 NSSplitViewItemCollapseBehaviorUseConstraints
};

#ifndef GS_NSTitlebarSeparatorStyle_DEFINED
#define GS_NSTitlebarSeparatorStyle_DEFINED
/** Describes the separator drawn below a window titlebar. */
typedef NS_ENUM(NSInteger, NSTitlebarSeparatorStyle)
{
 /** Uses the default separator style for the window and item role. */
 NSTitlebarSeparatorStyleAutomatic,
 /** Draws no titlebar separator. */
 NSTitlebarSeparatorStyleNone,
 /** Draws a line separator. */
 NSTitlebarSeparatorStyleLine,
 /** Draws a shadow separator. */
 NSTitlebarSeparatorStyleShadow
};
#endif

@class NSViewController;
  
APPKIT_EXPORT_CLASS
/**
 * NSSplitViewItem represents one child item managed by an
 * NSSplitViewController.  Each item owns a view controller and stores the
 * layout policy that the controller uses when arranging the corresponding
 * view in its split view.
 *
 * Split view items may be created for general content, sidebars, or
 * content-list panes.  The item records sizing limits, collapse state,
 * collapse behavior, and role-specific display options such as titlebar
 * separator style.
 */
@interface NSSplitViewItem : NSObject <NSCoding>
{
  CGFloat _automaticMaximumThickness;
  CGFloat _preferredThicknessFraction;
  CGFloat _minimumThickness;
  CGFloat _maximumThickness;
  BOOL _springLoaded;
  BOOL _allowsFullHeightLayout;
  BOOL _canCollapse;
  CGFloat /*NSLayoutPriority*/ _holdingPriority;
  NSSplitViewItemCollapseBehavior _collapseBehavior;
  NSViewController *_viewController;
  NSTitlebarSeparatorStyle _titlebarSeparatorStyle;
  NSSplitViewItemBehavior _behavior;
  BOOL _collapsed;
  CGFloat _uncollapsedThickness;
  BOOL _automaticallyAdjustsSafeAreaInsets;
}

/** Returns a content-list split view item for viewController. */
+ (instancetype)contentListWithViewController:(NSViewController *)viewController;

/** Returns a sidebar split view item for viewController. */
+ (instancetype)sidebarWithViewController:(NSViewController *)viewController;

/** Returns a standard split view item for viewController. */
+ (instancetype)splitViewItemWithViewController:(NSViewController *)viewController;

/** Returns the automatic maximum thickness used by the receiver. */
- (CGFloat) automaticMaximumThickness;

/** Sets the automatic maximum thickness used by the receiver. */
- (void) setAutomaticMaximumThickness: (CGFloat)f;

/** Returns the preferred fraction of the split view occupied by the receiver. */
- (CGFloat) preferredThicknessFraction;

/** Sets the preferred fraction of the split view occupied by the receiver. */
- (void) setPreferredThicknessFraction: (CGFloat)f;

/** Returns the minimum thickness allowed for the receiver's view. */
- (CGFloat) minimumThickness;

/** Sets the minimum thickness allowed for the receiver's view. */
- (void) setMinimumThickness: (CGFloat)f;

/** Returns the maximum thickness allowed for the receiver's view. */
- (CGFloat) maximumThickness;

/** Sets the maximum thickness allowed for the receiver's view. */
- (void) setMaximumThickness: (CGFloat)f;

/** Returns the receiver's split view item behavior. */
- (NSSplitViewItemBehavior) behavior;

/** Returns the layout priority used to hold the receiver's size. */
- (/* NSLayoutPriority */ CGFloat) holdingPriority;

/** Sets the layout priority used to hold the receiver's size. */
- (void) setHoldingPriority: (/* NSLayoutPriority */ CGFloat)priority;

/** Returns whether the receiver can be collapsed. */
- (BOOL) canCollapse;
- (void) setCanCollapse: (BOOL)flag;

/** Whether the receiver is collapsed. */
#if GS_HAS_DECLARED_PROPERTIES
@property (getter=isCollapsed) BOOL collapsed;
#else
- (BOOL) isCollapsed;
- (void) setCollapsed: (BOOL)flag;
#endif

/** Returns the receiver's collapse behavior. */
- (NSSplitViewItemCollapseBehavior) collapseBehavior;

/** Whether the receiver supports spring-loaded expansion. */
#if GS_HAS_DECLARED_PROPERTIES
@property (getter=isSpringLoaded) BOOL springLoaded;
#else
- (BOOL) isSpringLoaded;
- (void) setSpringLoaded: (BOOL)flag;
#endif

/** Returns whether the receiver's view may extend through the full window height. */
- (BOOL) allowsFullHeightLayout;

/** Sets whether the receiver's view may extend through the full window height. */
- (void) setAllowsFullHeightLayout: (BOOL)flag;

#if OS_API_VERSION(MAC_OS_VERSION_11_0, GS_API_LATEST)
/** Returns whether the receiver's view is given safe area insets for the
 * window parts over it, when it extends under them (NO by default). */
- (BOOL) automaticallyAdjustsSafeAreaInsets;

/** Sets whether the receiver's view is given safe area insets for the
 * window parts over it.  GNUstep's split views keep their panes out of the
 * titlebar, so the setting is only kept. */
- (void) setAutomaticallyAdjustsSafeAreaInsets: (BOOL)flag;
#endif

/** Returns the titlebar separator style associated with the receiver. */
- (NSTitlebarSeparatorStyle) titlebarSeparatorStyle;

/** Sets the titlebar separator style associated with the receiver. */
- (void) setTitlebarSeparatorStyle: (NSTitlebarSeparatorStyle)style;

/** Returns the view controller managed by the receiver. */
- (NSViewController *) viewController;

/** Sets the view controller managed by the receiver. */
- (void) setViewController: (NSViewController *)vc;
@end

/** As on macOS, a split view item's properties can be set through its
 * -animator, sidebarItem.animator.collapsed = YES for example.
 */
@interface NSSplitViewItem (NSAnimatablePropertyContainer)
  <NSAnimatablePropertyContainer>
@end

/** Value used to indicate that a split view item dimension is unspecified. */
APPKIT_EXPORT const CGFloat NSSplitViewItemUnspecifiedDimension;
  
#if	defined(__cplusplus)
}
#endif

#endif	/* GS_API_MACOSX */

#endif	/* _NSSplitViewItem_h_GNUSTEP_GUI_INCLUDE */
