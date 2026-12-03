/*
   GSTitlebarAccessoryArea.h

   Copyright (C) 2026 Free Software Foundation, Inc.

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

#ifndef _GNUstep_H_GSTitlebarAccessoryArea
#define _GNUstep_H_GSTitlebarAccessoryArea

#import "AppKit/NSView.h"

@class NSArray;

/* Holds the views of a window's NSTitlebarAccessoryViewControllers.  It is a
 * subview of the GSWindowDecorationView, between the toolbar and the content.
 */
@interface GSTitlebarAccessoryArea : NSView
{
  NSArray *_controllers;
  BOOL _isLayingOut;
}
- (NSArray *) controllers;
- (void) setControllers: (NSArray *)controllers;

/* The height that the views need. */
- (CGFloat) heightFromLayout;
- (void) layoutAccessories;
@end

#endif
