/*
   CIImage.h

   A stand-in for Core Image's CIImage.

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

#if defined(__APPLE__)
#include_next <CoreImage/CIImage.h>
#else

#ifndef _GNUstep_H_CIIMAGE
#define _GNUstep_H_CIIMAGE

#import <Foundation/Foundation.h>
#import <AppKit/NSImageRep.h>

@class NSBitmapImageRep;
@class CIColor;

/**
 * <p>An image for Core Image's filters.  Here it holds a bitmap, which it
 * draws with the AppKit additions below.  An image made from a CGImageRef
 * or a color has no bitmap, so it draws nothing; its CGImage isn't retained,
 * since GNUstep has no CGImageRetain() without Opal.</p>
 */
APPKIT_EXPORT_CLASS
@interface CIImage : NSObject <NSCopying>
{
  @private
  NSBitmapImageRep *_bitmap;
  CGImageRef _CGImage;
  CIColor *_color;
  CGRect _extent;
}

+ (instancetype) imageWithCGImage: (CGImageRef)image;
+ (instancetype) imageWithData: (NSData *)data;
+ (instancetype) imageWithContentsOfURL: (NSURL *)url;
/** An image of the color, with an infinite extent. */
+ (instancetype) imageWithColor: (CIColor *)color;
+ (instancetype) emptyImage;
- (instancetype) initWithCGImage: (CGImageRef)image;
- (instancetype) initWithData: (NSData *)data;
- (instancetype) initWithContentsOfURL: (NSURL *)url;
- (instancetype) initWithColor: (CIColor *)color;

/** The rectangle the image covers: the size of its bitmap, at the origin,
 * or an empty rectangle where there is none.
 */
@property (readonly) CGRect extent;
@property (readonly) CGImageRef CGImage;

/** Returns the outputImage of the filter named name, set up with params and
 * this image as its input image.
 */
- (CIImage *) imageByApplyingFilter: (NSString *)filterName
                withInputParameters: (NSDictionary *)params;
- (CIImage *) imageByApplyingFilter: (NSString *)filterName;
/** Returns an image covering the part of the extent inside rect. */
- (CIImage *) imageByCroppingToRect: (CGRect)rect;

@end

/* AppKit's additions to CIImage. */
@interface CIImage (NSAppKitAdditions)
- (instancetype) initWithBitmapImageRep: (NSBitmapImageRep *)bitmapImageRep;
- (void) drawInRect: (NSRect)rect
           fromRect: (NSRect)fromRect
          operation: (NSCompositingOperation)op
           fraction: (CGFloat)delta;
- (void) drawAtPoint: (NSPoint)point
            fromRect: (NSRect)fromRect
           operation: (NSCompositingOperation)op
            fraction: (CGFloat)delta;
@end

#endif /* _GNUstep_H_CIIMAGE */
#endif /* __APPLE__ */
