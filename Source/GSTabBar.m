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

#import <Foundation/NSArray.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSString.h>
#import "AppKit/NSApplication.h"
#import "AppKit/NSAttributedString.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSFont.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSMenu.h"
#import "AppKit/NSMenuItem.h"
#import "AppKit/NSParagraphStyle.h"
#import "AppKit/NSStringDrawing.h"
#import "AppKit/NSTabView.h"
#import "AppKit/NSTrackingArea.h"
#import "AppKit/NSWindow.h"
#import "GNUstepGUI/GSTabBar.h"
#include <math.h>
#include <objc/runtime.h>

#ifdef GNUSTEP
#import "GNUstepGUI/GSTheme.h"
#import "GSGuiPrivate.h"
#define GSTabBarLocalizedString(key) _(key)
typedef GSTheme GSTabBarTheme;

static GSTabBarTheme *GSTabBarCurrentTheme(void)
{
  return [GSTheme theme];
}
#else
/* A Cocoa host uses the same Default drawing without the GNUstep theme
 * loader or any other GNUstep AppKit classes. */
#import <dispatch/dispatch.h>
#import "../Themes/Default/GSDefaultDrawing.h"
#define GSTabBarLocalizedString(key) NSLocalizedString(key, nil)

@interface GSTabBarTheme : NSObject
@end

@implementation GSTabBarTheme
#include "../Themes/Default/GSTabBarDrawing.inc"
@end

static GSTabBarTheme *GSTabBarCurrentTheme(void)
{
  static GSTabBarTheme *theme;
  static dispatch_once_t once;

  dispatch_once(&once, ^{
    theme = [GSTabBarTheme new];
  });
  return theme;
}
#endif

@interface GSTabBar (Private)
- (void) _itemDidChange: (GSTabBarItem *)item;
- (void) _changed;
- (CGFloat) _tabWidth;
- (void) _clampScrollOffset;
- (void) _updateToolTips;
- (void) _setHovered: (NSInteger)index overClose: (BOOL)overClose;
- (void) _hoverAtPoint: (NSPoint)point;
- (void) _mouseLeftBar;
@end

@interface GSTabBarItem (Private)
- (void) _setTabBar: (GSTabBar *)bar;
@end

/* ==== GSTabBarItem ======================================================= */

@implementation GSTabBarItem

+ (instancetype) itemWithTitle: (NSString *)title
{
  return [[[self alloc] initWithTitle: title] autorelease];
}

- (instancetype) init
{
  return [self initWithTitle: @""];
}

- (instancetype) initWithTitle: (NSString *)title
{
  if ((self = [super init]) != nil)
    {
      _title = [(title ? title : @"") copy];
      _closable = YES;
    }
  return self;
}

- (void) dealloc
{
  [_title release];
  [_toolTip release];
  [_image release];
  [_identifier release];
  [_representedObject release];
  [super dealloc];
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@ %p %@>",
                   NSStringFromClass([self class]), self, _title];
}

- (NSString *) title
{
  return _title;
}

- (void) setTitle: (NSString *)title
{
  NSString *oldTitle = _title;

  _title = [(title ? title : @"") copy];
  [oldTitle release];
  [_tabBar _itemDidChange: self];
}

- (NSString *) toolTip
{
  return _toolTip;
}

- (void) setToolTip: (NSString *)toolTip
{
  NSString *oldToolTip = _toolTip;

  _toolTip = [toolTip copy];
  [oldToolTip release];
  [_tabBar _itemDidChange: self];
}

- (NSImage *) image
{
  return _image;
}

- (void) setImage: (NSImage *)image
{
  [image retain];
  [_image release];
  _image = image;
  [_tabBar _itemDidChange: self];
}

- (id) identifier
{
  return _identifier;
}

- (void) setIdentifier: (id)identifier
{
  [identifier retain];
  [_identifier release];
  _identifier = identifier;
}

- (id) representedObject
{
  return _representedObject;
}

- (void) setRepresentedObject: (id)object
{
  [object retain];
  [_representedObject release];
  _representedObject = object;
}

- (BOOL) isClosable
{
  return _closable;
}

- (void) setClosable: (BOOL)flag
{
  _closable = flag;
  [_tabBar _itemDidChange: self];
}

- (BOOL) isEdited
{
  return _edited;
}

- (void) setEdited: (BOOL)flag
{
  if (_edited != flag)
    {
      _edited = flag;
      [_tabBar _itemDidChange: self];
    }
}

- (GSTabBar *) tabBar
{
  return _tabBar;
}

- (void) _setTabBar: (GSTabBar *)bar
{
  _tabBar = bar;
}

@end

/* ==== GSTabBar =========================================================== */

static const CGFloat GSTabBarDragThreshold = 4;

@implementation GSTabBar

+ (CGFloat) defaultHeight
{
  return [GSTabBarCurrentTheme() tabBarHeight];
}

- (void) _commonInit
{
  _items = [NSMutableArray new];
  _minimumTabWidth = 100;
  _maximumTabWidth = 220;
  _allowsReordering = YES;
  _hoveredIndex = -1;
  _pressedIndex = -1;
  _pressedCloseIndex = -1;
}

- (id) initWithFrame: (NSRect)frame
{
  if ((self = [super initWithFrame: frame]) != nil)
    {
      [self _commonInit];
    }
  return self;
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      [self _commonInit];
    }
  return self;
}

- (void) dealloc
{
  NSUInteger i;

  for (i = 0; i < [_items count]; i++)
    {
      [[_items objectAtIndex: i] _setTabBar: nil];
    }
  [_items release];
  [super dealloc];
}

- (BOOL) isFlipped
{
  return YES;
}

- (BOOL) isOpaque
{
  return YES;
}

- (NSSize) intrinsicContentSize
{
  return NSMakeSize(NSViewNoIntrinsicMetric, [GSTabBarCurrentTheme() tabBarHeight]);
}

/* ---- Items --------------------------------------------------------------- */

- (NSArray *) items
{
  return [[_items copy] autorelease];
}

- (NSUInteger) numberOfItems
{
  return [_items count];
}

- (GSTabBarItem *) itemAtIndex: (NSUInteger)index
{
  return [_items objectAtIndex: index];
}

- (NSUInteger) indexOfItem: (GSTabBarItem *)item
{
  return [_items indexOfObjectIdenticalTo: item];
}

- (NSUInteger) indexOfItemWithIdentifier: (id)identifier
{
  NSUInteger i;

  for (i = 0; i < [_items count]; i++)
    {
      id other = [[_items objectAtIndex: i] identifier];

      if (other == identifier || [other isEqual: identifier])
        {
          return i;
        }
    }
  return NSNotFound;
}

- (NSUInteger) indexOfItemWithRepresentedObject: (id)object
{
  NSUInteger i;

  for (i = 0; i < [_items count]; i++)
    {
      id other = [[_items objectAtIndex: i] representedObject];

      if (other == object || [other isEqual: object])
        {
          return i;
        }
    }
  return NSNotFound;
}

- (void) _changed
{
  [self _clampScrollOffset];
  if (_mouseInside)
    [self _hoverAtPoint: _mousePoint];
  else
    [self _setHovered: -1 overClose: NO];
  [self _updateToolTips];
  [self setNeedsDisplay: YES];
}

- (void) addItem: (GSTabBarItem *)item
{
  [self insertItem: item atIndex: [_items count]];
}

- (void) insertItem: (GSTabBarItem *)item atIndex: (NSUInteger)index
{
  if (item == nil)
    {
      return;
    }
  if ([item tabBar] != nil)
    {
      [NSException raise: NSInvalidArgumentException
                  format: @"%@ already belongs to a tab bar", item];
    }
  _closingTabWidth = 0;
  [_items insertObject: item atIndex: index];
  [item _setTabBar: self];
  if (_selectedItem == nil)
    {
      [self selectItem: item];
    }
  [self _changed];
}

- (void) removeItem: (GSTabBarItem *)item
{
  NSUInteger index = [self indexOfItem: item];

  if (index != NSNotFound)
    {
      [self removeItemAtIndex: index];
    }
}

- (void) removeItemAtIndex: (NSUInteger)index
{
  GSTabBarItem *item = [[_items objectAtIndex: index] retain];

  /* Keep the next tab's close button under the mouse, including when a
   * delegate removes a tab itself. Resume sharing the space on mouse exit. */
  if (_mouseInside && _closingTabWidth == 0)
    {
      _closingTabWidth = [self _tabWidth];
      _closingScrollOffset = _scrollOffset;
    }
  [item _setTabBar: nil];
  [_items removeObjectAtIndex: index];
  if ([_items count] == 0)
    {
      _closingTabWidth = 0;
    }
  if (item == _selectedItem)
    {
      _selectedItem = nil;
      if ([_items count] > 0)
        {
          /* The tab that takes the closed one's place, as in browsers. */
          [self selectItemAtIndex: MIN(index, [_items count] - 1)];
        }
    }
  [item release];
  [self _changed];
}

- (void) removeAllItems
{
  NSUInteger i;

  for (i = 0; i < [_items count]; i++)
    {
      [[_items objectAtIndex: i] _setTabBar: nil];
    }
  [_items removeAllObjects];
  _selectedItem = nil;
  _closingTabWidth = 0;
  _scrollOffset = 0;
  [self _changed];
}

- (void) moveItemAtIndex: (NSUInteger)from toIndex: (NSUInteger)to
{
  GSTabBarItem *item;

  if (from == to || from >= [_items count] || to >= [_items count])
    {
      return;
    }
  item = [[_items objectAtIndex: from] retain];
  [_items removeObjectAtIndex: from];
  [_items insertObject: item atIndex: to];
  [item release];
  [self _changed];
}

- (void) _itemDidChange: (GSTabBarItem *)item
{
  [self _updateToolTips];
  [self setNeedsDisplay: YES];
}

/* ---- Selection ----------------------------------------------------------- */

- (GSTabBarItem *) selectedItem
{
  return _selectedItem;
}

- (NSInteger) indexOfSelectedItem
{
  return _selectedItem ? (NSInteger)[self indexOfItem: _selectedItem] : -1;
}

- (void) selectItem: (GSTabBarItem *)item
{
  NSUInteger index = [self indexOfItem: item];

  if (item != nil && index == NSNotFound)
    {
      return;
    }
  _selectedItem = item;
  if (item != nil && _tabView != nil
      && index < (NSUInteger)[_tabView numberOfTabViewItems])
    {
      [_tabView selectTabViewItemAtIndex: index];
    }
  /* Selecting the neighbour of a closed tab must not move the bar. */
  if (_closingTabWidth == 0)
    [self scrollItemToVisible: item];
  [self setNeedsDisplay: YES];
}

- (void) selectItemAtIndex: (NSInteger)index
{
  [self selectItem: (index >= 0 && index < (NSInteger)[_items count])
    ? [_items objectAtIndex: index] : nil];
}

- (IBAction) selectNextItem: (id)sender
{
  NSUInteger count = [_items count];

  if (count > 1)
    {
      [self performSelectItemAtIndex: ([self indexOfSelectedItem] + 1) % count];
    }
}

- (IBAction) selectPreviousItem: (id)sender
{
  NSUInteger count = [_items count];

  if (count > 1)
    {
      [self performSelectItemAtIndex:
        ([self indexOfSelectedItem] + count - 1) % count];
    }
}

- (IBAction) closeSelectedItem: (id)sender
{
  if (_selectedItem != nil)
    {
      [self performCloseItemAtIndex: [self indexOfItem: _selectedItem]];
    }
}

- (BOOL) validateUserInterfaceItem: (id)item
{
  SEL action = [item action];

  if (sel_isEqual(action, @selector(selectNextItem:))
      || sel_isEqual(action, @selector(selectPreviousItem:)))
    {
      return [_items count] > 1;
    }
  if (sel_isEqual(action, @selector(closeSelectedItem:)))
    {
      return [_selectedItem isClosable];
    }
  return YES;
}

/* ---- Properties ---------------------------------------------------------- */

- (id<GSTabBarDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<GSTabBarDelegate>)delegate
{
  _delegate = delegate;
}

- (id) target
{
  return _target;
}

- (void) setTarget: (id)target
{
  _target = target;
}

- (SEL) action
{
  return _action;
}

- (void) setAction: (SEL)action
{
  _action = action;
}

- (NSTabView *) tabView
{
  return _tabView;
}

- (void) setTabView: (NSTabView *)tabView
{
  NSInteger index = [self indexOfSelectedItem];

  _tabView = tabView;
  if (index >= 0 && index < [_tabView numberOfTabViewItems])
    {
      [_tabView selectTabViewItemAtIndex: index];
    }
}

- (BOOL) allowsReordering
{
  return _allowsReordering;
}

- (void) setAllowsReordering: (BOOL)flag
{
  _allowsReordering = flag;
  [self setNeedsDisplay: YES];
}

- (BOOL) showsAddButton
{
  return _showsAddButton;
}

- (void) setShowsAddButton: (BOOL)flag
{
  if (_showsAddButton != flag)
    _closingTabWidth = 0;
  _showsAddButton = flag;
  [self _changed];
}

- (CGFloat) minimumTabWidth
{
  return _minimumTabWidth;
}

- (void) setMinimumTabWidth: (CGFloat)width
{
  if (_minimumTabWidth != MAX(1, width))
    _closingTabWidth = 0;
  _minimumTabWidth = MAX(1, width);
  _maximumTabWidth = MAX(_maximumTabWidth, _minimumTabWidth);
  [self _changed];
}

- (CGFloat) maximumTabWidth
{
  return _maximumTabWidth;
}

- (void) setMaximumTabWidth: (CGFloat)width
{
  if (_maximumTabWidth != MAX(1, width))
    _closingTabWidth = 0;
  _maximumTabWidth = MAX(1, width);
  _minimumTabWidth = MIN(_minimumTabWidth, _maximumTabWidth);
  [self _changed];
}

/* ---- Geometry ------------------------------------------------------------ */

/* The tabs sit in the tab area: the bar less its margins and the add
 * button. Tabs share it, within their limits; when they need more room they
 * scroll inside it. */
- (NSRect) _tabArea
{
  GSTabBarTheme *theme = GSTabBarCurrentTheme();
  NSRect   bounds = [self bounds];
  CGFloat  margin = [theme tabBarMargin];
  CGFloat  add = _showsAddButton
    ? [theme tabBarAddButtonWidth] + [theme tabBarItemSpacing] : 0;

  return NSMakeRect(NSMinX(bounds) + margin, NSMinY(bounds),
                    MAX(0, NSWidth(bounds) - 2 * margin - add),
                    NSHeight(bounds));
}

- (CGFloat) _tabWidth
{
  NSUInteger count = [_items count];
  CGFloat    spacing = [GSTabBarCurrentTheme() tabBarItemSpacing];
  CGFloat    width;

  if (count == 0)
    {
      return 0;
    }
  if (_closingTabWidth > 0)
    {
      return _closingTabWidth;
    }
  width = floor((NSWidth([self _tabArea]) - (count - 1) * spacing) / count);
  return MAX(_minimumTabWidth, MIN(_maximumTabWidth, width));
}

- (CGFloat) _contentWidth
{
  NSUInteger count = [_items count];

  if (count == 0)
    {
      return 0;
    }
  return count * [self _tabWidth]
    + (count - 1) * [GSTabBarCurrentTheme() tabBarItemSpacing];
}

- (void) _clampScrollOffset
{
  CGFloat contentWidth = [self _contentWidth];
  CGFloat limit = MAX(0, contentWidth - NSWidth([self _tabArea]));

  /* While closing tabs, allow space after the last tab so that clamping
   * does not slide the remaining close buttons to the right. */
  if (_closingTabWidth > 0)
    {
      limit = MAX(limit, MIN(_closingScrollOffset,
                            MAX(0, contentWidth - _closingTabWidth)));
    }

  _scrollOffset = MAX(0, MIN(limit, _scrollOffset));
}

- (NSRect) rectForItemAtIndex: (NSUInteger)index
{
  NSRect  area = [self _tabArea];
  CGFloat width = [self _tabWidth];
  CGFloat spacing = [GSTabBarCurrentTheme() tabBarItemSpacing];

  if (index >= [_items count])
    {
      return NSZeroRect;
    }
  [self _clampScrollOffset];
  return NSMakeRect(NSMinX(area) + index * (width + spacing) - _scrollOffset,
                    NSMinY(area), width, NSHeight(area));
}

- (BOOL) _showsCloseButtonAtIndex: (NSUInteger)index
{
  GSTabBarItem *item = [_items objectAtIndex: index];

  return [item isClosable]
    && (item == _selectedItem || (NSInteger)index == _hoveredIndex
        || !_canHover);
}

- (NSRect) closeButtonRectForItemAtIndex: (NSUInteger)index
{
  if (index >= [_items count] || ![[_items objectAtIndex: index] isClosable])
    {
      return NSZeroRect;
    }
  return [GSTabBarCurrentTheme()
           tabBarCloseButtonRectForItemRect: [self rectForItemAtIndex: index]
                                     inView: self];
}

- (NSRect) addButtonRect
{
  GSTabBarTheme *theme = GSTabBarCurrentTheme();
  NSRect   area = [self _tabArea];

  if (!_showsAddButton)
    {
      return NSZeroRect;
    }
  return NSMakeRect(NSMinX(area) + MIN([self _contentWidth], NSWidth(area))
                      + ([_items count] ? [theme tabBarItemSpacing] : 0),
                    NSMinY(area), [theme tabBarAddButtonWidth],
                    NSHeight(area));
}

- (NSUInteger) indexOfItemAtPoint: (NSPoint)point
{
  NSUInteger i;

  if (!NSMouseInRect(point, [self _tabArea], YES))
    {
      return NSNotFound;
    }
  for (i = 0; i < [_items count]; i++)
    {
      if (NSMouseInRect(point, [self rectForItemAtIndex: i], YES))
        {
          return i;
        }
    }
  return NSNotFound;
}

- (void) scrollItemToVisible: (GSTabBarItem *)item
{
  NSUInteger index = [self indexOfItem: item];
  NSRect     area = [self _tabArea];
  NSRect     rect;

  if (item == nil || index == NSNotFound)
    {
      return;
    }
  rect = [self rectForItemAtIndex: index];
  if (NSMinX(rect) < NSMinX(area))
    {
      _scrollOffset -= NSMinX(area) - NSMinX(rect);
    }
  else if (NSMaxX(rect) > NSMaxX(area))
    {
      _scrollOffset += NSMaxX(rect) - NSMaxX(area);
    }
  [self _clampScrollOffset];
  [self _updateToolTips];
  [self setNeedsDisplay: YES];
}

- (void) setFrameSize: (NSSize)size
{
  if (size.width != NSWidth([self frame]))
    _closingTabWidth = 0;
  [super setFrameSize: size];
  if (_closingTabWidth == 0)
    [self scrollItemToVisible: _selectedItem];
  [self _updateToolTips];
}

/* ---- Tool tips and hover ------------------------------------------------- */

- (void) _updateToolTips
{
  NSRect     area = [self _tabArea];
  NSUInteger i;

  [self removeAllToolTips];
  for (i = 0; i < [_items count]; i++)
    {
      GSTabBarItem *item = [_items objectAtIndex: i];
      NSRect        rect = NSIntersectionRect([self rectForItemAtIndex: i], area);
      NSString     *tip = [item toolTip];

      if (!NSIsEmptyRect(rect) && [tip length] > 0)
        {
          [self addToolTipRect: rect owner: tip userData: NULL];
        }
    }
}

- (void) _addTrackingArea
{
  NSTrackingArea *area;
  NSArray        *areas = [self trackingAreas];
  NSUInteger      i;

  for (i = 0; i < [areas count]; i++)
    {
      if ([[areas objectAtIndex: i] owner] == self)
        {
          [self removeTrackingArea: [areas objectAtIndex: i]];
        }
    }
  area = [[NSTrackingArea alloc]
           initWithRect: [self bounds]
                options: NSTrackingMouseMoved | NSTrackingMouseEnteredAndExited
                         | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect
                  owner: self
               userInfo: nil];
  [self addTrackingArea: area];
  [area release];
  _canHover = YES;
}

- (void) viewDidMoveToWindow
{
  [super viewDidMoveToWindow];
  [self _mouseLeftBar];
  if ([self window] != nil)
    {
      [self _addTrackingArea];
      [[self window] setAcceptsMouseMovedEvents: YES];
    }
}

- (void) updateTrackingAreas
{
  [self _addTrackingArea];
  [super updateTrackingAreas];
}

- (void) _setHovered: (NSInteger)index overClose: (BOOL)overClose
{
  if (index != _hoveredIndex || overClose != _hoveringClose)
    {
      _hoveredIndex = index;
      _hoveringClose = overClose;
      [self setNeedsDisplay: YES];
    }
}

- (void) _hoverAtPoint: (NSPoint)point
{
  NSUInteger index;

  if (!NSMouseInRect(point, [self bounds], YES))
    {
      [self _mouseLeftBar];
      return;
    }
  _mouseInside = YES;
  _mousePoint = point;
  index = [self indexOfItemAtPoint: point];

  if (index == NSNotFound)
    {
      [self _setHovered: -1 overClose: NO];
    }
  else
    {
      [self _setHovered: index
              overClose: NSMouseInRect(point,
                           [self closeButtonRectForItemAtIndex: index], YES)];
    }
}

- (void) mouseMoved: (NSEvent *)event
{
  [self _hoverAtPoint:
    [self convertPoint: [event locationInWindow] fromView: nil]];
}

- (void) mouseEntered: (NSEvent *)event
{
  [self mouseMoved: event];
}

- (void) _mouseLeftBar
{
  _mouseInside = NO;
  if (_closingTabWidth > 0)
    {
      _closingTabWidth = 0;
      [self _clampScrollOffset];
      [self _updateToolTips];
      [self setNeedsDisplay: YES];
    }
  [self _setHovered: -1 overClose: NO];
}

- (void) mouseExited: (NSEvent *)event
{
  [self _mouseLeftBar];
}

/* ---- Drawing ------------------------------------------------------------- */

- (void) drawRect: (NSRect)rect
{
  GSTabBarTheme *theme = GSTabBarCurrentTheme();
  NSRect     area = [self _tabArea];
  NSUInteger i;

  [theme drawTabBarBackgroundInRect: [self bounds] inView: self];

  [NSGraphicsContext saveGraphicsState];
  NSRectClip(NSInsetRect(area, -1, 0));
  for (i = 0; i < [_items count]; i++)
    {
      NSRect            itemRect = [self rectForItemAtIndex: i];
      GSTabBarItemState state = 0;

      if (!NSIntersectsRect(itemRect, rect))
        {
          continue;
        }
      if ([_items objectAtIndex: i] == _selectedItem)
        state |= GSTabBarItemSelected;
      if ((NSInteger)i == _hoveredIndex)
        state |= GSTabBarItemHovered;
      if ((NSInteger)i == _pressedIndex)
        state |= GSTabBarItemPressed;
      if ([self _showsCloseButtonAtIndex: i])
        state |= GSTabBarItemShowsClose;
      if ((NSInteger)i == _hoveredIndex && _hoveringClose)
        state |= GSTabBarItemCloseHovered;
      if ((NSInteger)i == _pressedCloseIndex)
        state |= GSTabBarItemClosePressed;
      [theme drawTabBarItem: [_items objectAtIndex: i]
                     inRect: itemRect
                      state: state
                     inView: self];
    }
  [NSGraphicsContext restoreGraphicsState];

  if (_showsAddButton)
    {
      [theme drawTabBarAddButtonInRect: [self addButtonRect]
                           highlighted: _addButtonPressed
                                inView: self];
    }
}

/* ---- Events -------------------------------------------------------------- */

- (BOOL) acceptsFirstMouse: (NSEvent *)event
{
  return YES;
}

- (NSEvent *) _nextTrackingEvent
{
  return [NSApp nextEventMatchingMask: NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged
                            untilDate: [NSDate distantFuture]
                               inMode: NSEventTrackingRunLoopMode
                              dequeue: YES];
}

/* Tracks a click on a button-like part: it is pressed while the mouse is
 * inside. Returns whether the mouse went up inside. */
- (BOOL) _trackButtonInRect: (NSRect)rect flag: (NSInteger *)flag value: (NSInteger)value
{
  NSEvent *event;
  BOOL     inside = YES;

  *flag = value;
  [self setNeedsDisplay: YES];
  while ((event = [self _nextTrackingEvent]) != nil
         && [event type] != NSEventTypeLeftMouseUp)
    {
      NSPoint point = [self convertPoint: [event locationInWindow] fromView: nil];
      BOOL    now = NSMouseInRect(point, rect, YES);

      if (now != inside)
        {
          inside = now;
          *flag = inside ? value : -1;
          [self setNeedsDisplay: YES];
        }
    }
  *flag = -1;
  [self setNeedsDisplay: YES];
  return inside;
}

- (void) mouseDown: (NSEvent *)event
{
  NSPoint    point = [self convertPoint: [event locationInWindow] fromView: nil];
  NSUInteger index;

  [self _hoverAtPoint: point];
  if (_showsAddButton && NSMouseInRect(point, [self addButtonRect], YES))
    {
      NSInteger pressed = -1;

      _addButtonPressed = YES;
      if ([self _trackButtonInRect: [self addButtonRect] flag: &pressed value: 1])
        {
          _addButtonPressed = NO;
          [self performAdd];
        }
      _addButtonPressed = NO;
      [self setNeedsDisplay: YES];
      return;
    }

  index = [self indexOfItemAtPoint: point];
  if (index == NSNotFound)
    {
      return;
    }
  if ([self _showsCloseButtonAtIndex: index]
      && NSMouseInRect(point, [self closeButtonRectForItemAtIndex: index], YES))
    {
      if ([self _trackButtonInRect: [self closeButtonRectForItemAtIndex: index]
                              flag: &_pressedCloseIndex
                             value: index])
        {
          [self performCloseItemAtIndex: index];
        }
      return;
    }

  /* A tab is selected on mouse down, as in browsers, then may be dragged
   * to another place in the bar. */
  [self performSelectItemAtIndex: index];
  if ([self indexOfItem: _selectedItem] != index)
    {
      return;
    }
  {
    GSTabBarItem *item = [_items objectAtIndex: index];
    NSUInteger    from = index;
    BOOL          dragging = NO;
    NSEvent      *next;

    _pressedIndex = index;
    [self setNeedsDisplay: YES];
    while ((next = [self _nextTrackingEvent]) != nil
           && [next type] != NSEventTypeLeftMouseUp)
      {
        NSPoint    now = [self convertPoint: [next locationInWindow] fromView: nil];
        NSUInteger current = [self indexOfItem: item];
        NSUInteger target;

        if (!_allowsReordering)
          {
            continue;
          }
        if (!dragging && fabs(now.x - point.x) < GSTabBarDragThreshold)
          {
            continue;
          }
        dragging = YES;
        /* The dragged tab takes the place of the tab under the mouse once
         * the mouse is past that tab's middle. */
        target = [self indexOfItemAtPoint: NSMakePoint(now.x, NSMidY([self bounds]))];
        if (target == NSNotFound)
          {
            target = now.x < NSMinX([self _tabArea]) ? 0 : [_items count] - 1;
          }
        if (target != current)
          {
            NSRect targetRect = [self rectForItemAtIndex: target];

            if ((target > current && now.x > NSMidX(targetRect))
                || (target < current && now.x < NSMidX(targetRect)))
              {
                [self moveItemAtIndex: current toIndex: target];
                _pressedIndex = target;
                [self scrollItemToVisible: item];
              }
          }
      }
    _pressedIndex = -1;
    [self setNeedsDisplay: YES];
    if (dragging && [self indexOfItem: item] != from
        && [_delegate respondsToSelector:
          @selector(tabBar:didMoveItem:fromIndex:toIndex:)])
      {
        [_delegate tabBar: self
              didMoveItem: item
                fromIndex: from
                  toIndex: [self indexOfItem: item]];
      }
  }
}

/* A middle click closes the tab, as in browsers. */
- (void) otherMouseUp: (NSEvent *)event
{
  NSPoint    point = [self convertPoint: [event locationInWindow] fromView: nil];
  NSUInteger index = [self indexOfItemAtPoint: point];

  [self _hoverAtPoint: point];
  if ([event buttonNumber] == 2 && index != NSNotFound)
    {
      [self performCloseItemAtIndex: index];
      return;
    }
  [super otherMouseUp: event];
}

- (NSMenu *) menuForEvent: (NSEvent *)event
{
  NSPoint    point = [self convertPoint: [event locationInWindow] fromView: nil];
  NSUInteger index = [self indexOfItemAtPoint: point];

  if (index == NSNotFound)
    {
      return [super menuForEvent: event];
    }
  return [self menuForItemAtIndex: index];
}

- (void) scrollWheel: (NSEvent *)event
{
  CGFloat delta = [event deltaX] != 0 ? [event deltaX] : [event deltaY];

  if (([self _contentWidth] <= NSWidth([self _tabArea]) && _scrollOffset == 0)
      || delta == 0)
    {
      [super scrollWheel: event];
      return;
    }
  _scrollOffset -= delta * 10;
  [self _clampScrollOffset];
  [self _updateToolTips];
  [self _hoverAtPoint: [self convertPoint: [event locationInWindow] fromView: nil]];
  [self setNeedsDisplay: YES];
}

@end

/* ==== User actions ======================================================= */

@implementation GSTabBar (GSTabBarUserActions)

- (BOOL) performSelectItemAtIndex: (NSUInteger)index
{
  GSTabBarItem *item;

  if (index >= [_items count])
    {
      return NO;
    }
  item = [_items objectAtIndex: index];
  if (item == _selectedItem)
    {
      [self scrollItemToVisible: item];
      return YES;
    }
  if ([_delegate respondsToSelector: @selector(tabBar:shouldSelectItem:)]
      && ![_delegate tabBar: self shouldSelectItem: item])
    {
      [self setNeedsDisplay: YES];
      return NO;
    }
  [self selectItem: item];
  if (_closingTabWidth > 0)
    [self scrollItemToVisible: item];
  if (_action != NULL)
    {
      [NSApp sendAction: _action to: _target from: self];
    }
  if ([_delegate respondsToSelector: @selector(tabBar:didSelectItem:)])
    {
      [_delegate tabBar: self didSelectItem: item];
    }
  return YES;
}

- (BOOL) performCloseItemAtIndex: (NSUInteger)index
{
  GSTabBarItem *item;
  BOOL          wasSelected;

  if (index >= [_items count])
    {
      return NO;
    }
  item = [_items objectAtIndex: index];
  if (![item isClosable]
      || ([_delegate respondsToSelector: @selector(tabBar:shouldCloseItem:)]
          && ![_delegate tabBar: self shouldCloseItem: item]))
    {
      [self setNeedsDisplay: YES];
      return NO;
    }
  /* The delegate may have removed it itself. */
  index = [self indexOfItem: item];
  if (index == NSNotFound)
    {
      return YES;
    }
  [item retain];
  wasSelected = (item == _selectedItem);
  [self removeItemAtIndex: index];
  if ([_delegate respondsToSelector: @selector(tabBar:didCloseItem:)])
    {
      [_delegate tabBar: self didCloseItem: item];
    }
  /* The neighbour that took its place was selected by the user. */
  if (wasSelected && _selectedItem != nil)
    {
      if (_action != NULL)
        {
          [NSApp sendAction: _action to: _target from: self];
        }
      if ([_delegate respondsToSelector: @selector(tabBar:didSelectItem:)])
        {
          [_delegate tabBar: self didSelectItem: _selectedItem];
        }
    }
  [item release];
  return YES;
}

- (void) performMoveItemAtIndex: (NSUInteger)from toIndex: (NSUInteger)to
{
  GSTabBarItem *item;

  if (from == to || from >= [_items count] || to >= [_items count])
    {
      return;
    }
  item = [_items objectAtIndex: from];
  [self moveItemAtIndex: from toIndex: to];
  if ([_delegate respondsToSelector:
         @selector(tabBar:didMoveItem:fromIndex:toIndex:)])
    {
      [_delegate tabBar: self didMoveItem: item fromIndex: from toIndex: to];
    }
}

- (void) performAdd
{
  if ([_delegate respondsToSelector: @selector(tabBarDidClickAddButton:)])
    {
      [_delegate tabBarDidClickAddButton: self];
    }
}

- (void) _closeTabFromMenu: (id)sender
{
  NSUInteger index = [self indexOfItem: [sender representedObject]];

  if (index != NSNotFound)
    {
      [self performCloseItemAtIndex: index];
    }
}

- (void) _closeOtherTabsFromMenu: (id)sender
{
  GSTabBarItem *keep = [sender representedObject];
  NSArray      *items = [self items];
  NSUInteger    i;

  if ([self indexOfItem: keep] != NSNotFound)
    {
      [self performSelectItemAtIndex: [self indexOfItem: keep]];
    }
  for (i = [items count]; i > 0; i--)
    {
      GSTabBarItem *item = [items objectAtIndex: i - 1];
      NSUInteger    index = [self indexOfItem: item];

      if (item != keep && index != NSNotFound)
        {
          [self performCloseItemAtIndex: index];
        }
    }
}

- (NSMenu *) menuForItemAtIndex: (NSUInteger)index
{
  GSTabBarItem *item;
  NSMenu       *menu;
  NSMenuItem   *menuItem;
  NSUInteger    i;
  BOOL          others = NO;

  if (index >= [_items count])
    {
      return nil;
    }
  item = [_items objectAtIndex: index];
  if ([_delegate respondsToSelector: @selector(tabBar:menuForItem:)])
    {
      return [_delegate tabBar: self menuForItem: item];
    }
  for (i = 0; i < [_items count]; i++)
    {
      if (i != index && [[_items objectAtIndex: i] isClosable])
        {
          others = YES;
        }
    }
  menu = [[[NSMenu alloc] initWithTitle: @""] autorelease];
  [menu setAutoenablesItems: NO];
  menuItem = (NSMenuItem *)[menu addItemWithTitle: GSTabBarLocalizedString(@"Close Tab")
                                           action: @selector(_closeTabFromMenu:)
                                    keyEquivalent: @""];
  [menuItem setTarget: self];
  [menuItem setRepresentedObject: item];
  [menuItem setEnabled: [item isClosable]];
  menuItem = (NSMenuItem *)[menu addItemWithTitle: GSTabBarLocalizedString(@"Close Other Tabs")
                                           action: @selector(_closeOtherTabsFromMenu:)
                                    keyEquivalent: @""];
  [menuItem setTarget: self];
  [menuItem setRepresentedObject: item];
  [menuItem setEnabled: others];
  return menu;
}

@end

/* ==== Theme ============================================================== */

#ifdef GNUSTEP
/* The standard look, for providers that don't draw tab bars themselves:
 * raised tabs in the control colour, the selected one joined to the
 * content below. */
@implementation GSTheme (GSTabBar)

- (CGFloat) tabBarHeight
{
  return 28;
}

- (CGFloat) tabBarMargin
{
  return 4;
}

- (CGFloat) tabBarItemSpacing
{
  return 0;
}

- (CGFloat) tabBarAddButtonWidth
{
  return 24;
}

- (NSRect) tabBarCloseButtonRectForItemRect: (NSRect)itemRect
                                     inView: (GSTabBar *)bar
{
  return NSMakeRect(NSMaxX(itemRect) - 20, floor(NSMidY(itemRect) - 7) + 1,
                    14, 14);
}

- (void) drawTabBarBackgroundInRect: (NSRect)rect
                             inView: (GSTabBar *)bar
{
  NSRect bottom = NSMakeRect(NSMinX(rect), NSMaxY(rect) - 1, NSWidth(rect), 1);

  [[NSColor controlShadowColor] set];
  NSRectFill(rect);
  [[NSColor controlDarkShadowColor] set];
  NSRectFill(bottom);
}

/* A cross, or a dot for an edited document. */
static void
GSTabBarDrawCloseMark(NSRect rect, BOOL dot, NSColor *color)
{
  NSBezierPath *path;

  [color set];
  if (dot)
    {
      [[NSBezierPath bezierPathWithOvalInRect:
        NSInsetRect(rect, NSWidth(rect) / 2 - 3.5, NSHeight(rect) / 2 - 3.5)] fill];
      return;
    }
  rect = NSInsetRect(rect, 4, 4);
  path = [NSBezierPath bezierPath];
  [path moveToPoint: NSMakePoint(NSMinX(rect), NSMinY(rect))];
  [path lineToPoint: NSMakePoint(NSMaxX(rect), NSMaxY(rect))];
  [path moveToPoint: NSMakePoint(NSMinX(rect), NSMaxY(rect))];
  [path lineToPoint: NSMakePoint(NSMaxX(rect), NSMinY(rect))];
  [path setLineWidth: 1.5];
  [path setLineCapStyle: NSRoundLineCapStyle];
  [path stroke];
}

- (void) drawTabBarItem: (GSTabBarItem *)item
                 inRect: (NSRect)itemRect
                  state: (GSTabBarItemState)state
                 inView: (GSTabBar *)bar
{
  BOOL     selected = (state & GSTabBarItemSelected) != 0;
  NSRect   tab = NSMakeRect(NSMinX(itemRect), NSMinY(itemRect) + 3,
                            NSWidth(itemRect), NSHeight(itemRect) - 3);
  NSRect   close = [self tabBarCloseButtonRectForItemRect: itemRect inView: bar];
  NSRect   text;
  NSImage *image = [item image];
  CGFloat  x = NSMinX(tab) + 8;
  BOOL     showsClose = (state & GSTabBarItemShowsClose) != 0;
  BOOL     dot = [item isEdited] && !(state & GSTabBarItemCloseHovered);
  NSMutableParagraphStyle *style;
  NSDictionary *attributes;
  NSColor *textColor;

  /* The tab: lighter when selected, with a light left edge and dark
   * right edge; the selected tab covers the bar's bottom line. */
  if (selected)
    {
      [[NSColor controlBackgroundColor] set];
      NSRectFill(NSMakeRect(NSMinX(tab), NSMinY(tab), NSWidth(tab), NSHeight(tab)));
    }
  else
    {
      [((state & GSTabBarItemHovered) ? [NSColor controlHighlightColor]
                                       : [NSColor controlColor]) set];
      NSRectFill(NSMakeRect(NSMinX(tab), NSMinY(tab), NSWidth(tab), NSHeight(tab) - 1));
    }
  [[NSColor controlLightHighlightColor] set];
  NSRectFill(NSMakeRect(NSMinX(tab), NSMinY(tab), NSWidth(tab), 1));
  NSRectFill(NSMakeRect(NSMinX(tab), NSMinY(tab), 1, NSHeight(tab) - (selected ? 0 : 1)));
  [[NSColor controlDarkShadowColor] set];
  NSRectFill(NSMakeRect(NSMaxX(tab) - 1, NSMinY(tab), 1, NSHeight(tab) - (selected ? 0 : 1)));

  if (image != nil)
    {
      NSSize size = NSMakeSize(16, 16);
      NSRect imageRect = NSMakeRect(x, floor(NSMidY(tab) - size.height / 2),
                                    size.width, size.height);

      [image drawInRect: imageRect
               fromRect: NSZeroRect
              operation: NSCompositeSourceOver
               fraction: (state & GSTabBarItemDisabled) ? 0.5 : 1.0
         respectFlipped: YES
                  hints: nil];
      x += size.width + 4;
    }

  textColor = (state & GSTabBarItemDisabled) ? [NSColor disabledControlTextColor]
                                              : [NSColor controlTextColor];
  style = [[[NSParagraphStyle defaultParagraphStyle] mutableCopy] autorelease];
  [style setLineBreakMode: NSLineBreakByTruncatingTail];
  attributes = [NSDictionary dictionaryWithObjectsAndKeys:
    selected ? [NSFont boldSystemFontOfSize: 0] : [NSFont systemFontOfSize: 0],
    NSFontAttributeName, textColor, NSForegroundColorAttributeName,
    style, NSParagraphStyleAttributeName, nil];
  text = NSMakeRect(x, NSMinY(tab), NSMaxX(tab) - x - 6, NSHeight(tab));
  if ([item isClosable] || [item isEdited])
    {
      text.size.width = NSMinX(close) - x - 4;
    }
  {
    NSSize size = [[item title] sizeWithAttributes: attributes];

    text.origin.y = floor(NSMidY(tab) - size.height / 2);
    text.size.height = size.height;
  }
  [[item title] drawInRect: text withAttributes: attributes];

  if (showsClose || [item isEdited])
    {
      if (state & (GSTabBarItemCloseHovered | GSTabBarItemClosePressed))
        {
          [((state & GSTabBarItemClosePressed) ? [NSColor controlShadowColor]
                                                : [NSColor controlHighlightColor]) set];
          [[NSBezierPath bezierPathWithRoundedRect: close xRadius: 3 yRadius: 3] fill];
        }
      GSTabBarDrawCloseMark(close, dot || !showsClose, textColor);
    }
}

- (void) drawTabBarAddButtonInRect: (NSRect)rect
                       highlighted: (BOOL)highlighted
                            inView: (GSTabBar *)bar
{
  NSRect        mark = NSMakeRect(floor(NSMidX(rect)) - 5, floor(NSMidY(rect)) - 5, 10, 10);
  NSBezierPath *path = [NSBezierPath bezierPath];

  if (highlighted)
    {
      [[NSColor controlHighlightColor] set];
      [[NSBezierPath bezierPathWithRoundedRect: NSInsetRect(rect, 1, 4)
                                       xRadius: 3 yRadius: 3] fill];
    }
  [path moveToPoint: NSMakePoint(NSMidX(mark), NSMinY(mark))];
  [path lineToPoint: NSMakePoint(NSMidX(mark), NSMaxY(mark))];
  [path moveToPoint: NSMakePoint(NSMinX(mark), NSMidY(mark))];
  [path lineToPoint: NSMakePoint(NSMaxX(mark), NSMidY(mark))];
  [path setLineWidth: 1.5];
  [[NSColor controlTextColor] set];
  [path stroke];
}

@end
#endif
