/*
   CoreImage.h

   A stand-in for Apple's Core Image.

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

/* GNUstep has no Core Image.  These classes keep the values they are given,
 * so code written for macOS that sets up filters compiles and runs, but no
 * filter changes an image: see CIFilter.
 */

#if defined(__APPLE__)
#include_next <CoreImage/CoreImage.h>
#else

#ifndef _GNUstep_H_COREIMAGE
#define _GNUstep_H_COREIMAGE

#import <CoreImage/CIColor.h>
#import <CoreImage/CIVector.h>
#import <CoreImage/CIImage.h>
#import <CoreImage/CIFilter.h>

#endif /* _GNUstep_H_COREIMAGE */
#endif /* __APPLE__ */
