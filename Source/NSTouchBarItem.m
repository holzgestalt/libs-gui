/* Implementation of class NSTouchBarItem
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
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import <AppKit/NSTouchBarItem.h>

#import "GNUstepBase/GNUstep.h"

const NSTouchBarItemPriority NSTouchBarItemPriorityHigh = 1000;
const NSTouchBarItemPriority NSTouchBarItemPriorityNormal = 0;
const NSTouchBarItemPriority NSTouchBarItemPriorityLow = -1000;

NSTouchBarItemIdentifier NSTouchBarItemIdentifierFixedSpaceSmall =
  @"NSTouchBarItemIdentifierFixedSpaceSmall";
NSTouchBarItemIdentifier NSTouchBarItemIdentifierFixedSpaceLarge =
  @"NSTouchBarItemIdentifierFixedSpaceLarge";
NSTouchBarItemIdentifier NSTouchBarItemIdentifierFlexibleSpace =
  @"NSTouchBarItemIdentifierFlexibleSpace";
NSTouchBarItemIdentifier NSTouchBarItemIdentifierOtherItemsProxy =
  @"NSTouchBarItemIdentifierOtherItemsProxy";
NSTouchBarItemIdentifier NSTouchBarItemIdentifierCandidateList =
  @"NSTouchBarItemIdentifierCandidateList";

@implementation NSTouchBarItem

- (instancetype) initWithIdentifier: (NSTouchBarItemIdentifier)identifier
{
  if ((self = [super init]) != nil)
    {
      _identifier = [identifier copy];
      _visibilityPriority = NSTouchBarItemPriorityNormal;
    }
  return self;
}

- (instancetype) init
{
  return [self initWithIdentifier: nil];
}

- (void) dealloc
{
  RELEASE(_identifier);
  [super dealloc];
}

- (NSTouchBarItemIdentifier) identifier
{
  return _identifier;
}

- (NSTouchBarItemPriority) visibilityPriority
{
  return _visibilityPriority;
}

- (void) setVisibilityPriority: (NSTouchBarItemPriority)priority
{
  _visibilityPriority = priority;
}

- (NSView *) view
{
  return nil;
}

- (NSViewController *) viewController
{
  return nil;
}

- (NSString *) customizationLabel
{
  return nil;
}

- (BOOL) isVisible
{
  return NO;
}

@end

