/* GSLayerCompositing.h

   Private: how a layer-backed view draws its layer tree.

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the
   Free Software Foundation, 51 Franklin Street, Fifth Floor,
   Boston, MA 02110-1301, USA.
*/

#ifndef _GNUstep_H_GSLayerCompositing
#define _GNUstep_H_GSLayerCompositing

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class CALayer;
@class NSAffineTransform;
@class NSBitmapImageRep;
@class NSGraphicsContext;
@class NSView;

/* There is no window server compositing layers here.  A layer-backed
   view draws its layer tree when it draws, over its own content.  Each
   part keeps what it drew in a bitmap at the device's resolution:

   - the view, what its -drawRect: drew (see NSView.m);
   - each sublayer with content, what its delegate or contents drew.

   A change to a layer has the area it covers drawn again from these
   bitmaps, without the view's -drawRect: and without the delegates of
   layers that did not change. */

enum { GSCacheNone = -1, GSCacheEmpty = 0, GSCacheKept = 1 };

/* What a cache drew, kept for one device transform. */
@interface GSDeviceCache : NSObject
{
@public
  NSBitmapImageRep *_rep;
  NSGraphicsContext *_context;
  /* The bitmap context's graphics state, which composites the bitmap
     into other contexts. */
  NSInteger _gstate;
  /* The area the bitmap holds, in the user space it was drawn in; it lies
     on device pixels. */
  NSRect _rect;
  /* The device transform without the whole-pixel part of its translation:
     a cache is drawn again where that part is the same. */
  CGFloat _key[6];
  NSView *_focusView;
}
/* Makes the cache cover area of the context's user space.  Returns
   GSCacheKept when it still holds what it drew, GSCacheEmpty when it had to
   start again and holds nothing, and GSCacheNone when it can't hold the
   area (a transform that rotates, or an area too large). */
- (int) coverArea: (NSRect)area inContext: (NSGraphicsContext *)context;
- (NSRect) rect;
/* Sets up drawing into the bitmap in the user space of the context the
   cache covers, cleared and clipped to clip.  focusView, when not nil, is
   the view that draws.  Returns the context to give back to -endDrawing:. */
- (NSGraphicsContext *) beginDrawingInRect: (NSRect)clip
                                  focusView: (NSView *)focusView
                                  inContext: (NSGraphicsContext *)context;
- (void) endDrawing: (NSGraphicsContext *)previous;
/* Draws the part of the cache in clip into the current context. */
- (void) compositeInRect: (NSRect)clip fraction: (CGFloat)fraction;
- (void) discard;
@end

/* Set while a layer tree is drawn.  Delegates may set up layers as they
   draw them: that changes nothing on screen, and drawing again would never
   end. */
extern unsigned GSLayerDrawingDepth;

/* Draws the sublayers of layer into the current context, whose user space
   is the layer's own.  dirty is what to draw and visible what can be seen of
   the layer, both in its coordinates.  With cache NO, nothing is kept: for
   printing, and for transforms a cache can't follow. */
void GSCompositeSublayers(CALayer *layer, NSRect dirty, NSRect visible,
                          CGFloat opacity, BOOL cache);
/* A layer's background and border around bounds.  A view's layer has them
   under and over the view's content, around the view's bounds. */
void GSDrawLayerBackground(CALayer *layer, NSRect bounds, CGFloat opacity);
void GSDrawLayerBorder(CALayer *layer, NSRect bounds, CGFloat opacity);
BOOL GSLayerDrawsAppearance(CALayer *layer);

/* NSView.m: has view draw rect again because its layers changed there.
   With content YES, what the view itself drew there changed too. */
void GSLayerInvalidateView(NSView *view, NSRect rect, BOOL content);

#endif
