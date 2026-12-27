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
#import "QuartzCore/CAAnimation.h"
#include <math.h>
#include <string.h>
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

/* The layer tree, and the area of a view a layer covers. */

static NSRect
inSuperlayer(CALayer *layer, NSRect r)
{
  NSRect frame = [layer frame];
  NSRect bounds = [layer bounds];

  return NSOffsetRect(r, NSMinX(frame) - NSMinX(bounds),
                      NSMinY(frame) - NSMinY(bounds));
}

/* What a layer and its sublayers can cover, in its own coordinates. */
static NSRect
layerExtent(CALayer *layer)
{
  NSRect extent = [layer bounds];

  if (![layer masksToBounds])
    {
      NSEnumerator *e = [[layer sublayers] objectEnumerator];
      CALayer *sublayer;

      while ((sublayer = [e nextObject]) != nil)
        {
          if (![sublayer isHidden])
            {
              extent = NSUnionRect(extent,
                inSuperlayer(sublayer, layerExtent(sublayer)));
            }
        }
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

  if ([layer superlayer] != nil)
    {
      r = inSuperlayer(layer, layerExtent(layer));
      for (root = [layer superlayer]; [root superlayer] != nil;
           root = [root superlayer])
        {
          if ([root isHidden])
            {
              return nil;
            }
          if ([root masksToBounds])
            {
              r = NSIntersectionRect(r, [root bounds]);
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
                             cache: (BOOL)useCache;
@end

void
GSCompositeSublayers(CALayer *layer, NSRect dirty, NSRect visible,
                     CGFloat opacity, BOOL cache)
{
  NSMutableArray *sublayers = [[layer sublayers] mutableCopy];
  NSUInteger i;

  /* Lower zPosition first; the order of equal ones is kept. */
  for (i = 1; i < [sublayers count]; i++)
    {
      CALayer *sublayer = [sublayers objectAtIndex: i];
      NSUInteger j = i;

      while (j > 0 && [[sublayers objectAtIndex: j - 1] zPosition]
                        > [sublayer zPosition])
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
      NSRect frame = [sublayer frame];
      NSRect bounds = [sublayer bounds];
      CGFloat fraction = opacity * [sublayer opacity];
      NSRect localDirty, localVisible;
      NSAffineTransform *transform;
      NSPoint offset;

      if ([sublayer isHidden] || fraction <= 0 || NSIsEmptyRect(frame)
          || !NSIntersectsRect(inSuperlayer(sublayer, layerExtent(sublayer)),
                               dirty))
        {
          continue;
        }
      offset = NSMakePoint(NSMinX(bounds) - NSMinX(frame),
                           NSMinY(bounds) - NSMinY(frame));
      localDirty = NSOffsetRect(dirty, offset.x, offset.y);
      localVisible = NSOffsetRect(visible, offset.x, offset.y);
      [NSGraphicsContext saveGraphicsState];
      @try
        {
          transform = [NSAffineTransform transform];
          [transform translateXBy: -offset.x yBy: -offset.y];
          [transform concat];
          if ([sublayer masksToBounds])
            {
              [boundsPath(sublayer, bounds, 0) addClip];
              localDirty = NSIntersectionRect(localDirty, bounds);
              localVisible = NSIntersectionRect(localVisible, bounds);
            }
          GSDrawLayerBackground(sublayer, bounds, fraction);
          [sublayer _gsCompositeContentInRect: localDirty
                                      visible: localVisible
                                     fraction: fraction
                                        cache: cache];
          GSCompositeSublayers(sublayer, localDirty, localVisible,
                               fraction, cache);
          GSDrawLayerBorder(sublayer, bounds, fraction);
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
      _opacity = 1.0;
      _shadowOffset = NSMakeSize(0.0, -3.0);
      _shadowRadius = 3.0;
      _contentsScale = 1.0;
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

- (CGRect) frame
{
  CGRect frame;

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
  setColor(&_shadowColor, color);
}

- (float) shadowOpacity
{
  return _shadowOpacity;
}

- (void) setShadowOpacity: (float)opacity
{
  _shadowOpacity = opacity;
}

- (CGSize) shadowOffset
{
  return _shadowOffset;
}

- (void) setShadowOffset: (CGSize)offset
{
  _shadowOffset = offset;
}

- (CGFloat) shadowRadius
{
  return _shadowRadius;
}

- (void) setShadowRadius: (CGFloat)radius
{
  _shadowRadius = radius;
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

- (instancetype) presentationLayer
{
  return self;
}

- (instancetype) modelLayer
{
  return self;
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
