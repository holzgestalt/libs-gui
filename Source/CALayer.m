/*
   CALayer.m

   A stand-in for Core Animation's CALayer.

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

#import <Foundation/Foundation.h>
#import "QuartzCore/CALayer.h"
#import "AppKit/NSAffineTransform.h"
#import "AppKit/NSBezierPath.h"
#import "AppKit/NSBitmapImageRep.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSColorSpace.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSGraphicsContext.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSView.h"
#import "GSLayerCompositing.h"
#import "GSLayerAnimation.h"
#import "GSLayerTransform.h"
#import "QuartzCore/CAAnimation.h"
#include <math.h>
#include <string.h>
#include <time.h>
#include <objc/runtime.h>

unsigned GSLayerDrawingDepth = 0;

/* A bitmap larger than this is not kept: the layer or view draws directly. */
#define GSCacheMaximumPixels (64 * 1024 * 1024)

/* Device rectangles, rounded out to whole pixels.  A little slack keeps
   a rectangle that floating point puts a hair over a pixel edge from
   growing by a pixel. */
static NSRect
deviceRectOf(NSAffineTransform *ctm, NSRect r)
{
  NSPoint a = [ctm transformPoint: r.origin];
  NSPoint b = [ctm transformPoint: NSMakePoint(NSMaxX(r), NSMaxY(r))];

  return NSMakeRect(MIN(a.x, b.x), MIN(a.y, b.y),
                    fabs(b.x - a.x), fabs(b.y - a.y));
}

static NSRect
pixelRect(NSRect r)
{
  CGFloat x0 = floor(NSMinX(r) + 1e-4), y0 = floor(NSMinY(r) + 1e-4);
  CGFloat x1 = ceil(NSMaxX(r) - 1e-4), y1 = ceil(NSMaxY(r) - 1e-4);

  if (x1 <= x0 || y1 <= y0)
    {
      return NSZeroRect;
    }
  return NSMakeRect(x0, y0, x1 - x0, y1 - y0);
}

static BOOL
containsRect(NSRect outer, NSRect inner)
{
  return NSMinX(inner) >= NSMinX(outer) - 1e-4
    && NSMinY(inner) >= NSMinY(outer) - 1e-4
    && NSMaxX(inner) <= NSMaxX(outer) + 1e-4
    && NSMaxY(inner) <= NSMaxY(outer) + 1e-4;
}

/* The device transform without the whole pixels of its translation, or NO
   for one that rotates or skews. */
static BOOL
transformKey(NSAffineTransform *ctm, CGFloat key[6])
{
  NSAffineTransformStruct m = [ctm transformStruct];

  if (fabs(m.m12) > 1e-9 || fabs(m.m21) > 1e-9
    || fabs(m.m11) < 1e-9 || fabs(m.m22) < 1e-9)
    {
      return NO;
    }
  key[0] = m.m11;
  key[1] = m.m22;
  key[2] = m.tX - floor(m.tX + 1e-6);
  key[3] = m.tY - floor(m.tY + 1e-6);
  key[4] = 0;
  key[5] = 0;
  return YES;
}

static BOOL
sameKey(const CGFloat a[6], const CGFloat b[6])
{
  int i;

  for (i = 0; i < 6; i++)
    {
      if (fabs(a[i] - b[i]) > 1e-6)
        {
          return NO;
        }
    }
  return YES;
}

@implementation GSDeviceCache

- (void) dealloc
{
  [self discard];
  [super dealloc];
}

- (void) discard
{
  if (_gstate != 0)
    {
      [_context GSUndefineGState: _gstate];
      _gstate = 0;
    }
  DESTROY(_context);
  DESTROY(_rep);
  _rect = NSZeroRect;
}

- (NSRect) rect
{
  return _rep != nil ? _rect : NSZeroRect;
}

- (int) coverArea: (NSRect)area inContext: (NSGraphicsContext *)context
{
  NSAffineTransform *ctm = [context GSCurrentCTM];
  NSAffineTransform *inverse;
  CGFloat key[6];
  NSRect device;

  if (!transformKey(ctm, key))
    {
      [self discard];
      return GSCacheNone;
    }
  if (_rep != nil && sameKey(key, _key) && containsRect(_rect, area))
    {
      return GSCacheKept;
    }
  [self discard];
  device = pixelRect(deviceRectOf(ctm, area));
  if (NSIsEmptyRect(device)
    || NSWidth(device) * NSHeight(device) > GSCacheMaximumPixels)
    {
      return GSCacheNone;
    }
  _rep = [[NSBitmapImageRep alloc]
           initWithBitmapDataPlanes: NULL
                         pixelsWide: (NSInteger)NSWidth(device)
                         pixelsHigh: (NSInteger)NSHeight(device)
                      bitsPerSample: 8
                    samplesPerPixel: 4
                           hasAlpha: YES
                           isPlanar: NO
                     colorSpaceName: NSDeviceRGBColorSpace
                        bytesPerRow: 0
                       bitsPerPixel: 32];
  if (_rep == nil)
    {
      return GSCacheNone;
    }
  memset([_rep bitmapData], 0, [_rep bytesPerRow] * [_rep pixelsHigh]);
  inverse = [ctm copy];
  [inverse invert];
  _rect = deviceRectOf(inverse, device);
  RELEASE(inverse);
  memcpy(_key, key, sizeof(_key));
  return GSCacheEmpty;
}

/* Where the bitmap lies on the device of context. */
- (NSRect) deviceRectInContext: (NSGraphicsContext *)context
{
  return pixelRect(deviceRectOf([context GSCurrentCTM], _rect));
}

- (NSGraphicsContext *) beginDrawingInRect: (NSRect)clip
                                  focusView: (NSView *)focusView
                                  inContext: (NSGraphicsContext *)context
{
  NSGraphicsContext *previous = [NSGraphicsContext currentContext];
  NSRect device = [self deviceRectInContext: context];
  NSAffineTransform *ctm = [[context GSCurrentCTM] copy];
  NSAffineTransform *shift = [NSAffineTransform transform];

  if (_context == nil)
    {
      _context = RETAIN([NSGraphicsContext
                          graphicsContextWithBitmapImageRep: _rep]);
      _gstate = [_context GSDefineGState];
    }
  [shift translateXBy: -NSMinX(device) yBy: -NSMinY(device)];
  [ctm appendTransform: shift];
  [NSGraphicsContext setCurrentContext: _context];
  [_context saveGraphicsState];
  [_context GSSetCTM: ctm];
  RELEASE(ctm);
  clip = NSIntersectionRect(clip, _rect);
  NSRectClip(clip);
  NSRectFillUsingOperation(clip, NSCompositeClear);
  _focusView = focusView;
  if (focusView != nil)
    {
      [_context lockFocusView: focusView inRect: clip];
    }
  return previous;
}

- (void) endDrawing: (NSGraphicsContext *)previous
{
  if (_focusView != nil)
    {
      [_context unlockFocusView: _focusView needsFlush: NO];
      _focusView = nil;
    }
  [_context restoreGraphicsState];
  [NSGraphicsContext setCurrentContext: previous];
}

- (void) compositeInRect: (NSRect)clip fraction: (CGFloat)fraction
{
  NSGraphicsContext *ctxt = [NSGraphicsContext currentContext];
  NSRect area = NSIntersectionRect(clip, _rect);
  NSRect device, part;

  if (_gstate == 0 || NSIsEmptyRect(area) || fraction <= 0)
    {
      return;
    }
  device = [self deviceRectInContext: ctxt];
  part = NSIntersectionRect(pixelRect(deviceRectOf([ctxt GSCurrentCTM], area)),
                            device);
  if (NSIsEmptyRect(part))
    {
      return;
    }
  /* In device space: the bitmap's pixels lie on the device's.  The source
     rectangle is in the bitmap's pixels, from its bottom left. */
  [ctxt saveGraphicsState];
  NSRectClip(area);
  [ctxt GSSetCTM: [NSAffineTransform transform]];
  [ctxt GSdraw: _gstate
       toPoint: part.origin
      fromRect: NSOffsetRect(part, -NSMinX(device), -NSMinY(device))
     operation: NSCompositeSourceOver
      fraction: MIN(fraction, 1.0)];
  [ctxt restoreGraphicsState];
}

@end

/* Opal's CGColorRef is an Objective-C object, but not declared as one, so
 * ASSIGN() can't be used for it. */
static void
setColor(CGColorRef *ivar, CGColorRef color)
{
  id old = (id)*ivar;

  *ivar = (CGColorRef)RETAIN((id)color);
  RELEASE(old);
}

/* Opal is loaded on its own, so its functions can't be called: read the
   color's components and color space from the object. */
static NSColor *
colorFromCGColor(CGColorRef color)
{
  id object = (id)color;
  Class class;
  Ivar componentsIvar, spaceIvar;
  CGFloat *components;
  id cgSpace;
  NSColorSpace *space;
  NSInteger count;

  if (object == nil)
    {
      return nil;
    }
  if ([object isKindOfClass: [NSColor class]])
    {
      return object;
    }
  class = object_getClass(object);
  componentsIvar = class_getInstanceVariable(class, "comps");
  spaceIvar = class_getInstanceVariable(class, "cspace");
  if (componentsIvar == NULL || spaceIvar == NULL)
    {
      return nil;
    }
  components = *(CGFloat **)((char *)object + ivar_getOffset(componentsIvar));
  cgSpace = *(id *)((char *)object + ivar_getOffset(spaceIvar));
  if (components == NULL || cgSpace == nil)
    {
      return nil;
    }
  space = AUTORELEASE([[NSColorSpace alloc]
                        initWithCGColorSpace: (CGColorSpaceRef)cgSpace]);
  count = [space numberOfColorComponents];
  if (space == nil || count <= 0)
    {
      return nil;
    }
  return [NSColor colorWithColorSpace: space
                           components: components
                                count: count + 1];
}

/* The outline of a layer's bounds, with its corner radius. */
static NSBezierPath *
boundsPath(CALayer *layer, NSRect bounds, CGFloat inset)
{
  bounds = NSInsetRect(bounds, inset, inset);
  CGFloat radius = MAX(0, [layer cornerRadius] - inset);

  if (radius <= 0)
    {
      return [NSBezierPath bezierPathWithRect: bounds];
    }
  radius = MIN(radius, MIN(NSWidth(bounds), NSHeight(bounds)) / 2);
  return [NSBezierPath bezierPathWithRoundedRect: bounds
                                         xRadius: radius
                                         yRadius: radius];
}

BOOL
GSLayerDrawsAppearance(CALayer *layer)
{
  return [layer backgroundColor] != NULL
    || ([layer borderColor] != NULL && [layer borderWidth] > 0);
}

void
GSDrawLayerBackground(CALayer *layer, NSRect bounds, CGFloat opacity)
{
  NSColor *color = colorFromCGColor([layer backgroundColor]);

  if (color == nil || opacity <= 0)
    {
      return;
    }
  [NSGraphicsContext saveGraphicsState];
  [[color colorWithAlphaComponent: [color alphaComponent] * opacity] set];
  [boundsPath(layer, bounds, 0) fill];
  [NSGraphicsContext restoreGraphicsState];
}

void
GSDrawLayerBorder(CALayer *layer, NSRect bounds, CGFloat opacity)
{
  NSColor *color = colorFromCGColor([layer borderColor]);
  CGFloat width = [layer borderWidth];
  NSBezierPath *path;

  if (color == nil || width <= 0 || opacity <= 0)
    {
      return;
    }
  /* Core Animation draws the border inside the bounds. */
  path = boundsPath(layer, bounds, width / 2);
  [path setLineWidth: width];
  [NSGraphicsContext saveGraphicsState];
  [[color colorWithAlphaComponent: [color alphaComponent] * opacity] set];
  [path stroke];
  [NSGraphicsContext restoreGraphicsState];
}

/* The layer tree, and the area of a view a layer covers.  That is where
   the layer is shown: where its animations have it now. */

/* What rect covers when transformed. */
static NSRect
transformedRect(NSAffineTransform *t, NSRect r)
{
  NSPoint p[4];
  CGFloat x0, y0, x1, y1;
  int i;

  p[0] = [t transformPoint: r.origin];
  p[1] = [t transformPoint: NSMakePoint(NSMaxX(r), NSMinY(r))];
  p[2] = [t transformPoint: NSMakePoint(NSMinX(r), NSMaxY(r))];
  p[3] = [t transformPoint: NSMakePoint(NSMaxX(r), NSMaxY(r))];
  x0 = x1 = p[0].x;
  y0 = y1 = p[0].y;
  for (i = 1; i < 4; i++)
    {
      x0 = MIN(x0, p[i].x);
      x1 = MAX(x1, p[i].x);
      y0 = MIN(y0, p[i].y);
      y1 = MAX(y1, p[i].y);
    }
  return NSMakeRect(x0, y0, x1 - x0, y1 - y0);
}

static NSAffineTransform *
affine(CATransform3D m)
{
  NSAffineTransform *t = [NSAffineTransform transform];
  NSAffineTransformStruct s = { m.m11, m.m12, m.m21, m.m22, m.m41, m.m42 };

  [t setTransformStruct: s];
  return t;
}

static NSAffineTransform *
translation(CGFloat x, CGFloat y)
{
  NSAffineTransform *t = [NSAffineTransform transform];

  [t translateXBy: x yBy: y];
  return t;
}

/* The point of a layer's bounds its anchor point is. */
static NSPoint
anchorInBounds(CALayer *layer)
{
  NSRect b = [layer bounds];
  NSPoint a = [layer anchorPoint];

  return NSMakePoint(NSMinX(b) + a.x * NSWidth(b),
                     NSMinY(b) + a.y * NSHeight(b));
}

/* Maps a layer's coordinates to its superlayer's, for the layer itself and
   its superlayer as given: around its anchor point, it is transformed and
   then placed at its position; the superlayer's sublayer transform goes
   around the superlayer's anchor point. */
static NSAffineTransform *
layerToSuperlayer(CALayer *layer, CALayer *superlayer)
{
  NSAffineTransform *t = [NSAffineTransform transform];
  NSPoint anchor = anchorInBounds(layer);
  NSPoint position = [layer position];

  [t appendTransform: translation(-anchor.x, -anchor.y)];
  if (!CATransform3DIsIdentity([layer transform]))
    {
      [t appendTransform: affine([layer transform])];
    }
  [t appendTransform: translation(position.x, position.y)];
  if (superlayer != nil
      && !CATransform3DIsIdentity([superlayer sublayerTransform]))
    {
      NSPoint around = anchorInBounds(superlayer);

      [t appendTransform: translation(-around.x, -around.y)];
      [t appendTransform: affine([superlayer sublayerTransform])];
      [t appendTransform: translation(around.x, around.y)];
    }
  return t;
}

/* Whether a layer is just moved into its superlayer. */
static BOOL
isOffset(CALayer *layer, CALayer *superlayer)
{
  return CATransform3DIsIdentity([layer transform])
    && (superlayer == nil
        || CATransform3DIsIdentity([superlayer sublayerTransform]));
}

static NSRect
inSuperlayer(CALayer *layer, NSRect r)
{
  CALayer *shown = [layer presentationLayer];
  CALayer *superShown = [[layer superlayer] presentationLayer];
  NSRect frame, bounds;

  if (!isOffset(shown, superShown))
    {
      return transformedRect(layerToSuperlayer(shown, superShown), r);
    }
  frame = [shown frame];
  bounds = [shown bounds];

  return NSOffsetRect(r, NSMinX(frame) - NSMinX(bounds),
                      NSMinY(frame) - NSMinY(bounds));
}

static NSRect layerExtent(CALayer *layer);

/* Whether a layer casts a shadow.  A layer that masks to its bounds
   clips its shadow away, as in Core Animation. */
static BOOL
castsShadow(CALayer *shown)
{
  return [shown shadowOpacity] > 0 && ![shown masksToBounds];
}

/* How far a shadow's blur reaches beyond what casts it. */
static CGFloat
shadowSpread(CALayer *shown)
{
  return ceil(1.5 * MAX(0, [shown shadowRadius])) + 1;
}

/* What a layer and its sublayers draw, in its own coordinates. */
static NSRect
contentExtent(CALayer *layer)
{
  CALayer *shown = [layer presentationLayer];
  NSRect extent = [shown bounds];

  if (![shown masksToBounds])
    {
      NSEnumerator *e = [[layer sublayers] objectEnumerator];
      CALayer *sublayer;

      while ((sublayer = [e nextObject]) != nil)
        {
          if (![[sublayer presentationLayer] isHidden])
            {
              extent = NSUnionRect(extent,
                inSuperlayer(sublayer, layerExtent(sublayer)));
            }
        }
    }
  return extent;
}

/* What a layer and its sublayers can cover, in its own coordinates: what
   they draw and the shadow of it. */
static NSRect
layerExtent(CALayer *layer)
{
  CALayer *shown = [layer presentationLayer];
  NSRect extent = contentExtent(layer);

  if (castsShadow(shown))
    {
      CGFloat spread = shadowSpread(shown);
      NSSize offset = [shown shadowOffset];

      extent = NSUnionRect(extent, NSOffsetRect(NSInsetRect(extent,
        -spread, -spread), offset.width, offset.height));
    }
  return extent;
}

/* The view whose layer is the root of layer's tree, if it is shown there,
   and the area of the view the layer covers.  A view's layer covers the
   view's bounds. */
static NSView *
layerArea(CALayer *layer, NSRect *area)
{
  CALayer *root = layer;
  NSRect r = NSZeroRect;
  id view;

  /* A presentation layer is not in a tree. */
  if ([layer modelLayer] != layer)
    {
      return nil;
    }
  if ([layer superlayer] != nil)
    {
      r = inSuperlayer(layer, layerExtent(layer));
      for (root = [layer superlayer]; [root superlayer] != nil;
           root = [root superlayer])
        {
          CALayer *shown = [root presentationLayer];

          if ([shown isHidden])
            {
              return nil;
            }
          if ([shown masksToBounds])
            {
              r = NSIntersectionRect(r, [shown bounds]);
            }
          r = inSuperlayer(root, r);
        }
    }
  view = [root delegate];
  if (![view isKindOfClass: [NSView class]] || [view layer] != root)
    {
      return nil;
    }
  if (root == layer)
    {
      *area = [view bounds];
    }
  else
    {
      /* Layer coordinates have their origin at the bottom left. */
      NSRect bounds = [view bounds];

      if ([view isFlipped])
        {
          r.origin.y = NSMaxY(bounds) + NSMinY(bounds) - NSMaxY(r);
        }
      *area = NSIntersectionRect(r, bounds);
    }
  return view;
}

/* Has the area a layer covers drawn again.  Core Animation shows a change
   of a layer by itself; here the view whose layer is the root of the tree
   composites it. */
static void
invalidate(NSView *view, NSRect area, BOOL content)
{
  if (view == nil || GSLayerDrawingDepth > 0 || NSIsEmptyRect(area))
    {
      return;
    }
  GSLayerInvalidateView(view, area, content);
}

static void
layerChanged(CALayer *layer)
{
  NSRect area;
  NSView *view = layerArea(layer, &area);

  invalidate(view, area, NO);
}

/* For a change that can move the layer: the area before and after. */
static void
layerChangedFrom(CALayer *layer, NSView *before, NSRect beforeArea)
{
  NSRect area = NSZeroRect;
  NSView *view = layerArea(layer, &area);

  if (before != nil && before == view)
    {
      area = NSUnionRect(area, beforeArea);
    }
  else if (before != nil)
    {
      invalidate(before, beforeArea, NO);
    }
  invalidate(view, area, NO);
}

void
GSLayerAnimationDraw(CALayer *layer, GSLayerAnimation *entry)
{
  NSRect area = NSZeroRect;
  NSView *view = layerArea(layer, &area);
  NSRect shown = view != nil ? area : NSZeroRect;

  if (entry->_drawnView != nil && entry->_drawnView == view)
    {
      area = NSUnionRect(area, entry->_drawnArea);
    }
  else if (entry->_drawnView != nil)
    {
      invalidate(entry->_drawnView, entry->_drawnArea, NO);
    }
  invalidate(view, area, NO);
  ASSIGN(entry->_drawnView, view);
  entry->_drawnArea = shown;
}

#define CHANGE(ivar, value) \
  do { if ((ivar) != (value)) { (ivar) = (value); layerChanged(self); } } while (0)

#define MOVE(change) \
  do { NSRect before_ = NSZeroRect; \
       NSView *view_ = layerArea(self, &before_); \
       change; \
       layerChangedFrom(self, view_, before_); } while (0)

/* Content and compositing */

/* Whether a layer draws anything of its own besides its background and
   border, and so needs a backing store. */
static BOOL
layerHasContent(CALayer *layer)
{
  static IMP baseDrawInContext = NULL;
  id delegate = [layer delegate];

  if (baseDrawInContext == NULL)
    {
      baseDrawInContext = [CALayer instanceMethodForSelector:
        @selector(drawInContext:)];
    }
  return [layer contents] != nil
    || [delegate respondsToSelector: @selector(drawLayer:inContext:)]
    || [delegate respondsToSelector: @selector(displayLayer:)]
    || [layer methodForSelector: @selector(drawInContext:)] != baseDrawInContext;
}

/* Draws the layer's content into the current context, whose user space is
   the layer's: its contents, then what -drawInContext: draws. */
static void
drawLayerContent(CALayer *layer)
{
  NSGraphicsContext *ctxt = [NSGraphicsContext currentContext];
  id contents = [layer contents];

  if ([contents isKindOfClass: [NSImage class]])
    {
      [(NSImage *)contents drawInRect: [layer bounds]
                             fromRect: NSZeroRect
                            operation: NSCompositeSourceOver
                             fraction: 1.0];
    }
  else if ([contents isKindOfClass: [NSImageRep class]])
    {
      [(NSImageRep *)contents drawInRect: [layer bounds]];
    }
  [layer drawInContext: [ctxt CGContext]];
  /* The delegate may have changed the current context. */
  [NSGraphicsContext setCurrentContext: ctxt];
}

@interface CALayer (GSCompositing)
- (void) _gsCompositeContentInRect: (NSRect)dirty
                           visible: (NSRect)visible
                          fraction: (CGFloat)fraction
                             cache: (BOOL)useCache
                             shown: (CALayer *)shown;
@end

/* Draws a layer, its sublayers and its border, in the current context,
   whose user space is the layer's own. */
static void
drawLayer(CALayer *sublayer, CALayer *shown, NSRect localDirty,
          NSRect localVisible, CGFloat fraction, BOOL cache)
{
  NSRect bounds = [shown bounds];

  if ([shown masksToBounds])
    {
      [boundsPath(shown, bounds, 0) addClip];
      localDirty = NSIntersectionRect(localDirty, bounds);
      localVisible = NSIntersectionRect(localVisible, bounds);
    }
  GSDrawLayerBackground(shown, bounds, fraction);
  [sublayer _gsCompositeContentInRect: localDirty
                              visible: localVisible
                             fraction: fraction
                                cache: cache
                                shown: shown];
  GSCompositeSublayers(sublayer, localDirty, localVisible, fraction, cache);
  GSDrawLayerBorder(shown, bounds, fraction);
}

/* A box blur of a row or column of n values, step apart, with a box
   radius wide, into out. */
static void
boxBlur(const float *in, float *out, int n, int step, int radius)
{
  double sum = 0;
  int i, width = 2 * radius + 1;

  for (i = -radius; i <= radius; i++)
    {
      sum += (i >= 0 && i < n) ? in[i * step] : 0;
    }
  for (i = 0; i < n; i++)
    {
      int add = i + radius + 1, drop = i - radius;

      out[i * step] = sum / width;
      sum += (add < n ? in[add * step] : 0) - (drop >= 0 ? in[drop * step] : 0);
    }
}

/* Blurs a coverage map of w by h, three box blurs being close to a
   Gaussian one of sigma. */
static void
blurCoverage(float *a, int w, int h, double sigma)
{
  float *tmp = malloc(sizeof(float) * w * h);
  int pass, x, y;
  /* The widths of three boxes that blur as a Gaussian of sigma does. */
  double ideal = sqrt(12 * sigma * sigma / 3 + 1);
  int lower = (int)floor(ideal);
  int radii[3];

  if (lower % 2 == 0)
    {
      lower--;
    }
  for (pass = 0; pass < 3; pass++)
    {
      int upper = lower + 2;
      int m = (int)lround((12 * sigma * sigma - 3 * lower * lower
                           - 12 * lower - 9) / (-4 * lower - 4));

      radii[pass] = ((pass < m ? lower : upper) - 1) / 2;
    }
  for (pass = 0; pass < 3; pass++)
    {
      if (radii[pass] <= 0)
        {
          continue;
        }
      for (y = 0; y < h; y++)
        {
          boxBlur(a + y * w, tmp + y * w, w, 1, radii[pass]);
        }
      for (x = 0; x < w; x++)
        {
          boxBlur(tmp + x, a + x, h, w, radii[pass]);
        }
    }
  free(tmp);
}

/* Draws the shadow a layer casts, in the current context, whose user space
   is its superlayer's: what the layer and its sublayers draw, blurred, in
   the shadow's color, moved by its offset.  It is drawn at device pixels,
   so a layer that is turned casts none. */
static void
drawShadow(CALayer *sublayer, CALayer *shown, NSAffineTransform *transform,
           CGFloat fraction, BOOL cache)
{
  NSGraphicsContext *ctxt = [NSGraphicsContext currentContext];
  GSDeviceCache *silhouette = AUTORELEASE([GSDeviceCache new]);
  NSColor *color = colorFromCGColor([shown shadowColor]);
  CGFloat spread = shadowSpread(shown);
  NSSize offset = [shown shadowOffset];
  NSRect area = NSInsetRect(contentExtent(sublayer), -spread, -spread);
  NSAffineTransformStruct m;
  NSBitmapImageRep *rep;
  unsigned char *data;
  NSInteger w, h, bpr, spp, x, y;
  BOOL premultiplied;
  CGFloat r, g, b, alpha;
  float *coverage;

  color = [(color ? color : [NSColor blackColor])
            colorUsingColorSpaceName: NSDeviceRGBColorSpace];
  [color getRed: &r green: &g blue: &b alpha: &alpha];
  alpha *= [shown shadowOpacity];
  if (alpha <= 0)
    {
      return;
    }
  [NSGraphicsContext saveGraphicsState];
  @try
    {
      [transform concat];
      if ([silhouette coverArea: area inContext: ctxt] != GSCacheEmpty)
        {
          return;
        }
      /* What casts the shadow, opaque as it is. */
      {
        NSGraphicsContext *previous;

        previous = [silhouette beginDrawingInRect: [silhouette rect]
                                        focusView: nil
                                        inContext: ctxt];
        @try
          {
            drawLayer(sublayer, shown, [silhouette rect], [silhouette rect],
                      1.0, cache);
          }
        @finally
          {
            [silhouette endDrawing: previous];
          }
      }
      rep = silhouette->_rep;
      [silhouette->_context flushGraphics];
      data = [rep bitmapData];
      w = [rep pixelsWide];
      h = [rep pixelsHigh];
      bpr = [rep bytesPerRow];
      spp = [rep samplesPerPixel];
      premultiplied = !([rep bitmapFormat] & NSAlphaNonpremultipliedBitmapFormat);
      coverage = malloc(sizeof(float) * w * h);
      for (y = 0; y < h; y++)
        {
          for (x = 0; x < w; x++)
            {
              coverage[y * w + x] = data[y * bpr + x * spp + 3] / 255.0;
            }
        }
      /* Core Animation's shadow radius blurs about as a Gaussian of half
         of it. */
      m = [[ctxt GSCurrentCTM] transformStruct];
      blurCoverage(coverage, (int)w, (int)h,
                   MAX(0, [shown shadowRadius]) / 2
                   * sqrt(fabs(m.m11 * m.m22 - m.m12 * m.m21)));
      for (y = 0; y < h; y++)
        {
          for (x = 0; x < w; x++)
            {
              unsigned char *p = data + y * bpr + x * spp;
              CGFloat a = MIN(1, coverage[y * w + x]) * alpha;
              CGFloat k = premultiplied ? a : 1;

              p[0] = (unsigned char)lround(r * k * 255);
              p[1] = (unsigned char)lround(g * k * 255);
              p[2] = (unsigned char)lround(b * k * 255);
              p[3] = (unsigned char)lround(a * 255);
            }
        }
      free(coverage);
    }
  @finally
    {
      [NSGraphicsContext restoreGraphicsState];
    }

  /* The shadow, where the offset moves it in the superlayer. */
  [NSGraphicsContext saveGraphicsState];
  @try
    {
      NSAffineTransform *moved = [NSAffineTransform transform];

      NSRect device;

      [moved translateXBy: offset.width yBy: offset.height];
      [moved concat];
      [transform concat];
      device = [silhouette deviceRectInContext: ctxt];
      /* From the bitmap's bytes, which now hold the shadow. */
      [ctxt GSSetCTM: [NSAffineTransform transform]];
      [rep drawInRect: device
             fromRect: NSZeroRect
            operation: NSCompositeSourceOver
             fraction: MIN(1, fraction)
       respectFlipped: NO
                hints: nil];
    }
  @finally
    {
      [NSGraphicsContext restoreGraphicsState];
    }
}

void
GSCompositeSublayers(CALayer *layer, NSRect dirty, NSRect visible,
                     CGFloat opacity, BOOL cache)
{
  NSMutableArray *sublayers = [[layer sublayers] mutableCopy];
  CALayer *superShown = [layer presentationLayer];
  NSUInteger i;

  /* Lower zPosition first; the order of equal ones is kept. */
  for (i = 1; i < [sublayers count]; i++)
    {
      CALayer *sublayer = [sublayers objectAtIndex: i];
      NSUInteger j = i;

      while (j > 0 && [[[sublayers objectAtIndex: j - 1] presentationLayer]
                         zPosition] > [[sublayer presentationLayer] zPosition])
        {
          j--;
        }
      if (j != i)
        {
          RETAIN(sublayer);
          [sublayers removeObjectAtIndex: i];
          [sublayers insertObject: sublayer atIndex: j];
          RELEASE(sublayer);
        }
    }
  for (i = 0; i < [sublayers count]; i++)
    {
      CALayer *sublayer = [sublayers objectAtIndex: i];
      /* The layer as its animations show it now. */
      CALayer *shown = [sublayer presentationLayer];
      NSRect frame = [shown frame];
      NSRect bounds = [shown bounds];
      CGFloat fraction = opacity * [shown opacity];
      NSRect localDirty, localVisible;
      NSAffineTransform *transform, *inverse;
      NSAffineTransformStruct m;

      if ([shown isHidden] || fraction <= 0 || NSIsEmptyRect(frame)
          || !NSIntersectsRect(inSuperlayer(sublayer, layerExtent(sublayer)),
                               dirty))
        {
          continue;
        }
      transform = layerToSuperlayer(shown, superShown);
      m = [transform transformStruct];
      if (fabs(m.m11 * m.m22 - m.m12 * m.m21) < 1e-12)
        {
          continue;             /* Scaled to nothing. */
        }
      inverse = AUTORELEASE([transform copy]);
      [inverse invert];
      localDirty = transformedRect(inverse, dirty);
      localVisible = transformedRect(inverse, visible);
      [NSGraphicsContext saveGraphicsState];
      @try
        {
          if (castsShadow(shown))
            {
              drawShadow(sublayer, shown, transform, fraction, cache);
            }
          [transform concat];
          drawLayer(sublayer, shown, localDirty, localVisible, fraction,
                    cache);
        }
      @finally
        {
          [NSGraphicsContext restoreGraphicsState];
        }
    }
  RELEASE(sublayers);
}

@implementation CALayer

+ (instancetype) layer
{
  return AUTORELEASE([[self alloc] init]);
}

- (id) init
{
  self = [super init];
  if (self != nil)
    {
      _anchorPoint = NSMakePoint(0.5, 0.5);
      _transform = CATransform3DIdentity;
      _sublayerTransform = CATransform3DIdentity;
      _opacity = 1.0;
      _shadowOffset = NSMakeSize(0.0, -3.0);
      _shadowRadius = 3.0;
      {
        NSColor *black = [NSColor blackColor];
        CGColorRef cg = [black CGColor];

        setColor(&_shadowColor, cg != NULL ? cg : (CGColorRef)black);
      }
      _contentsScale = 1.0;
    }
  return self;
}

- (id) initWithLayer: (id)layer
{
  CALayer *other = layer;

  if ((self = [self init]) != nil && other != nil)
    {
      _bounds = other->_bounds;
      _position = other->_position;
      _anchorPoint = other->_anchorPoint;
      _zPosition = other->_zPosition;
      _transform = other->_transform;
      _sublayerTransform = other->_sublayerTransform;
      setColor(&_backgroundColor, other->_backgroundColor);
      setColor(&_borderColor, other->_borderColor);
      _borderWidth = other->_borderWidth;
      _cornerRadius = other->_cornerRadius;
      _masksToBounds = other->_masksToBounds;
      _opacity = other->_opacity;
      _hidden = other->_hidden;
      _opaque = other->_opaque;
      _needsDisplayOnBoundsChange = other->_needsDisplayOnBoundsChange;
      setColor(&_shadowColor, other->_shadowColor);
      _shadowOpacity = other->_shadowOpacity;
      _shadowOffset = other->_shadowOffset;
      _shadowRadius = other->_shadowRadius;
      ASSIGN(_contents, other->_contents);
      _contentsScale = other->_contentsScale;
      ASSIGNCOPY(_name, other->_name);
      _delegate = other->_delegate;
      ASSIGN(_filters, other->_filters);
      ASSIGN(_backgroundFilters, other->_backgroundFilters);
      ASSIGN(_compositingFilter, other->_compositingFilter);
    }
  return self;
}

- (void) dealloc
{
  NSEnumerator *e = [_sublayers objectEnumerator];
  CALayer *sublayer;
  GSLayerAnimation *entry;

  while ((sublayer = [e nextObject]) != nil)
    {
      sublayer->_superlayer = nil;
    }
  e = [_animations objectEnumerator];
  while ((entry = [e nextObject]) != nil)
    {
      entry->_layer = nil;
      [entry cancelNotifying: NO];
    }
  RELEASE(_animations);
  RELEASE(_sublayers);
  RELEASE((id)_backgroundColor);
  RELEASE((id)_borderColor);
  RELEASE((id)_shadowColor);
  RELEASE(_contents);
  RELEASE(_name);
  RELEASE(_filters);
  RELEASE(_backgroundFilters);
  RELEASE(_compositingFilter);
  RELEASE(_backingStore);
  RELEASE(_modelLayer);
  [super dealloc];
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"<%@: %p; frame = %@>",
    NSStringFromClass([self class]), self, NSStringFromRect([self frame])];
}

/* Geometry */

- (CGRect) bounds
{
  return _bounds;
}

- (void) setBounds: (CGRect)bounds
{
  if (NSEqualRects(bounds, _bounds))
    {
      return;
    }
  /* What the layer drew lies in its old coordinates.  Core Animation
     would stretch it until the layer is displayed; drawing again shows
     what the delegate draws for the new bounds. */
  _needsDisplay = YES;
  MOVE(_bounds = bounds);
}

- (CGPoint) position
{
  return _position;
}

- (void) setPosition: (CGPoint)position
{
  if (!NSEqualPoints(position, _position))
    {
      MOVE(_position = position);
    }
}

- (CGPoint) anchorPoint
{
  return _anchorPoint;
}

- (void) setAnchorPoint: (CGPoint)anchorPoint
{
  if (!NSEqualPoints(anchorPoint, _anchorPoint))
    {
      MOVE(_anchorPoint = anchorPoint);
    }
}

- (CGFloat) zPosition
{
  return _zPosition;
}

- (void) setZPosition: (CGFloat)zPosition
{
  CHANGE(_zPosition, zPosition);
}

- (CATransform3D) transform
{
  return _transform;
}

- (void) setTransform: (CATransform3D)transform
{
  if (!CATransform3DEqualToTransform(transform, _transform))
    {
      MOVE(_transform = transform);
    }
}

- (CGAffineTransform) affineTransform
{
  return CATransform3DGetAffineTransform(_transform);
}

- (void) setAffineTransform: (CGAffineTransform)m
{
  [self setTransform: CATransform3DMakeAffineTransform(m)];
}

- (CATransform3D) sublayerTransform
{
  return _sublayerTransform;
}

- (void) setSublayerTransform: (CATransform3D)transform
{
  if (!CATransform3DEqualToTransform(transform, _sublayerTransform))
    {
      MOVE(_sublayerTransform = transform);
    }
}

- (CGRect) frame
{
  CGRect frame;

  if (!CATransform3DIsIdentity(_transform))
    {
      return transformedRect(layerToSuperlayer(self, nil), _bounds);
    }
  frame.size = _bounds.size;
  frame.origin.x = _position.x - _anchorPoint.x * _bounds.size.width;
  frame.origin.y = _position.y - _anchorPoint.y * _bounds.size.height;
  return frame;
}

- (void) setFrame: (CGRect)frame
{
  CGRect bounds = _bounds;
  NSPoint position = NSMakePoint(frame.origin.x + _anchorPoint.x * frame.size.width,
                                 frame.origin.y + _anchorPoint.y * frame.size.height);

  bounds.size = frame.size;
  if (NSEqualPoints(position, _position) && NSEqualRects(bounds, _bounds))
    {
      return;
    }
  if (!NSEqualRects(bounds, _bounds))
    {
      _needsDisplay = YES;
    }
  MOVE(_position = position; _bounds = bounds);
}

/* Appearance */

- (CGColorRef) backgroundColor
{
  return _backgroundColor;
}

- (void) setBackgroundColor: (CGColorRef)color
{
  if (color != _backgroundColor && ![(id)color isEqual: (id)_backgroundColor])
    {
      setColor(&_backgroundColor, color);
      layerChanged(self);
    }
}

- (CGColorRef) borderColor
{
  return _borderColor;
}

- (void) setBorderColor: (CGColorRef)color
{
  if (color != _borderColor && ![(id)color isEqual: (id)_borderColor])
    {
      setColor(&_borderColor, color);
      layerChanged(self);
    }
}

- (CGFloat) borderWidth
{
  return _borderWidth;
}

- (void) setBorderWidth: (CGFloat)width
{
  CHANGE(_borderWidth, width);
}

- (CGFloat) cornerRadius
{
  return _cornerRadius;
}

- (void) setCornerRadius: (CGFloat)radius
{
  CHANGE(_cornerRadius, radius);
}

- (BOOL) masksToBounds
{
  return _masksToBounds;
}

- (void) setMasksToBounds: (BOOL)flag
{
  if (flag != _masksToBounds)
    {
      MOVE(_masksToBounds = flag);
    }
}

- (float) opacity
{
  return _opacity;
}

- (void) setOpacity: (float)opacity
{
  CHANGE(_opacity, opacity);
}

- (BOOL) isHidden
{
  return _hidden;
}

- (void) setHidden: (BOOL)flag
{
  CHANGE(_hidden, flag);
}

- (BOOL) isOpaque
{
  return _opaque;
}

- (void) setOpaque: (BOOL)flag
{
  _opaque = flag;
}

- (CGColorRef) shadowColor
{
  return _shadowColor;
}

- (void) setShadowColor: (CGColorRef)color
{
  if (color != _shadowColor && ![(id)color isEqual: (id)_shadowColor])
    {
      MOVE(setColor(&_shadowColor, color));
    }
}

- (float) shadowOpacity
{
  return _shadowOpacity;
}

/* A shadow covers more than the layer: these redraw what it covered and
   what it covers now. */
- (void) setShadowOpacity: (float)opacity
{
  if (opacity != _shadowOpacity)
    {
      MOVE(_shadowOpacity = opacity);
    }
}

- (CGSize) shadowOffset
{
  return _shadowOffset;
}

- (void) setShadowOffset: (CGSize)offset
{
  if (!NSEqualSizes(offset, _shadowOffset))
    {
      MOVE(_shadowOffset = offset);
    }
}

- (CGFloat) shadowRadius
{
  return _shadowRadius;
}

- (void) setShadowRadius: (CGFloat)radius
{
  if (radius != _shadowRadius)
    {
      MOVE(_shadowRadius = radius);
    }
}

- (id) contents
{
  return _contents;
}

- (void) setContents: (id)contents
{
  if (contents != _contents)
    {
      ASSIGN(_contents, contents);
      /* New contents replace what the layer drew. */
      _needsDisplay = YES;
      layerChanged(self);
    }
}

- (CGFloat) contentsScale
{
  return _contentsScale;
}

- (void) setContentsScale: (CGFloat)scale
{
  _contentsScale = scale;
}

- (NSArray *) filters
{
  return _filters;
}

- (void) setFilters: (NSArray *)filters
{
  ASSIGNCOPY(_filters, filters);
}

- (NSArray *) backgroundFilters
{
  return _backgroundFilters;
}

- (void) setBackgroundFilters: (NSArray *)filters
{
  ASSIGNCOPY(_backgroundFilters, filters);
}

- (id) compositingFilter
{
  return _compositingFilter;
}

- (void) setCompositingFilter: (id)filter
{
  ASSIGN(_compositingFilter, filter);
}

- (NSString *) name
{
  return _name;
}

- (void) setName: (NSString *)name
{
  ASSIGNCOPY(_name, name);
}

- (id<CALayerDelegate>) delegate
{
  return _delegate;
}

- (void) setDelegate: (id<CALayerDelegate>)delegate
{
  if (delegate != _delegate)
    {
      _delegate = delegate;
      _needsDisplay = YES;
    }
}

/* The layer tree */

- (CALayer *) superlayer
{
  return _superlayer;
}

- (NSArray *) sublayers
{
  return AUTORELEASE([_sublayers copy]);
}

- (void) setSublayers: (NSArray *)sublayers
{
  NSEnumerator *e;
  CALayer *layer;

  while ([_sublayers count] > 0)
    {
      [[_sublayers lastObject] removeFromSuperlayer];
    }
  e = [sublayers objectEnumerator];
  while ((layer = [e nextObject]) != nil)
    {
      [self addSublayer: layer];
    }
}

- (void) insertSublayer: (CALayer *)layer atIndex: (unsigned)idx
{
  if (layer == nil || layer == self)
    {
      return;
    }
  RETAIN(layer);
  [layer removeFromSuperlayer];
  if (_sublayers == nil)
    {
      _sublayers = [[NSMutableArray alloc] init];
    }
  if (idx > [_sublayers count])
    {
      idx = [_sublayers count];
    }
  [_sublayers insertObject: layer atIndex: idx];
  layer->_superlayer = self;
  RELEASE(layer);
  layerChanged(layer);
}

- (void) addSublayer: (CALayer *)layer
{
  [self insertSublayer: layer atIndex: [_sublayers count]];
}

- (void) removeFromSuperlayer
{
  CALayer *superlayer = _superlayer;
  NSRect area = NSZeroRect;
  NSView *view;

  if (superlayer != nil)
    {
      view = layerArea(self, &area);
      _superlayer = nil;
      [superlayer->_sublayers removeObjectIdenticalTo: self];
      invalidate(view, area, NO);
    }
}

/* Display */

- (void) setNeedsDisplay
{
  NSRect area;
  NSView *view = layerArea(self, &area);

  if (view != nil && [view layer] == self)
    {
      /* A view's layer shows what the view draws. */
      invalidate(view, area, YES);
      return;
    }
  _needsDisplay = YES;
  invalidate(view, area, NO);
}

- (BOOL) needsDisplay
{
  return _needsDisplay;
}

- (void) display
{
  if ([_delegate respondsToSelector: @selector(displayLayer:)])
    {
      [_delegate displayLayer: self];
    }
  [self setNeedsDisplay];
}

- (void) displayIfNeeded
{
  if (_needsDisplay)
    {
      [self display];
    }
}

- (void) drawInContext: (CGContextRef)ctx
{
  if ([_delegate respondsToSelector: @selector(drawLayer:inContext:)])
    {
      [_delegate drawLayer: self inContext: ctx];
    }
}

- (BOOL) needsDisplayOnBoundsChange
{
  return _needsDisplayOnBoundsChange;
}

- (void) setNeedsDisplayOnBoundsChange: (BOOL)flag
{
  _needsDisplayOnBoundsChange = flag;
}

/* Animations */

- (void) addAnimation: (CAAnimation *)anim forKey: (NSString *)key
{
  GSLayerAnimation *entry;

  if (anim == nil)
    {
      return;
    }
  if (key != nil)
    {
      [self removeAnimationForKey: key];
    }
  if (_animations == nil)
    {
      _animations = [NSMutableArray new];
    }
  entry = [[GSLayerAnimation alloc] initWithAnimation: anim
                                               forKey: key
                                                layer: self];
  [_animations addObject: entry];
  [entry run];
  RELEASE(entry);
}

- (CAAnimation *) animationForKey: (NSString *)key
{
  NSEnumerator *e = [_animations objectEnumerator];
  GSLayerAnimation *entry;

  while ((entry = [e nextObject]) != nil)
    {
      if (entry->_key != nil && [entry->_key isEqualToString: key])
        {
          return entry->_animation;
        }
    }
  return nil;
}

- (void) removeAnimationForKey: (NSString *)key
{
  NSUInteger i = [_animations count];

  while (i-- > 0)
    {
      GSLayerAnimation *entry = [_animations objectAtIndex: i];

      if (entry->_key != nil && [entry->_key isEqualToString: key])
        {
          RETAIN(entry);
          [_animations removeObjectAtIndex: i];
          [entry cancelNotifying: YES];
          RELEASE(entry);
        }
    }
}

- (void) removeAllAnimations
{
  NSArray *entries = AUTORELEASE(_animations);
  NSEnumerator *e = [entries objectEnumerator];
  GSLayerAnimation *entry;

  _animations = nil;
  while ((entry = [e nextObject]) != nil)
    {
      [entry cancelNotifying: YES];
    }
}

- (NSArray *) animationKeys
{
  NSMutableArray *keys = [NSMutableArray array];
  NSEnumerator *e = [_animations objectEnumerator];
  GSLayerAnimation *entry;

  while ((entry = [e nextObject]) != nil)
    {
      if (entry->_key != nil)
        {
          [keys addObject: entry->_key];
        }
    }
  return [keys count] > 0 ? (NSArray *)keys : nil;
}

- (void) _gsForgetAnimation: (GSLayerAnimation *)entry
{
  [_animations removeObjectIdenticalTo: entry];
}

/* A copy of the layer with the values its animations give it now, or the
   layer itself when they give none.  It has no superlayer or sublayers. */
- (instancetype) presentationLayer
{
  NSEnumerator *e;
  GSLayerAnimation *entry;
  CALayer *shown;
  struct timespec time;
  double now;
  BOOL applied = NO;

  if (_modelLayer != nil || [_animations count] == 0)
    {
      return self;
    }
  shown = [[[self class] alloc] initWithLayer: self];
  shown->_modelLayer = RETAIN(self);
  clock_gettime(CLOCK_MONOTONIC, &time);
  now = time.tv_sec + time.tv_nsec / 1e9;
  e = [_animations objectEnumerator];
  while ((entry = [e nextObject]) != nil)
    {
      applied |= [entry applyTo: shown model: self at: now];
    }
  if (!applied)
    {
      RELEASE(shown);
      return self;
    }
  return AUTORELEASE(shown);
}

- (instancetype) modelLayer
{
  return _modelLayer != nil ? _modelLayer : self;
}

- (BOOL) _gsAnimatesContent
{
  NSEnumerator *e = [_animations objectEnumerator];
  GSLayerAnimation *entry;

  while ((entry = [e nextObject]) != nil)
    {
      if ([entry changesContentOf: self])
        {
          return YES;
        }
    }
  return NO;
}

+ (BOOL) needsDisplayForKey: (NSString *)key
{
  return NO;
}

/* Opal's colors and paths are objects, but their properties are pointers
   to structures, which key-value coding doesn't handle: as in Core
   Animation, they are values for keys too.  Nor does it handle structures
   other than points, sizes, rectangles and ranges, such as transforms:
   they are NSValues. */
enum { GSKeyOther, GSKeyObjectPointer, GSKeyStruct };

static int
keyKind(id object, NSString *key, SEL *getter)
{
  NSMethodSignature *signature;
  const char *type;

  *getter = NSSelectorFromString(key);
  if (*getter == NULL || ![object respondsToSelector: *getter])
    {
      return GSKeyOther;
    }
  signature = [object methodSignatureForSelector: *getter];
  if ([signature numberOfArguments] != 2)
    {
      return GSKeyOther;
    }
  type = [signature methodReturnType];
  while (*type != '\0' && strchr("rnNoORV", *type) != NULL)
    {
      type++;
    }
  if (type[0] == '^' && type[1] == '{')
    {
      return GSKeyObjectPointer;
    }
  if (type[0] == '{' && strcmp(type, @encode(NSPoint)) != 0
      && strcmp(type, @encode(NSSize)) != 0
      && strcmp(type, @encode(NSRect)) != 0
      && strcmp(type, @encode(NSRange)) != 0)
    {
      return GSKeyStruct;
    }
  return GSKeyOther;
}

static SEL
setterFor(NSString *key)
{
  return NSSelectorFromString([NSString stringWithFormat: @"set%@%@:",
    [[key substringToIndex: 1] uppercaseString], [key substringFromIndex: 1]]);
}

- (id) valueForKey: (NSString *)key
{
  SEL getter;
  int kind = keyKind(self, key, &getter);

  if (kind == GSKeyObjectPointer)
    {
      id (*get)(id, SEL) = (id (*)(id, SEL))[self methodForSelector: getter];

      return get(self, getter);
    }
  if (kind == GSKeyStruct)
    {
      NSMethodSignature *signature = [self methodSignatureForSelector: getter];
      NSInvocation *invocation
        = [NSInvocation invocationWithMethodSignature: signature];
      NSUInteger size = [signature methodReturnLength];
      char bytes[size];

      [invocation setSelector: getter];
      [invocation invokeWithTarget: self];
      [invocation getReturnValue: bytes];
      return [NSValue valueWithBytes: bytes
                            objCType: [signature methodReturnType]];
    }
  return [super valueForKey: key];
}

- (void) setValue: (id)value forKey: (NSString *)key
{
  SEL getter, setter;
  int kind = [key length] > 0 ? keyKind(self, key, &getter) : GSKeyOther;

  if (kind != GSKeyOther && [self respondsToSelector: (setter = setterFor(key))])
    {
      if (kind == GSKeyObjectPointer)
        {
          void (*set)(id, SEL, id)
            = (void (*)(id, SEL, id))[self methodForSelector: setter];

          set(self, setter, value);
          return;
        }
      else
        {
          NSMethodSignature *signature
            = [self methodSignatureForSelector: setter];
          const char *type = [signature getArgumentTypeAtIndex: 2];
          NSUInteger size = 0;
          NSInvocation *invocation;

          NSGetSizeAndAlignment(type, &size, NULL);
          if ([value isKindOfClass: [NSValue class]]
              && strcmp([value objCType], type) == 0)
            {
              char bytes[size];

              [value getValue: bytes];
              invocation
                = [NSInvocation invocationWithMethodSignature: signature];
              [invocation setSelector: setter];
              [invocation setArgument: bytes atIndex: 2];
              [invocation invokeWithTarget: self];
              return;
            }
        }
    }
  [super setValue: value forKey: key];
}

/* Key paths into a layer's transforms, as Core Animation has them:
   rotation (around z), scale, translation and their axes. */
static BOOL
transformField(CATransform3D t, NSString *field, id *value)
{
  GSTransformParts parts = GSTransformDecompose(t);

  if ([field isEqualToString: @"rotation"]
      || [field isEqualToString: @"rotation.z"])
    {
      *value = [NSNumber numberWithDouble: parts.rotation];
    }
  else if ([field isEqualToString: @"scale"])
    {
      *value = [NSNumber numberWithDouble:
        (parts.scaleX + parts.scaleY + t.m33) / 3];
    }
  else if ([field isEqualToString: @"scale.x"])
    {
      *value = [NSNumber numberWithDouble: parts.scaleX];
    }
  else if ([field isEqualToString: @"scale.y"])
    {
      *value = [NSNumber numberWithDouble: parts.scaleY];
    }
  else if ([field isEqualToString: @"scale.z"])
    {
      *value = [NSNumber numberWithDouble: t.m33];
    }
  else if ([field isEqualToString: @"translation"])
    {
      *value = [NSValue valueWithSize:
        NSMakeSize(parts.translateX, parts.translateY)];
    }
  else if ([field isEqualToString: @"translation.x"])
    {
      *value = [NSNumber numberWithDouble: parts.translateX];
    }
  else if ([field isEqualToString: @"translation.y"])
    {
      *value = [NSNumber numberWithDouble: parts.translateY];
    }
  else if ([field isEqualToString: @"translation.z"])
    {
      *value = [NSNumber numberWithDouble: t.m43];
    }
  else
    {
      return NO;
    }
  return YES;
}

static BOOL
setTransformField(CATransform3D *t, NSString *field, id value)
{
  GSTransformParts parts = GSTransformDecompose(*t);
  CGFloat v = [value isKindOfClass: [NSNumber class]]
    ? [value doubleValue] : 0;

  if ([field isEqualToString: @"rotation"]
      || [field isEqualToString: @"rotation.z"])
    {
      parts.rotation = v;
    }
  else if ([field isEqualToString: @"scale"])
    {
      parts.scaleX = parts.scaleY = v;
      parts.rest.m33 = v;
    }
  else if ([field isEqualToString: @"scale.x"])
    {
      parts.scaleX = v;
    }
  else if ([field isEqualToString: @"scale.y"])
    {
      parts.scaleY = v;
    }
  else if ([field isEqualToString: @"scale.z"])
    {
      parts.rest.m33 = v;
    }
  else if ([field isEqualToString: @"translation"])
    {
      NSSize size = [value sizeValue];

      parts.translateX = size.width;
      parts.translateY = size.height;
    }
  else if ([field isEqualToString: @"translation.x"])
    {
      parts.translateX = v;
    }
  else if ([field isEqualToString: @"translation.y"])
    {
      parts.translateY = v;
    }
  else if ([field isEqualToString: @"translation.z"])
    {
      parts.rest.m43 = v;
    }
  else
    {
      return NO;
    }
  *t = GSTransformCompose(parts);
  return YES;
}

static BOOL
isTransformKey(NSString *key)
{
  return [key isEqualToString: @"transform"]
    || [key isEqualToString: @"sublayerTransform"];
}

/* Key paths into a layer's structures, such as position.x or
   bounds.size.width, as Core Animation has them. */
static BOOL
structPath(NSString *path, NSString **key, NSString **field)
{
  NSRange dot = [path rangeOfString: @"."];

  if (dot.location == NSNotFound)
    {
      return NO;
    }
  *key = [path substringToIndex: dot.location];
  *field = [path substringFromIndex: NSMaxRange(dot)];
  return YES;
}

/* The address of a field of a point, size or rectangle, or NULL. */
static CGFloat *
structField(const char *type, void *bytes, NSString *field)
{
  NSArray *parts = [field componentsSeparatedByString: @"."];
  NSString *first = [parts objectAtIndex: 0];
  NSString *rest = [parts count] > 1
    ? [[parts subarrayWithRange: NSMakeRange(1, [parts count] - 1)]
        componentsJoinedByString: @"."] : nil;

  if (strcmp(type, @encode(NSPoint)) == 0 && rest == nil)
    {
      NSPoint *p = bytes;

      return [first isEqualToString: @"x"] ? &p->x
        : [first isEqualToString: @"y"] ? &p->y : NULL;
    }
  if (strcmp(type, @encode(NSSize)) == 0 && rest == nil)
    {
      NSSize *size = bytes;

      return [first isEqualToString: @"width"] ? &size->width
        : [first isEqualToString: @"height"] ? &size->height : NULL;
    }
  if (strcmp(type, @encode(NSRect)) == 0)
    {
      NSRect *r = bytes;

      if (rest == nil)
        {
          return NULL;
        }
      if ([first isEqualToString: @"origin"])
        {
          return structField(@encode(NSPoint), &r->origin, rest);
        }
      if ([first isEqualToString: @"size"])
        {
          return structField(@encode(NSSize), &r->size, rest);
        }
    }
  return NULL;
}

- (id) valueForKeyPath: (NSString *)path
{
  NSString *key, *field;
  id value;

  if (structPath(path, &key, &field) && isTransformKey(key)
      && transformField([[self valueForKey: key] CATransform3DValue], field,
                        &value))
    {
      return value;
    }

  if (structPath(path, &key, &field)
      && [(value = [self valueForKey: key]) isKindOfClass: [NSValue class]]
      && ![value isKindOfClass: [NSNumber class]])
    {
      NSRect bytes;
      const char *type = [value objCType];
      CGFloat *f;

      if (strcmp(type, @encode(NSRect)) == 0
          && [field rangeOfString: @"."].location == NSNotFound)
        {
          NSRect r = [value rectValue];

          if ([field isEqualToString: @"origin"])
            {
              return [NSValue valueWithPoint: r.origin];
            }
          if ([field isEqualToString: @"size"])
            {
              return [NSValue valueWithSize: r.size];
            }
        }
      if (strcmp(type, @encode(NSRect)) == 0
          || strcmp(type, @encode(NSPoint)) == 0
          || strcmp(type, @encode(NSSize)) == 0)
        {
          [value getValue: &bytes];
          if ((f = structField(type, &bytes, field)) != NULL)
            {
              return [NSNumber numberWithDouble: *f];
            }
        }
    }
  return [super valueForKeyPath: path];
}

- (void) setValue: (id)object forKeyPath: (NSString *)path
{
  NSString *key, *field;
  id value;

  if (structPath(path, &key, &field) && isTransformKey(key))
    {
      CATransform3D t = [[self valueForKey: key] CATransform3DValue];

      if (setTransformField(&t, field, object))
        {
          [self setValue: [NSValue valueWithCATransform3D: t] forKey: key];
          return;
        }
    }

  if (structPath(path, &key, &field)
      && [(value = [self valueForKey: key]) isKindOfClass: [NSValue class]]
      && ![value isKindOfClass: [NSNumber class]])
    {
      const char *type = [value objCType];
      NSRect bytes;
      CGFloat *f;

      if (strcmp(type, @encode(NSRect)) == 0
          && [field rangeOfString: @"."].location == NSNotFound
          && ([field isEqualToString: @"origin"]
              || [field isEqualToString: @"size"]))
        {
          NSRect r = [value rectValue];

          if ([field isEqualToString: @"origin"])
            {
              r.origin = [object pointValue];
            }
          else
            {
              r.size = [object sizeValue];
            }
          [self setValue: [NSValue valueWithRect: r] forKey: key];
          return;
        }
      if (strcmp(type, @encode(NSRect)) == 0
          || strcmp(type, @encode(NSPoint)) == 0
          || strcmp(type, @encode(NSSize)) == 0)
        {
          [value getValue: &bytes];
          if ((f = structField(type, &bytes, field)) != NULL)
            {
              *f = [object doubleValue];
              [self setValue: [NSValue valueWithBytes: &bytes objCType: type]
                      forKey: key];
              return;
            }
        }
    }
  [super setValue: object forKeyPath: path];
}

@end

@implementation CALayer (GSCompositing)

/* Composites the layer's content into the current context, whose user
   space is the layer's, from its backing store, which it fills first if it
   needs display or doesn't hold the visible part of the layer. */
- (void) _gsCompositeContentInRect: (NSRect)dirty
                           visible: (NSRect)visible
                          fraction: (CGFloat)fraction
                             cache: (BOOL)useCache
                             shown: (CALayer *)shown
{
  NSGraphicsContext *ctxt = [NSGraphicsContext currentContext];
  GSDeviceCache *store;
  NSRect area;
  int covered;

  if (!layerHasContent(self))
    {
      DESTROY(_backingStore);
      return;
    }
  /* What an animation changes is drawn as it is now, each time. */
  if (shown != self && [self _gsAnimatesContent])
    {
      DESTROY(_backingStore);
      drawLayerContent(shown);
      return;
    }
  area = NSIntersectionRect(_bounds, visible);
  dirty = NSIntersectionRect(dirty, _bounds);
  if (NSIsEmptyRect(area) || NSIsEmptyRect(dirty))
    {
      return;
    }
  if (_needsDisplay && [_delegate respondsToSelector: @selector(displayLayer:)])
    {
      /* The delegate sets the contents. */
      [_delegate displayLayer: self];
    }
  if (!useCache)
    {
      DESTROY(_backingStore);
      drawLayerContent(self);
      _needsDisplay = NO;
      return;
    }
  if (_backingStore == nil)
    {
      _backingStore = [GSDeviceCache new];
    }
  store = _backingStore;
  covered = [store coverArea: area inContext: ctxt];
  if (covered == GSCacheNone)
    {
      drawLayerContent(self);
      _needsDisplay = NO;
      return;
    }
  if (covered == GSCacheEmpty || _needsDisplay)
    {
      NSGraphicsContext *previous;

      previous = [store beginDrawingInRect: [store rect]
                                 focusView: nil
                                 inContext: ctxt];
      @try
        {
          drawLayerContent(self);
        }
      @finally
        {
          [store endDrawing: previous];
        }
      _needsDisplay = NO;
    }
  [store compositeInRect: dirty fraction: fraction];
}

@end
