/*
   <title>GSTabBar</title>

   <abstract>A bar of tabs, such as the tabs of open documents.</abstract>

   Copyright (C) 2026 Free Software Foundation, Inc.

   Author: Georg Seifert <georg.seifert@mac.com>
   Date: December 2026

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

#ifndef _GNUstep_H_GSTabBar
#define _GNUstep_H_GSTabBar

#import <AppKit/NSView.h>

@class NSArray;
@class NSImage;
@class NSMenu;
@class NSMutableArray;
@class NSString;
@class NSTabView;
@class GSTabBar;

/**
 * The state of a GSTabBar tab, for -drawTabBarItem:inRect:state:inView:.
 * The bar shows a close button on a closable tab while it is selected or
 * the mouse is over it.
 */
enum {
  GSTabBarItemSelected = 1,       /** The selected tab */
  GSTabBarItemHovered = 2,        /** The mouse is over the tab */
  GSTabBarItemPressed = 4,        /** The tab is being clicked or dragged */
  GSTabBarItemShowsClose = 8,     /** Draw the close button */
  GSTabBarItemCloseHovered = 16,  /** The mouse is over the close button */
  GSTabBarItemClosePressed = 32,  /** The close button is being clicked */
  GSTabBarItemDisabled = 64       /** The bar is disabled */
};
typedef NSUInteger GSTabBarItemState;

/**
 * <p>One tab of a GSTabBar. A tab shows a title, an optional image and,
 * when it is closable, a close button. An edited tab (one with unsaved
 * changes) is marked as the platform marks them.</p>
 * <p>Changing an item that belongs to a bar redraws the bar.</p>
 */
#ifdef APPKIT_EXPORT_CLASS
APPKIT_EXPORT_CLASS
#endif
@interface GSTabBarItem : NSObject
{
  GSTabBar *_tabBar;   // not retained
  NSString *_title;
  NSString *_toolTip;
  NSImage *_image;
  id _identifier;
  id _representedObject;
  BOOL _closable;
  BOOL _edited;
}

+ (instancetype) itemWithTitle: (NSString *)title;
- (instancetype) initWithTitle: (NSString *)title;

- (NSString *) title;
- (void) setTitle: (NSString *)title;
- (NSString *) toolTip;
- (void) setToolTip: (NSString *)toolTip;
- (NSImage *) image;
- (void) setImage: (NSImage *)image;
- (id) identifier;
- (void) setIdentifier: (id)identifier;
- (id) representedObject;
- (void) setRepresentedObject: (id)object;

/** Whether the tab has a close button. YES by default. */
- (BOOL) isClosable;
- (void) setClosable: (BOOL)flag;

/** Whether the tab's document has unsaved changes. NO by default. */
- (BOOL) isEdited;
- (void) setEdited: (BOOL)flag;

/** The bar the item belongs to, or nil. */
- (GSTabBar *) tabBar;
@end

/**
 * The delegate of a GSTabBar learns of the changes the user makes, and
 * may refuse them. Every method is optional.
 */
@protocol GSTabBarDelegate <NSObject>
@optional
- (BOOL) tabBar: (GSTabBar *)tabBar shouldSelectItem: (GSTabBarItem *)item;
- (void) tabBar: (GSTabBar *)tabBar didSelectItem: (GSTabBarItem *)item;

/** Return NO to keep the tab, for instance to ask whether to save the
 * document first; remove the item later with -removeItem:. */
- (BOOL) tabBar: (GSTabBar *)tabBar shouldCloseItem: (GSTabBarItem *)item;
/** Sent after the item was removed from the bar. */
- (void) tabBar: (GSTabBar *)tabBar didCloseItem: (GSTabBarItem *)item;

- (void) tabBar: (GSTabBar *)tabBar
    didMoveItem: (GSTabBarItem *)item
      fromIndex: (NSUInteger)from
        toIndex: (NSUInteger)to;

/** The add button was clicked (see -setShowsAddButton:). */
- (void) tabBarDidClickAddButton: (GSTabBar *)tabBar;

/** The menu shown for a right click on the item. Return nil for no menu.
 * Without this method the bar shows Close Tab and Close Other Tabs. */
- (NSMenu *) tabBar: (GSTabBar *)tabBar menuForItem: (GSTabBarItem *)item;
@end

/**
 * <p>A bar of tabs that switches between documents or views, with close
 * buttons, reordering by dragging and an optional add button. It is a
 * view of its own, independent of NSTabView and of window tabbing, so an
 * application places it where it wants and decides what a tab shows.</p>
 * <p>The theme draws it (see the GSTheme tab bar methods). Native themes
 * may show the platform's own tab bar in its place, such as AdwTabBar,
 * GtkNotebook or WinUI's TabView; they report the user's actions through
 * the -perform... methods, so the delegate, target and action work the
 * same with every theme.</p>
 * <p>The bar can drive an NSTabView, typically one without tabs of its own
 * (NSNoTabsNoBorder): selecting a tab selects the tab view item at the same
 * index.</p>
 * <p>The target receives the action when the user selects a tab.</p>
 */
#ifdef APPKIT_EXPORT_CLASS
APPKIT_EXPORT_CLASS
#endif
@interface GSTabBar : NSView
{
  NSMutableArray *_items;
  GSTabBarItem *_selectedItem;
  id<GSTabBarDelegate> _delegate;   // not retained
  id _target;                       // not retained
  SEL _action;
  NSTabView *_tabView;              // not retained
  CGFloat _minimumTabWidth;
  CGFloat _maximumTabWidth;
  CGFloat _scrollOffset;
  NSInteger _hoveredIndex;
  NSInteger _pressedIndex;
  NSInteger _pressedCloseIndex;
  BOOL _hoveringClose;
  BOOL _allowsReordering;
  BOOL _showsAddButton;
  BOOL _addButtonPressed;
  BOOL _canHover;
  BOOL _mouseInside;
  NSPoint _mousePoint;
  CGFloat _closingTabWidth;       // nonzero while tab widths are held after a close
  CGFloat _closingScrollOffset;   // scroll offset before the first close
  void *_reserved;
}

/** The height the theme gives a tab bar. */
+ (CGFloat) defaultHeight;

- (NSArray *) items;
- (NSUInteger) numberOfItems;
- (GSTabBarItem *) itemAtIndex: (NSUInteger)index;
- (NSUInteger) indexOfItem: (GSTabBarItem *)item;
/** The index of the first item whose identifier is equal, or NSNotFound. */
- (NSUInteger) indexOfItemWithIdentifier: (id)identifier;
- (NSUInteger) indexOfItemWithRepresentedObject: (id)object;

/** Adds the item. The first item added is selected. */
- (void) addItem: (GSTabBarItem *)item;
- (void) insertItem: (GSTabBarItem *)item atIndex: (NSUInteger)index;
/** Removes the item. When it was selected, its neighbour is selected. */
- (void) removeItem: (GSTabBarItem *)item;
- (void) removeItemAtIndex: (NSUInteger)index;
- (void) removeAllItems;
- (void) moveItemAtIndex: (NSUInteger)from toIndex: (NSUInteger)to;

/* Selection. These methods neither ask nor tell the delegate, and send no
 * action. */
- (GSTabBarItem *) selectedItem;
- (NSInteger) indexOfSelectedItem;
- (void) selectItem: (GSTabBarItem *)item;
- (void) selectItemAtIndex: (NSInteger)index;
/** Action methods, for menu items such as Show Next Tab. They select as
 * the user does: the delegate is asked and the action is sent. */
- (IBAction) selectNextItem: (id)sender;
- (IBAction) selectPreviousItem: (id)sender;
/** Closes the selected tab, as its close button does. */
- (IBAction) closeSelectedItem: (id)sender;

- (id<GSTabBarDelegate>) delegate;
- (void) setDelegate: (id<GSTabBarDelegate>)delegate;
- (id) target;
- (void) setTarget: (id)target;
- (SEL) action;
- (void) setAction: (SEL)action;

/** An NSTabView whose selection follows the bar's. Not retained. */
- (NSTabView *) tabView;
- (void) setTabView: (NSTabView *)tabView;

/** Whether the user can reorder tabs by dragging. YES by default. */
- (BOOL) allowsReordering;
- (void) setAllowsReordering: (BOOL)flag;

/** Whether the bar ends with a button that adds a tab. NO by default. */
- (BOOL) showsAddButton;
- (void) setShowsAddButton: (BOOL)flag;

/** The width of a tab. Tabs share the bar's width, between these limits;
 * when they need more room the bar scrolls. 100 and 220 by default. */
- (CGFloat) minimumTabWidth;
- (void) setMinimumTabWidth: (CGFloat)width;
- (CGFloat) maximumTabWidth;
- (void) setMaximumTabWidth: (CGFloat)width;

/* Geometry, in the bar's coordinates. */
- (NSRect) rectForItemAtIndex: (NSUInteger)index;
- (NSRect) closeButtonRectForItemAtIndex: (NSUInteger)index;
- (NSRect) addButtonRect;
/** The index of the tab at the point, or NSNotFound. */
- (NSUInteger) indexOfItemAtPoint: (NSPoint)point;
/** Scrolls the bar so the tab is visible. */
- (void) scrollItemToVisible: (GSTabBarItem *)item;
@end

/**
 * What the user does with a tab. The bar's own event handling calls these
 * methods, and so do native themes that show their own tab bar. Each one
 * asks the delegate, changes the bar and tells the delegate.
 */
@interface GSTabBar (GSTabBarUserActions)
/** Selects the item and sends the action; returns NO if the delegate
 * refused. */
- (BOOL) performSelectItemAtIndex: (NSUInteger)index;
/** Closes the item; returns NO if it is not closable or the delegate
 * refused. */
- (BOOL) performCloseItemAtIndex: (NSUInteger)index;
- (void) performMoveItemAtIndex: (NSUInteger)from toIndex: (NSUInteger)to;
- (void) performAdd;
/** The menu for a right click on the item. */
- (NSMenu *) menuForItemAtIndex: (NSUInteger)index;
@end

#endif /* _GNUstep_H_GSTabBar */
