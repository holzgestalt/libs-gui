/*
   NSAppearancePrivate.h

   How NSAppearance, NSColor and the views share the current appearance.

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

#ifndef _GNUstep_H_NSAppearancePrivate
#define _GNUstep_H_NSAppearancePrivate

#import "AppKit/NSAppearance.h"
#import "AppKit/NSColor.h"

@interface NSAppearance (GNUstepPrivate)
/* The appearance for everything that has none of its own: the one set with
   +setCurrentAppearance:, or else the one that the theme's colors are for. */
+ (NSAppearance *) _defaultAppearance;

/* Sets the appearance that this thread draws with, nil for the default one,
   and returns the one before. */
+ (NSAppearance *) _setDrawingAppearance: (NSAppearance *)appearance;

- (BOOL) _isDark;
@end

@interface NSColor (GNUstepAppearance)
/* Whether the theme's own system colors are light text on a dark ground. */
+ (BOOL) _systemColorsAreDark;
@end

#endif
