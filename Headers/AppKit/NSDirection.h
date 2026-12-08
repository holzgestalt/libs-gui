/* Definition of the NSHorizontalDirections and NSVerticalDirections types
   Copyright (C) 2026 Free Software Foundation, Inc.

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

#ifndef _GNUstep_H_NSDirection
#define _GNUstep_H_NSDirection
#import <AppKit/AppKitDefines.h>

#import <Foundation/NSObject.h>

#if OS_API_VERSION(MAC_OS_VERSION_15_0, GS_API_LATEST)

/** The horizontal directions something can move in, such as the divider
 * a column resize cursor moves. */
typedef NS_OPTIONS(NSUInteger, NSHorizontalDirections)
{
  NSHorizontalDirectionsLeft = (1 << 0),
  NSHorizontalDirectionsRight = (1 << 1),
  NSHorizontalDirectionsAll = (NSHorizontalDirectionsLeft
    | NSHorizontalDirectionsRight)
};

/** The vertical directions something can move in, such as the divider a
 * row resize cursor moves. */
typedef NS_OPTIONS(NSUInteger, NSVerticalDirections)
{
  NSVerticalDirectionsUp = (1 << 0),
  NSVerticalDirectionsDown = (1 << 1),
  NSVerticalDirectionsAll = (NSVerticalDirectionsUp | NSVerticalDirectionsDown)
};

#endif

#endif /* _GNUstep_H_NSDirection */
