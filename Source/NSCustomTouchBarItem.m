/* Implementation of class NSCustomTouchBarItem
   Copyright (C) 2019 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Thu Dec  5 12:44:26 EST 2019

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

#import <AppKit/NSCustomTouchBarItem.h>

#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import "GNUstepBase/GNUstep.h"

@implementation NSCustomTouchBarItem

- (void) dealloc
{
  RELEASE(_view);
  RELEASE(_viewController);
  RELEASE(_customizationLabel);
  [super dealloc];
}

- (NSView *) view
{
  if (_view == nil && _viewController != nil)
    {
      return [_viewController view];
    }
  return _view;
}

- (void) setView: (NSView *)view
{
  ASSIGN(_view, view);
}

- (NSViewController *) viewController
{
  return _viewController;
}

- (void) setViewController: (NSViewController *)viewController
{
  ASSIGN(_viewController, viewController);
}

- (NSString *) customizationLabel
{
  return _customizationLabel;
}

- (void) setCustomizationLabel: (NSString *)label
{
  ASSIGNCOPY(_customizationLabel, label);
}

@end

