/* Implementation of class NSTouchBar
   Copyright (C) 2019 Free Software Foundation, Inc.
   
   By: Gregory Casamento
   Date: Mon Jan 20 10:35:18 EST 2020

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
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import <AppKit/NSTouchBar.h>

#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSSet.h>
#import "GNUstepBase/GNUstep.h"

static BOOL automaticCustomizeTouchBarMenuItemEnabled = NO;

@implementation NSTouchBar

+ (BOOL) isAutomaticCustomizeTouchBarMenuItemEnabled
{
  return automaticCustomizeTouchBarMenuItemEnabled;
}

+ (void) setAutomaticCustomizeTouchBarMenuItemEnabled: (BOOL)flag
{
  automaticCustomizeTouchBarMenuItemEnabled = flag;
}

- (instancetype) init
{
  if ((self = [super init]) != nil)
    {
      _defaultItemIdentifiers = [NSArray new];
      _customizationAllowedItemIdentifiers = [NSArray new];
      _customizationRequiredItemIdentifiers = [NSArray new];
      _templateItems = [NSSet new];
      _items = [NSMutableDictionary new];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_customizationIdentifier);
  RELEASE(_customizationAllowedItemIdentifiers);
  RELEASE(_customizationRequiredItemIdentifiers);
  RELEASE(_defaultItemIdentifiers);
  RELEASE(_principalItemIdentifier);
  RELEASE(_escapeKeyReplacementItemIdentifier);
  RELEASE(_templateItems);
  RELEASE(_items);
  [super dealloc];
}

- (NSTouchBarCustomizationIdentifier) customizationIdentifier
{
  return _customizationIdentifier;
}

- (void) setCustomizationIdentifier: (NSTouchBarCustomizationIdentifier)identifier
{
  ASSIGNCOPY(_customizationIdentifier, identifier);
}

- (NSArray *) customizationAllowedItemIdentifiers
{
  return _customizationAllowedItemIdentifiers;
}

- (void) setCustomizationAllowedItemIdentifiers: (NSArray *)identifiers
{
  ASSIGNCOPY(_customizationAllowedItemIdentifiers, identifiers);
}

- (NSArray *) customizationRequiredItemIdentifiers
{
  return _customizationRequiredItemIdentifiers;
}

- (void) setCustomizationRequiredItemIdentifiers: (NSArray *)identifiers
{
  ASSIGNCOPY(_customizationRequiredItemIdentifiers, identifiers);
}

- (NSArray *) defaultItemIdentifiers
{
  return _defaultItemIdentifiers;
}

- (void) setDefaultItemIdentifiers: (NSArray *)identifiers
{
  ASSIGNCOPY(_defaultItemIdentifiers, identifiers);
}

- (NSArray *) itemIdentifiers
{
  return _defaultItemIdentifiers;
}

- (NSTouchBarItemIdentifier) principalItemIdentifier
{
  return _principalItemIdentifier;
}

- (void) setPrincipalItemIdentifier: (NSTouchBarItemIdentifier)identifier
{
  ASSIGNCOPY(_principalItemIdentifier, identifier);
}

- (NSTouchBarItemIdentifier) escapeKeyReplacementItemIdentifier
{
  return _escapeKeyReplacementItemIdentifier;
}

- (void) setEscapeKeyReplacementItemIdentifier: (NSTouchBarItemIdentifier)identifier
{
  ASSIGNCOPY(_escapeKeyReplacementItemIdentifier, identifier);
}

- (NSSet *) templateItems
{
  return _templateItems;
}

- (void) setTemplateItems: (NSSet *)items
{
  ASSIGNCOPY(_templateItems, items);
}

- (id<NSTouchBarDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<NSTouchBarDelegate>)delegate
{
  _delegate = delegate;
  [_items removeAllObjects];
}

- (BOOL) isVisible
{
  return NO;
}

- (NSTouchBarItem *) itemForIdentifier: (NSTouchBarItemIdentifier)identifier
{
  NSTouchBarItem	*item;

  if (identifier == nil)
    {
      return nil;
    }
  for (item in _templateItems)
    {
      if ([[item identifier] isEqual: identifier])
	{
	  return item;
	}
    }
  item = [_items objectForKey: identifier];
  if (item == nil
    && [_delegate respondsToSelector: @selector(touchBar:makeItemForIdentifier:)])
    {
      item = [_delegate touchBar: self makeItemForIdentifier: identifier];
      if (item != nil)
	{
	  [_items setObject: item forKey: identifier];
	}
    }
  return item;
}

@end

