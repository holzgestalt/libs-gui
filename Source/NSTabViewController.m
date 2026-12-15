/* Implementation of class NSTabViewController
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: 23-07-2020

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

#import "AppKit/NSTabViewController.h"
#import "AppKit/NSTabViewItem.h"
#import "AppKit/NSTabView.h"

#import "GSFastEnumeration.h"

@implementation NSTabViewController
- (instancetype) initWithNibName: (NSString *)nibNameOrNil
                          bundle: (NSBundle *)nibBundleOrNil
{
  self = [super initWithNibName: nibNameOrNil bundle: nibBundleOrNil];
  if (self != nil)
    {
      _transitionOptions = NSViewControllerTransitionAllowUserInteraction;
      _canPropagateSelectedChildViewControllerTitle = YES;
    }
  return self;
}

- (NSTabViewControllerTabStyle) tabStyle
{
  return _tabStyle;
}

- (void) setTabStyle: (NSTabViewControllerTabStyle)ts
{
  _tabStyle = ts;
}

- (void) loadView
{
  if ([self nibName] != nil)
    {
      [super loadView];
    }
  else
    {
      NSTabView *tv = [[NSTabView alloc]
        initWithFrame: NSMakeRect(0, 0, 250, 200)];

      [self setTabView: tv];
      RELEASE(tv);
    }
}

- (NSTabView *) tabView
{
  return (NSTabView *)[self view];
}

- (void) setTabView: (NSTabView *)tv
{
  for (NSUInteger i = [[self childViewControllers] count]; i > 0; i--)
    [super removeChildViewControllerAtIndex: i - 1];
  [self setView: tv];
  [tv setDelegate: self];
  for (NSTabViewItem *item in [tv tabViewItems])
    if ([item viewController] != nil)
      [super insertChildViewController: [item viewController]
                               atIndex: [[self childViewControllers] count]];
}

- (NSViewControllerTransitionOptions) transitionOptions
{
  return _transitionOptions;
}

- (void) setTransitionOptions: (NSViewControllerTransitionOptions)options
{
  _transitionOptions = options;
}

- (BOOL) canPropagateSelectedChildViewControllerTitle
{
  return _canPropagateSelectedChildViewControllerTitle;
}

- (void) setCanPropagateSelectedChildViewControllerTitle: (BOOL)flag
{
  _canPropagateSelectedChildViewControllerTitle = flag;
}

// Managing tabViewItems...
- (NSArray *) tabViewItems
{
  return [[self tabView] tabViewItems];
}

- (void) setTabViewItems: (NSArray *)items
{
  FOR_IN(NSTabViewItem*, item, items)
    [self addTabViewItem: item];
  END_FOR_IN(items);
}

- (NSTabViewItem *) tabViewItemForViewController: (NSViewController *)controller
{
  NSArray *tabViewItems = [[self tabView] tabViewItems];
  FOR_IN(NSTabViewItem*, tvi, tabViewItems)
    if ([tvi viewController] == controller)
      {
        return tvi;
      }
  END_FOR_IN(tabViewItems);
  return nil;
}

- (void) addTabViewItem: (NSTabViewItem *)item
{
  [self insertTabViewItem: item atIndex: [[self tabViewItems] count]];
}

- (void) insertTabViewItem: (NSTabViewItem *)item 
                   atIndex: (NSInteger)index
{
  NSArray *precedingItems;
  NSViewController *vc;

  if (item == nil)
    return;
  precedingItems = [[self tabViewItems] subarrayWithRange: NSMakeRange(0, index)];
  vc = [item viewController];
  if ([vc parentViewController] == self)
    return;
  if (vc != nil)
    {
      NSUInteger childIndex = 0;

      for (NSTabViewItem *preceding in precedingItems)
        if ([preceding viewController] != nil)
          childIndex++;
      if ([vc parentViewController] != nil)
        AUTORELEASE(RETAIN(item));
      [super insertChildViewController: vc atIndex: childIndex];
    }
  [[self tabView] insertTabViewItem: item atIndex: index];
}

- (void) removeTabViewItem: (NSTabViewItem *)item
{
  NSTabView *tv = [self tabView];
  NSViewController *vc = [item viewController];
  NSUInteger childIndex = vc == nil ? NSNotFound
    : [[self childViewControllers] indexOfObjectIdenticalTo: vc];

  if ([tv indexOfTabViewItem: item] == NSNotFound)
    return;
  if (childIndex != NSNotFound)
    [super removeChildViewControllerAtIndex: childIndex];
  [tv removeTabViewItem: item];
}

- (void) insertChildViewController: (NSViewController *)child atIndex: (NSInteger)index
{
  NSArray *children = [self childViewControllers];
  NSUInteger itemIndex = [[self tabViewItems] count];

  if (index < 0 || (NSUInteger)index > [children count] || child == nil)
    {
      [super insertChildViewController: child atIndex: index];
      return;
    }
  if ((NSUInteger)index < [children count])
    itemIndex = [[self tabView] indexOfTabViewItem:
      [self tabViewItemForViewController: [children objectAtIndex: index]]];
  [self insertTabViewItem: [NSTabViewItem tabViewItemWithViewController: child]
                 atIndex: itemIndex];
}

- (void) removeChildViewControllerAtIndex: (NSInteger)index
{
  NSViewController *child = [[self childViewControllers] objectAtIndex: index];
  NSTabViewItem *item = [self tabViewItemForViewController: child];

  if (item != nil)
    [self removeTabViewItem: item];
  else
    [super removeChildViewControllerAtIndex: index];
}

- (NSInteger) selectedTabViewItemIndex
{
  NSTabViewItem *selected = [[self tabView] selectedTabViewItem];

  if (selected == nil)
    {
      return -1;
    }
  return [[self tabView] indexOfTabViewItem: selected];
}

- (void) setSelectedTabViewItemIndex: (NSInteger)idx
{
  [[self tabView] selectTabViewItemAtIndex: idx];
  if (_canPropagateSelectedChildViewControllerTitle)
    {
      NSString *title = [[[[self tabView] tabViewItems]
        objectAtIndex: idx] label];
      if (title != nil)
        {
          [self setTitle: title];
        }
    }
}

// Responding to tabview actions...
- (BOOL)tabView:(NSTabView *)tabView 
  shouldSelectTabViewItem:(NSTabViewItem *)tabViewItem
{
  return YES;
}

- (void)tabView:(NSTabView *)tabView
  willSelectTabViewItem:(NSTabViewItem *)tabViewItem
{
  // not implemented
}

- (void)tabView:(NSTabView *)tabView 
  didSelectTabViewItem:(NSTabViewItem *)tabViewItem
{
  // not implemented
}

// Responding to toolbar actions...
- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar 
     itemForItemIdentifier:(NSToolbarItemIdentifier)itemIdentifier
     willBeInsertedIntoToolbar:(BOOL)flag
{
  return nil; 
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
  return [NSArray array];
}

- (NSArray *)toolbarSelectableItemIdentifiers:(NSToolbar *)toolbar
{
  return [NSArray array];
}

// NSCoding
- (instancetype) initWithCoder: (NSCoder *)coder
{
  self = [super initWithCoder: coder];
  if ([coder allowsKeyedCoding])
    {
      if ([coder containsValueForKey: @"NSTabView"])
        {
          NSTabView *tv = [coder decodeObjectForKey: @"NSTabView"];
          [self setTabView: tv];

          // Currently we only support the tabs being on the top or the bottom.
          // The rendering code doesn't support anything outside of these two
          // cases.  Here we force the use of the top case, when it is outside
          // of either of the cases we handle... this is temporary.  FIXME
          if ([tv tabViewType] != NSTopTabsBezelBorder &&
              [tv tabViewType] != NSBottomTabsBezelBorder)
            {
              [tv setTabViewType: NSTopTabsBezelBorder];
            }
        }

      if ([coder containsValueForKey: @"NSTabViewControllerCanPropagateSelectedChildViewControllerTitle"])
        {
          BOOL flag = [coder decodeBoolForKey: @"NSTabViewControllerCanPropagateSelectedChildViewControllerTitle"];
          [self setCanPropagateSelectedChildViewControllerTitle: flag];
        }
    }
  else
    {
      BOOL flag;
      [self setTabView: [coder decodeObject]]; // get tabview...
      [coder decodeValueOfObjCType: @encode(BOOL)
                                at: &flag];
      [self setCanPropagateSelectedChildViewControllerTitle: flag];
    }
  return self;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  if ([coder allowsKeyedCoding])
    {
      NSTabView *tv = [self tabView];
      [coder encodeObject: tv forKey: @"NSTabView"];
      [coder encodeBool: [self canPropagateSelectedChildViewControllerTitle]
                 forKey: @"NSTabViewControllerCanPropagateSelectedChildViewControllerTitle"];
    }
  else
    {
      BOOL flag = [self canPropagateSelectedChildViewControllerTitle];
      [coder encodeObject: [self tabView]]; // get tabview...
      [coder encodeValueOfObjCType: @encode(BOOL)
                                at: &flag];
    }
}
@end

