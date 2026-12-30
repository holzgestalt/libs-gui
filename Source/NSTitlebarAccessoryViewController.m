/* Implementation of class NSTitlebarAccessoryViewController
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

#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>

#import "AppKit/NSTitlebarAccessoryViewController.h"
#import "AppKit/NSWindow.h"
#import "GNUstepGUI/GSNativeView.h"
#import "GNUstepGUI/GSWindowDecorationView.h"
#import "GSTitlebarAccessoryArea.h"

@implementation NSTitlebarAccessoryViewController

- (void) _setDefaults
{
  _layoutAttribute = NSLayoutAttributeBottom;
  _automaticallyAdjustsSize = YES;
}

- (id) initWithNibName: (NSString *)nibNameOrNil
                bundle: (NSBundle *)nibBundleOrNil
{
  self = [super initWithNibName: nibNameOrNil bundle: nibBundleOrNil];
  if (self != nil)
    {
      [self _setDefaults];
    }
  return self;
}

- (id) initWithCoder: (NSCoder *)aDecoder
{
  self = [super initWithCoder: aDecoder];
  if (self != nil)
    {
      [self _setDefaults];
    }
  return self;
}

/* The view of the window that shows the receiver, or nil. */
- (GSWindowDecorationView *) _decorationView
{
  NSView *area = [self isViewLoaded] ? [[self view] superview] : nil;

  if ([area isKindOfClass: [GSTitlebarAccessoryArea class]])
    {
      return (GSWindowDecorationView *)[area superview];
    }
  return nil;
}

- (NSLayoutAttribute) layoutAttribute
{
  return _layoutAttribute;
}

- (void) setLayoutAttribute: (NSLayoutAttribute)attribute
{
  _layoutAttribute = attribute;
  [[self _decorationView] titlebarAccessoriesDidChange];
}

- (CGFloat) fullScreenMinHeight
{
  return _fullScreenMinHeight;
}

- (void) setFullScreenMinHeight: (CGFloat)height
{
  _fullScreenMinHeight = height;
}

- (BOOL) isHidden
{
  return _hidden;
}

- (void) setHidden: (BOOL)flag
{
  if (_hidden == flag)
    {
      return;
    }
  _hidden = flag;
  if ([self isViewLoaded])
    {
      [[self view] setHidden: flag];
    }
  [[self _decorationView] titlebarAccessoriesDidChange];
}

- (BOOL) automaticallyAdjustsSize
{
  return _automaticallyAdjustsSize;
}

- (void) setAutomaticallyAdjustsSize: (BOOL)flag
{
  _automaticallyAdjustsSize = flag;
}

- (void) removeFromParentViewController
{
  GSWindowDecorationView *decoration;

  if ([self parentViewController] != nil)
    {
      [super removeFromParentViewController];
      return;
    }

  decoration = [self _decorationView];
  if (decoration != nil)
    {
      NSMutableArray *controllers = [NSMutableArray arrayWithArray:
        [decoration titlebarAccessoryViewControllers]];
      [controllers removeObjectIdenticalTo: self];
      [decoration setTitlebarAccessoryViewControllers: controllers];
    }
}

@end

@implementation GSTitlebarAccessoryArea

/* Whether the view shares the row of those at the left and right. */
static BOOL
isAtSide(NSTitlebarAccessoryViewController *controller)
{
  switch ([controller layoutAttribute])
    {
      case NSLayoutAttributeLeft:
      case NSLayoutAttributeRight:
      case NSLayoutAttributeLeading:
      case NSLayoutAttributeTrailing:
        return YES;
      default:
        return NO;
    }
}

- (id) initWithFrame: (NSRect)frame
{
  self = [super initWithFrame: frame];
  if (self != nil)
    {
      [self setAutoresizesSubviews: NO];
    }
  return self;
}

- (void) dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver: self];
  RELEASE(_controllers);
  [super dealloc];
}

- (NSArray *) controllers
{
  return _controllers;
}

- (void) setControllers: (NSArray *)controllers
{
  NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
  NSArray *old = AUTORELEASE(RETAIN(_controllers));
  NSEnumerator *e;
  NSTitlebarAccessoryViewController *controller;

  ASSIGNCOPY(_controllers, controllers);

  e = [old objectEnumerator];
  while ((controller = [e nextObject]) != nil)
    {
      if ([_controllers indexOfObjectIdenticalTo: controller] == NSNotFound)
        {
          NSView *view = [controller view];

          [nc removeObserver: self
                        name: NSViewFrameDidChangeNotification
                      object: view];
          if ([view superview] == self)
            {
              [view removeFromSuperview];
            }
        }
    }

  e = [_controllers objectEnumerator];
  while ((controller = [e nextObject]) != nil)
    {
      NSView *view = [controller view];

      if (view != nil && [view superview] != self)
        {
          // It may still be in another window.
          [controller removeFromParentViewController];
          if ([controller isHidden])
            {
              [view setHidden: YES];
            }
          [self addSubview: view];
          [view setPostsFrameChangedNotifications: YES];
          [nc addObserver: self
                 selector: @selector(_accessoryFrameDidChange:)
                     name: NSViewFrameDidChangeNotification
                   object: view];
        }
    }
}

- (void) _accessoryFrameDidChange: (NSNotification *)notification
{
  if (!_isLayingOut)
    {
      [(GSWindowDecorationView *)[self superview]
        titlebarAccessoriesDidChange];
    }
}

/* The height of the row of views at the left and right. */
- (CGFloat) _heightOfSideRow
{
  NSEnumerator *e = [_controllers objectEnumerator];
  NSTitlebarAccessoryViewController *controller;
  CGFloat height = 0.0;

  while ((controller = [e nextObject]) != nil)
    {
      if (![controller isHidden] && isAtSide(controller))
        {
          height = MAX(height, NSHeight([[controller view] frame]));
        }
    }
  return height;
}

- (CGFloat) heightFromLayout
{
  NSEnumerator *e = [_controllers objectEnumerator];
  NSTitlebarAccessoryViewController *controller;
  CGFloat height = [self _heightOfSideRow];

  while ((controller = [e nextObject]) != nil)
    {
      if (![controller isHidden] && !isAtSide(controller))
        {
          height += NSHeight([[controller view] frame]);
        }
    }
  return height;
}

/* Stacks the views with the width of the window, downwards from y, and returns
 * the bottom of the last one.
 */
- (CGFloat) _layoutAtTop: (BOOL)atTop from: (CGFloat)y
{
  NSEnumerator *e = [_controllers objectEnumerator];
  NSTitlebarAccessoryViewController *controller;

  while ((controller = [e nextObject]) != nil)
    {
      if (![controller isHidden] && !isAtSide(controller)
        && ([controller layoutAttribute] == NSLayoutAttributeTop) == atTop)
        {
          NSView *view = [controller view];
          CGFloat height = NSHeight([view frame]);

          y -= height;
          [view setFrame: NSMakeRect(0.0, y, NSWidth([self bounds]), height)];
          /* The window's layout pass starts at its content view and doesn't
             reach an accessory: its constraints lay out what is in it at
             the size given here, as an island's do. */
          GSLayoutNativeIsland(view);
        }
    }
  return y;
}

- (void) layoutAccessories
{
  NSEnumerator *e = [_controllers objectEnumerator];
  NSTitlebarAccessoryViewController *controller;
  CGFloat rowHeight = [self _heightOfSideRow];
  CGFloat left = 0.0;
  CGFloat right = NSWidth([self bounds]);
  CGFloat y;

  _isLayingOut = YES;
  y = [self _layoutAtTop: YES from: NSHeight([self bounds])];
  y -= rowHeight;
  while ((controller = [e nextObject]) != nil)
    {
      if (![controller isHidden] && isAtSide(controller))
        {
          NSView *view = [controller view];
          NSLayoutAttribute attribute = [controller layoutAttribute];
          NSRect frame = [view frame];

          frame.origin.y = y + floor((rowHeight - NSHeight(frame)) / 2.0);
          if (attribute == NSLayoutAttributeLeft
            || attribute == NSLayoutAttributeLeading)
            {
              frame.origin.x = left;
              left += NSWidth(frame);
            }
          else
            {
              right -= NSWidth(frame);
              frame.origin.x = right;
            }
          [view setFrame: frame];
          GSLayoutNativeIsland(view);
        }
    }
  [self _layoutAtTop: NO from: y];
  _isLayingOut = NO;
}

@end
