/* Implementation of class NSSplitViewController
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Mon 20 Jul 2020 12:55:02 AM EDT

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
#import <Foundation/NSArchiver.h>
#import <Foundation/NSException.h>

#import "AppKit/NSSplitView.h"
#import "AppKit/NSSplitViewController.h"
#import "AppKit/NSSplitViewItem.h"
#import "AppKit/NSView.h"
#import "NSViewPrivate.h"

#import "GSFastEnumeration.h"

#include <float.h>

const CGFloat NSSplitViewControllerAutomaticDimension = -FLT_MAX;

@interface NSSplitViewItem (GSSplitViewController)
- (void) _splitViewDidResizeSubviews;
@end

@implementation NSSplitViewController
- (instancetype) initWithNibName: (NSString *)nibNameOrNil
                          bundle: (NSBundle *)nibBundleOrNil
{
  self = [super initWithNibName: nibNameOrNil bundle: nibBundleOrNil];
  if (self != nil)
    {
      _splitViewItems = [[NSMutableArray alloc] init];
      _minimumThicknessForInlineSidebars = NSSplitViewControllerAutomaticDimension;
    }
  return self;
}

- (void) loadView
{
  if ([self nibName] != nil)
    {
      [super loadView];
    }
  else
    {
      NSSplitView *sv = [[NSSplitView alloc]
        initWithFrame: NSMakeRect(0, 0, 250, 200)];

      /* As in AppKit, a split view controller's own split view lays its
         panes out side by side, with a thin divider. */
      [sv setVertical: YES];
      [sv setDividerStyle: NSSplitViewDividerStyleThin];
      [self setSplitView: sv];
      RELEASE(sv);
    }
}

// return splitview...
- (NSSplitView *) splitView
{
  return (NSSplitView *)[self view];
}

- (void) setSplitView: (NSSplitView *)splitView
{
  [self setView: splitView];
  [splitView setDelegate: self];
}

- (NSSplitViewItem *) splitViewItemForViewController: (NSViewController *)vc
{
  FOR_IN (NSSplitViewItem*, svi, _splitViewItems)
    if ([svi viewController] == vc)
      {
        return svi;
      }
  END_FOR_IN (_splitViewItems);
  return nil;
}

- (CGFloat) minimumThicknessForInlineSidebars
{
  return _minimumThicknessForInlineSidebars;
}

- (void) setMinimumThicknessForInlineSidebars: (CGFloat)value
{
  _minimumThicknessForInlineSidebars = value;
}
  
// manage splitview items...
- (NSArray *) splitViewItems
{
  return _splitViewItems;
}

- (void) setSplitViewItems: (NSArray *)items
{
  NSArray *newItems = [items copy];
  NSArray *oldItems = [_splitViewItems copy];
  NSEnumerator *enumerator = [oldItems objectEnumerator];
  NSSplitViewItem *item;

  while ((item = [enumerator nextObject]) != nil)
    [self removeSplitViewItem: item];
  enumerator = [newItems objectEnumerator];
  while ((item = [enumerator nextObject]) != nil)
    [self addSplitViewItem: item];
  RELEASE(oldItems);
  RELEASE(newItems);
}

- (void) addSplitViewItem: (NSSplitViewItem *)item
{
  [self insertSplitViewItem: item atIndex: [_splitViewItems count]];
}

- (void) insertSplitViewItem: (NSSplitViewItem *)item atIndex: (NSInteger)index
{
  NSArray *precedingItems = [_splitViewItems subarrayWithRange: NSMakeRange(0, index)];
  NSSplitView *sv = [self splitView];
  NSViewController *vc = [item viewController];
  NSView *pane;
  NSUInteger childIndex = 0;
  NSUInteger paneIndex = 0;

  if (item == nil)
    [NSException raise: NSInvalidArgumentException format: @"Expected a split view item"];
  if ([vc parentViewController] == self)
    return;

  for (NSSplitViewItem *preceding in precedingItems)
    {
      NSViewController *controller = [preceding viewController];

      if (controller != nil)
        {
          childIndex++;
          if ([controller isViewLoaded] && [[controller view] superview] == sv)
            paneIndex++;
        }
    }
  pane = [vc view];
  if (vc != nil)
    {
      if ([vc parentViewController] != nil)
        AUTORELEASE(RETAIN(item));
      [super insertChildViewController: vc atIndex: childIndex];
    }
  [_splitViewItems insertObject: item atIndex: index];
  if (pane != nil)
    {
      [pane removeFromSuperview];
      [sv _insertSubview: pane atIndex: paneIndex];
    }
}

- (void) removeSplitViewItem: (NSSplitViewItem *)item
{
  NSUInteger index = [_splitViewItems indexOfObjectIdenticalTo: item];
  NSViewController *vc = [item viewController];
  NSUInteger childIndex = vc == nil ? NSNotFound
    : [[self childViewControllers] indexOfObjectIdenticalTo: vc];

  if (index == NSNotFound)
    return;
  if ([vc isViewLoaded] && [[vc view] superview] == [self splitView])
    [[vc view] removeFromSuperview];
  [_splitViewItems removeObjectAtIndex: index];
  if (childIndex != NSNotFound)
    [super removeChildViewControllerAtIndex: childIndex];
}

- (void) insertChildViewController: (NSViewController *)child atIndex: (NSInteger)index
{
  NSArray *children = [self childViewControllers];
  NSUInteger itemIndex = [_splitViewItems count];

  if (index < 0 || (NSUInteger)index > [children count] || child == nil)
    {
      [super insertChildViewController: child atIndex: index];
      return;
    }
  if ((NSUInteger)index < [children count])
    itemIndex = [_splitViewItems indexOfObjectIdenticalTo:
      [self splitViewItemForViewController: [children objectAtIndex: index]]];
  [self insertSplitViewItem: [NSSplitViewItem splitViewItemWithViewController: child]
                   atIndex: itemIndex];
}

- (void) removeChildViewControllerAtIndex: (NSInteger)index
{
  NSViewController *child = [[self childViewControllers] objectAtIndex: index];
  NSSplitViewItem *item = [self splitViewItemForViewController: child];

  if (item != nil)
    [self removeSplitViewItem: item];
  else
    [super removeChildViewControllerAtIndex: index];
}

- (void) dealloc
{
  RELEASE(_splitViewItems);
  [super dealloc];
}

// instance methods...
- (NSRect) splitView: (NSSplitView *)splitView additionalEffectiveRectOfDividerAtIndex: (NSInteger)dividerIndex
{
  return [splitView frame];
}

- (BOOL) splitView: (NSSplitView *)splitView canCollapseSubview: (NSView *)subview
{
  for (NSSplitViewItem *item in _splitViewItems)
    {
      if ([[item viewController] view] == subview)
        {
          return [item canCollapse];
        }
    }
  return NO;
}

- (NSRect) splitView: (NSSplitView *)splitView effectiveRect: (NSRect)proposedEffectiveRect forDrawnRect: (NSRect)drawnRect
    ofDividerAtIndex: (NSInteger)dividerIndex
{
  return proposedEffectiveRect;
}

- (BOOL) splitView:(NSSplitView *)splitView shouldCollapseSubview: (NSView *)subview forDoubleClickOnDividerAtIndex: (NSInteger)dividerIndex
{
  return [self splitView: splitView canCollapseSubview: subview];
}

- (void) splitViewDidResizeSubviews: (NSNotification *)notification
{
  for (NSSplitViewItem *item in _splitViewItems)
    {
      [item _splitViewDidResizeSubviews];
    }
}

- (BOOL) splitView: (NSSplitView *)splitView shouldHideDividerAtIndex: (NSInteger)dividerIndex
{
  return YES;
}

- (IBAction)toggleSidebar:(id)sender
{
  NSLog(@"Toggle");
}

// NSCoding
- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if (self == nil)
    {
      return nil;
    }
  _splitViewItems = [[NSMutableArray alloc] init];
  _minimumThicknessForInlineSidebars = NSSplitViewControllerAutomaticDimension;
  if ([coder allowsKeyedCoding])
    {
      if ([coder containsValueForKey: @"NSSplitView"])
        {
          NSSplitView *sv = [coder decodeObjectForKey: @"NSSplitView"];
          [self setSplitView: sv];
        }
      if ([coder containsValueForKey: @"NSSplitViewItems"])
        {
          NSArray *items = [coder decodeObjectForKey: @"NSSplitViewItems"];
          [_splitViewItems addObjectsFromArray: items];
          for (NSSplitViewItem *item in items)
            if ([item viewController] != nil)
              [super insertChildViewController: [item viewController]
                                       atIndex: [[self childViewControllers] count]];
        }
      if ([coder containsValueForKey: @"NSMinimumThicknessForInlineSidebars"])
        {
          _minimumThicknessForInlineSidebars =
            [coder decodeFloatForKey: @"NSMinimumThicknessForInlineSidebars"];
        }
    }
  else
    {
      NSSplitView *sv = [coder decodeObject];
      [self setSplitView: sv];
      NSArray *items = [coder decodeObject];
      [self setSplitViewItems: items];
      [coder decodeValueOfObjCType: @encode(CGFloat) at: &_minimumThicknessForInlineSidebars];
    }
  return self;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: [self splitView] forKey: @"NSSplitView"];
      [coder encodeObject: [self splitViewItems] forKey: @"NSSplitViewItems"];
      [coder encodeFloat: _minimumThicknessForInlineSidebars
                  forKey: @"NSMinimumThicknessForInlineSidebars"];
    }
  else
    {
      [coder encodeObject: [self splitView]];
      [coder encodeObject: [self splitViewItems]];
      [coder encodeValueOfObjCType: @encode(CGFloat)
                                at: &_minimumThicknessForInlineSidebars];
    }
}
@end
