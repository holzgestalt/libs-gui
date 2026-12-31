/*
   CAAnimation.m

   Core Animation's animations and transactions.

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
#import "AppKit/NSApplication.h"
#import "QuartzCore/CAAnimation.h"
#import "QuartzCore/CATransaction.h"
#import "GSLayerAnimation.h"
#import "GSLayerTransform.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSColorSpace.h"
#import "AppKit/NSGraphics.h"
#include <math.h>
#include <time.h>
#include <stdlib.h>
#include <string.h>

CAMediaTimingFillMode const kCAFillModeForwards = @"forwards";
CAMediaTimingFillMode const kCAFillModeBackwards = @"backwards";
CAMediaTimingFillMode const kCAFillModeBoth = @"both";
CAMediaTimingFillMode const kCAFillModeRemoved = @"removed";

NSString * const kCATransactionAnimationDuration = @"animationDuration";
NSString * const kCATransactionDisableActions = @"disableActions";
NSString * const kCATransactionAnimationTimingFunction
  = @"animationTimingFunction";
NSString * const kCATransactionCompletionBlock = @"completionBlock";

/* The run loop modes animations end in, as Core Animation's do while
   menus track and modal panels run. */
static NSArray *
animationModes(void)
{
  static NSArray *modes = nil;

  if (modes == nil)
    {
      modes = [[NSArray alloc] initWithObjects: NSDefaultRunLoopMode,
        NSModalPanelRunLoopMode, NSEventTrackingRunLoopMode, nil];
    }
  return modes;
}

/* How long an animation runs, in seconds, from when it begins. */
static NSTimeInterval
activeDuration(CAAnimation *animation)
{
  CFTimeInterval duration = [animation duration];
  float speed = [animation speed];
  CFTimeInterval total;

  if (duration <= 0)
    {
      duration = 0.25;
    }
  if ([animation repeatDuration] > 0)
    {
      total = [animation repeatDuration];
    }
  else
    {
      float count = [animation repeatCount];

      if (isinf(count))
        {
          return INFINITY;
        }
      total = duration * (count > 0 ? count : 1);
      if ([animation autoreverses])
        {
          total *= 2;
        }
    }
  if (speed == 0)
    {
      return INFINITY;
    }
  return total / fabs(speed);
}

static NSTimeInterval
mediaTime(void)
{
  struct timespec now;

  clock_gettime(CLOCK_MONOTONIC, &now);
  return now.tv_sec + now.tv_nsec / 1e9;
}

/* Transactions */

@interface GSTransaction : NSObject
{
@public
  NSMutableDictionary *_values;
  NSUInteger _pending;
  BOOL _committed;
  BOOL _implicit;
  BOOL _completed;
}
- (void) animationEnded;
@end

static NSMutableArray *
transactionStack(BOOL create)
{
  NSMutableDictionary *d = [[NSThread currentThread] threadDictionary];
  NSMutableArray *stack = [d objectForKey: @"GSCATransactions"];

  if (stack == nil && create)
    {
      stack = [NSMutableArray array];
      [d setObject: stack forKey: @"GSCATransactions"];
    }
  return stack;
}

/* The innermost transaction, begun implicitly if there is none. */
static GSTransaction *
currentTransaction(void)
{
  NSMutableArray *stack = transactionStack(YES);

  if ([stack count] == 0)
    {
      GSTransaction *t = AUTORELEASE([GSTransaction new]);

      t->_implicit = YES;
      [stack addObject: t];
      [CATransaction performSelector: @selector(_gsCommitImplicit)
                          withObject: nil
                          afterDelay: 0
                             inModes: animationModes()];
    }
  return [stack lastObject];
}

@implementation GSTransaction

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _values = [NSMutableDictionary new];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_values);
  [super dealloc];
}

- (void) complete
{
  void (^block)(void) = [_values objectForKey: kCATransactionCompletionBlock];

  if (block != nil)
    {
      block();
    }
}

/* Runs the completion block once the transaction is committed and its
   animations have ended. */
- (void) completeIfDone
{
  if (_committed && _pending == 0 && !_completed)
    {
      _completed = YES;
      if ([_values objectForKey: kCATransactionCompletionBlock] != nil)
        {
          [self performSelector: @selector(complete)
                     withObject: nil
                     afterDelay: 0
                        inModes: animationModes()];
        }
    }
}

- (void) animationEnded
{
  if (_pending > 0)
    {
      _pending--;
    }
  [self completeIfDone];
}

@end

@implementation CATransaction

+ (void) begin
{
  [transactionStack(YES) addObject: AUTORELEASE([GSTransaction new])];
}

+ (void) commit
{
  NSMutableArray *stack = transactionStack(NO);
  GSTransaction *t = [stack lastObject];

  if (t == nil)
    {
      NSLog(@"CATransaction: -commit without -begin");
      return;
    }
  RETAIN(t);
  [stack removeLastObject];
  t->_committed = YES;
  [t completeIfDone];
  RELEASE(t);
}

+ (void) _gsCommitImplicit
{
  NSMutableArray *stack = transactionStack(NO);

  while ([stack count] > 0
         && ((GSTransaction *)[stack lastObject])->_implicit)
    {
      [self commit];
    }
}

+ (void) flush
{
}

static NSRecursiveLock *transactionLock = nil;

+ (void) lock
{
  if (transactionLock == nil)
    {
      transactionLock = [NSRecursiveLock new];
    }
  [transactionLock lock];
}

+ (void) unlock
{
  [transactionLock unlock];
}

+ (id) valueForKey: (NSString *)key
{
  NSEnumerator *e = [transactionStack(NO) reverseObjectEnumerator];
  GSTransaction *t;

  while ((t = [e nextObject]) != nil)
    {
      id value = [t->_values objectForKey: key];

      if (value != nil)
        {
          return value;
        }
    }
  return nil;
}

+ (void) setValue: (id)anObject forKey: (NSString *)key
{
  GSTransaction *t = currentTransaction();

  if (anObject == nil)
    {
      [t->_values removeObjectForKey: key];
    }
  else
    {
      [t->_values setObject: anObject forKey: key];
    }
}

+ (CFTimeInterval) animationDuration
{
  id value = [self valueForKey: kCATransactionAnimationDuration];

  return value != nil ? [value doubleValue] : 0.25;
}

+ (void) setAnimationDuration: (CFTimeInterval)duration
{
  [self setValue: [NSNumber numberWithDouble: duration]
          forKey: kCATransactionAnimationDuration];
}

+ (CAMediaTimingFunction *) animationTimingFunction
{
  return [self valueForKey: kCATransactionAnimationTimingFunction];
}

+ (void) setAnimationTimingFunction: (CAMediaTimingFunction *)function
{
  [self setValue: function forKey: kCATransactionAnimationTimingFunction];
}

+ (BOOL) disableActions
{
  return [[self valueForKey: kCATransactionDisableActions] boolValue];
}

+ (void) setDisableActions: (BOOL)flag
{
  [self setValue: [NSNumber numberWithBool: flag]
          forKey: kCATransactionDisableActions];
}

+ (void (^)(void)) completionBlock
{
  return [self valueForKey: kCATransactionCompletionBlock];
}

+ (void) setCompletionBlock: (void (^)(void))block
{
  id copy = [(id)block copy];

  [self setValue: copy forKey: kCATransactionCompletionBlock];
  RELEASE(copy);
}

@end

/* Where an animation is at a time of its parent: CACurrentMediaTime() for
   one added to a layer, a group's own time for one in it.  begin is when it
   begins if its beginTime is 0, and inherited how long it lasts if its
   duration is 0: an animation in a group lasts as long as the group.  Gives its progress through the current
   pass, from 0 to 1 and with its timing function, and which pass that is;
   NO when it gives no value then. */
static BOOL
animationProgress(CAAnimation *animation, double time, double begin,
                  CFTimeInterval inherited, double *progress, NSInteger *pass)
{
  CFTimeInterval duration = [animation duration];
  CFTimeInterval span, total, local;
  NSString *fill = [animation fillMode];
  CAMediaTimingFunction *timing = [animation timingFunction];
  NSInteger n;
  double p;

  if (duration <= 0)
    {
      duration = inherited > 0 ? inherited : 0.25;
    }
  if ([animation beginTime] != 0)
    {
      begin = [animation beginTime];
    }
  local = (time - begin) * [animation speed] + [animation timeOffset];
  span = [animation autoreverses] ? 2 * duration : duration;
  if ([animation repeatDuration] > 0)
    {
      total = [animation repeatDuration];
    }
  else
    {
      float count = [animation repeatCount];

      total = isinf(count) ? INFINITY : span * (count > 0 ? count : 1);
    }
  if (local < 0)
    {
      if (![fill isEqualToString: kCAFillModeBackwards]
          && ![fill isEqualToString: kCAFillModeBoth])
        {
          return NO;
        }
      local = 0;
    }
  else if (local >= total)
    {
      /* Its end is part of it: a group that holds its end holds those of
         the animations that end with it. */
      if (local > total + 1e-9
          && ![fill isEqualToString: kCAFillModeForwards]
          && ![fill isEqualToString: kCAFillModeBoth])
        {
          return NO;
        }
      local = total;
    }
  n = (NSInteger)floor(local / span);
  /* At the end of the last pass, not the start of the next. */
  if (n > 0 && local >= total && n * span >= local - 1e-9)
    {
      n--;
    }
  p = (local - n * span) / duration;
  if (p > 1)
    {
      p = 2 - p;
    }
  p = MAX(0, MIN(1, p));
  if (timing != nil)
    {
      p = [timing _gsValueAt: p];
    }
  *progress = p;
  *pass = n;
  return YES;
}

/* Values animations interpolate, as numbers: an NSNumber, an NSValue of a
   structure of floating point numbers (a point, a size, a rectangle, a
   transform) or a color. */
enum { GSValueNumber = 1, GSValueStruct, GSValueColor };
#define GSValueMaximum 16

typedef struct
{
  int kind;
  NSValue *like;                /* A structure, for its encoding. */
  NSUInteger count;
  double v[GSValueMaximum];
  NSUInteger offset[GSValueMaximum];
  char field[GSValueMaximum];
} GSAnimatedValue;

/* The fields of a structure's encoding, if they are all floating point. */
static BOOL
structFields(const char *type, GSAnimatedValue *out)
{
  NSUInteger offset = 0, size = 0;
  const char *c;

  out->count = 0;
  for (c = type; *c != '\0'; c++)
    {
      if (*c == '{')
        {
          while (*c != '\0' && *c != '=' && *c != '}')
            {
              c++;
            }
          if (*c != '=')
            {
              return NO;
            }
        }
      else if (*c == '}')
        {
          continue;
        }
      else if (*c == 'd' || *c == 'f')
        {
          NSUInteger width = *c == 'd' ? sizeof(double) : sizeof(float);

          if (out->count == GSValueMaximum)
            {
              return NO;
            }
          offset = (offset + width - 1) / width * width;
          out->offset[out->count] = offset;
          out->field[out->count] = *c;
          out->count++;
          offset += width;
        }
      else
        {
          return NO;
        }
    }
  NSGetSizeAndAlignment(type, &size, NULL);
  return out->count > 0 && size >= offset && size <= offset + sizeof(double);
}

static NSColor *
colorOf(id object)
{
  NSColor *color = nil;

  if ([object isKindOfClass: [NSColor class]])
    {
      color = object;
    }
  else if (object != nil
           && [object isKindOfClass: NSClassFromString(@"CGColor")])
    {
      color = [NSColor colorWithCGColor: (CGColorRef)object];
    }
  return [color colorUsingColorSpaceName: NSCalibratedRGBColorSpace];
}

static BOOL
readValue(id object, GSAnimatedValue *out)
{
  NSColor *color;

  memset(out, 0, sizeof(*out));
  if ([object isKindOfClass: [NSNumber class]])
    {
      char type = *[object objCType];

      if (type == 'c' || type == 'C' || type == 'B')
        {
          return NO;            /* A BOOL: no values between. */
        }
      out->kind = GSValueNumber;
      out->count = 1;
      out->v[0] = [object doubleValue];
      return YES;
    }
  if ([object isKindOfClass: [NSValue class]])
    {
      const char *type = [object objCType];
      NSUInteger size = 0, i;
      char *bytes;

      if (!structFields(type, out))
        {
          return NO;
        }
      NSGetSizeAndAlignment(type, &size, NULL);
      bytes = malloc(size);
      [object getValue: bytes];
      for (i = 0; i < out->count; i++)
        {
          out->v[i] = out->field[i] == 'd'
            ? *(double *)(bytes + out->offset[i])
            : *(float *)(bytes + out->offset[i]);
        }
      free(bytes);
      out->kind = GSValueStruct;
      out->like = object;
      return YES;
    }
  if ((color = colorOf(object)) != nil)
    {
      out->kind = GSValueColor;
      out->count = 4;
      [color getRed: &out->v[0] green: &out->v[1] blue: &out->v[2]
              alpha: &out->v[3]];
      return YES;
    }
  return NO;
}

static id
valueObject(GSAnimatedValue *value)
{
  if (value->kind == GSValueNumber)
    {
      /* @0 and @1 are integers, but what lies between them isn't: setting
         the value converts it to the property's type. */
      return [NSNumber numberWithDouble: value->v[0]];
    }
  if (value->kind == GSValueStruct)
    {
      const char *type = [value->like objCType];
      NSUInteger size = 0, i;
      char *bytes;
      NSValue *result;

      NSGetSizeAndAlignment(type, &size, NULL);
      bytes = calloc(1, size);
      for (i = 0; i < value->count; i++)
        {
          if (value->field[i] == 'd')
            {
              *(double *)(bytes + value->offset[i]) = value->v[i];
            }
          else
            {
              *(float *)(bytes + value->offset[i]) = value->v[i];
            }
        }
      result = [NSValue valueWithBytes: bytes objCType: type];
      free(bytes);
      return result;
    }
  if (value->kind == GSValueColor)
    {
      NSColor *color = [NSColor colorWithCalibratedRed: value->v[0]
                                                 green: value->v[1]
                                                  blue: value->v[2]
                                                 alpha: value->v[3]];
      id cg = (id)[color CGColor];

      /* Without Opal, a layer takes the NSColor itself. */
      return cg != nil ? cg : (id)color;
    }
  return nil;
}

static BOOL
sameKind(GSAnimatedValue *a, GSAnimatedValue *b)
{
  return a->kind == b->kind && a->count == b->count;
}

/* a + factor * b, into a. */
static void
addValue(GSAnimatedValue *a, GSAnimatedValue *b, double factor)
{
  NSUInteger i;

  for (i = 0; i < a->count; i++)
    {
      a->v[i] += factor * b->v[i];
    }
}

static BOOL
isTransform(id value)
{
  return [value isKindOfClass: [NSValue class]]
    && strcmp([value objCType], @encode(CATransform3D)) == 0;
}

/* from + factor * by, or nil.  Transforms add by transforming as by does,
   factor times, then as from does. */
static id
offsetObject(id from, id by, double factor)
{
  GSAnimatedValue a, b;

  if (isTransform(from) && isTransform(by))
    {
      CATransform3D t = [from CATransform3DValue];
      CATransform3D step = [by CATransform3DValue];
      long n = lround(fabs(factor));

      if (factor < 0)
        {
          step = CATransform3DInvert(step);
        }
      while (n-- > 0)
        {
          t = CATransform3DConcat(step, t);
        }
      return [NSValue valueWithCATransform3D: t];
    }

  if (!readValue(from, &a) || !readValue(by, &b) || !sameKind(&a, &b))
    {
      return nil;
    }
  addValue(&a, &b, factor);
  return valueObject(&a);
}

/* The value progress of the way from one to the other.  Values that have
   none between them change halfway.  A missing color is the other one,
   transparent. */
static id
interpolate(id from, id to, double progress)
{
  GSAnimatedValue a, b;
  BOOL hasA, hasB;
  NSUInteger i;

  /* A transform goes through its scales, rotation and translation, so
     that a turn doesn't shrink on its way. */
  if (isTransform(from) && isTransform(to))
    {
      GSTransformParts p = GSTransformDecompose([from CATransform3DValue]);
      GSTransformParts q = GSTransformDecompose([to CATransform3DValue]);
      CGFloat *r = &p.rest.m11, *rq = &q.rest.m11;

      p.scaleX += (q.scaleX - p.scaleX) * progress;
      p.scaleY += (q.scaleY - p.scaleY) * progress;
      p.rotation += (q.rotation - p.rotation) * progress;
      p.translateX += (q.translateX - p.translateX) * progress;
      p.translateY += (q.translateY - p.translateY) * progress;
      for (i = 0; i < 16; i++)
        {
          r[i] += (rq[i] - r[i]) * progress;
        }
      return [NSValue valueWithCATransform3D: GSTransformCompose(p)];
    }
  hasA = readValue(from, &a);
  hasB = readValue(to, &b);

  if (hasA && !hasB && to == nil && a.kind == GSValueColor)
    {
      b = a;
      b.v[3] = 0;
      hasB = YES;
    }
  else if (hasB && !hasA && from == nil && b.kind == GSValueColor)
    {
      a = b;
      a.v[3] = 0;
      hasA = YES;
    }
  if (!hasA || !hasB || !sameKind(&a, &b))
    {
      return progress < 0.5 ? from : to;
    }
  for (i = 0; i < a.count; i++)
    {
      a.v[i] += (b.v[i] - a.v[i]) * progress;
    }
  return valueObject(&a);
}

/* Animations on layers */

@interface CAAnimation (GSApplying)
/* Sets the value the animation gives at a time of its parent on a
   presentation layer, a copy of model.  Returns whether it set one. */
- (BOOL) _gsApplyTo: (CALayer *)presentation model: (CALayer *)model
               time: (double)time begin: (double)begin
          inherited: (CFTimeInterval)inherited;
- (BOOL) _gsChangesContentOf: (CALayer *)layer;
@end

@implementation GSLayerAnimation

- (id) initWithAnimation: (CAAnimation *)animation
                  forKey: (NSString *)key
                   layer: (CALayer *)layer
{
  if ((self = [super init]) != nil)
    {
      _layer = layer;
      ASSIGNCOPY(_key, key);
      _animation = [animation copy];
      /* The animation keeps the transactions open now waiting. */
      _transactions = [[NSMutableArray alloc]
        initWithArray: transactionStack(NO)];
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_key);
  RELEASE(_animation);
  RELEASE(_transactions);
  RELEASE(_drawnView);
  [super dealloc];
}

- (void) run
{
  NSTimeInterval delay = 0;
  NSTimeInterval duration = activeDuration(_animation);
  NSEnumerator *e = [_transactions objectEnumerator];
  GSTransaction *t;

  while ((t = [e nextObject]) != nil)
    {
      t->_pending++;
    }
  _addedAt = mediaTime();
  if (_layer != nil)
    {
      NSEnumerator *modes = [animationModes() objectEnumerator];
      NSString *mode;

      _timer = RETAIN([NSTimer timerWithTimeInterval: 1.0 / 60
                                              target: self
                                            selector: @selector(tick:)
                                            userInfo: nil
                                             repeats: YES]);
      while ((mode = [modes nextObject]) != nil)
        {
          [[NSRunLoop currentRunLoop] addTimer: _timer forMode: mode];
        }
    }
  if ([_animation beginTime] > 0)
    {
      delay = MAX(0, [_animation beginTime] - mediaTime());
    }
  [self performSelector: @selector(begin)
             withObject: nil
             afterDelay: delay
                inModes: animationModes()];
  if (!isinf(duration))
    {
      [self performSelector: @selector(end)
                 withObject: nil
                 afterDelay: delay + duration
                    inModes: animationModes()];
    }
}

- (void) begin
{
  id delegate = [_animation delegate];

  if (_stopped || _started)
    {
      return;
    }
  _started = YES;
  if ([delegate respondsToSelector: @selector(animationDidStart:)])
    {
      [delegate animationDidStart: _animation];
    }
}

- (void) tick: (NSTimer *)timer
{
  if (_layer != nil && (_drawnView != nil || [self appliesAt: mediaTime()]))
    {
      GSLayerAnimationDraw(_layer, self);
    }
}

- (BOOL) appliesAt: (double)now
{
  double progress;
  NSInteger pass;

  return animationProgress(_animation, now, _addedAt, 0, &progress, &pass);
}

- (BOOL) applyTo: (CALayer *)presentation model: (CALayer *)model
              at: (double)now
{
  return [_animation _gsApplyTo: presentation model: model
                           time: now begin: _addedAt inherited: 0];
}

- (BOOL) changesContentOf: (CALayer *)layer
{
  return [_animation _gsChangesContentOf: layer];
}

/* Draws the layer as it is without the animation. */
- (void) drawLast
{
  if (_layer != nil && _drawnView != nil)
    {
      GSLayerAnimationDraw(_layer, self);
    }
  DESTROY(_drawnView);
}

- (void) stop
{
  NSEnumerator *e = [_transactions objectEnumerator];
  GSTransaction *t;

  _stopped = YES;
  [_timer invalidate];
  DESTROY(_timer);
  [NSObject cancelPreviousPerformRequestsWithTarget: self
                                           selector: @selector(begin)
                                             object: nil];
  [NSObject cancelPreviousPerformRequestsWithTarget: self
                                           selector: @selector(end)
                                             object: nil];
  while ((t = [e nextObject]) != nil)
    {
      [t animationEnded];
    }
  [_transactions removeAllObjects];
}

- (void) notifyStop: (NSNumber *)finished
{
  id delegate = [_animation delegate];

  if ([delegate respondsToSelector: @selector(animationDidStop:finished:)])
    {
      [delegate animationDidStop: _animation finished: [finished boolValue]];
    }
}

- (void) end
{
  if (_stopped)
    {
      return;
    }
  RETAIN(self);
  [self begin];
  [self stop];
  if ([_animation isRemovedOnCompletion])
    {
      [_layer _gsForgetAnimation: self];
    }
  [self drawLast];
  [self notifyStop: [NSNumber numberWithBool: YES]];
  RELEASE(self);
}

- (void) cancelNotifying: (BOOL)notify
{
  if (_stopped)
    {
      return;
    }
  [self stop];
  [self drawLast];
  if (notify)
    {
      [self performSelector: @selector(notifyStop:)
                 withObject: [NSNumber numberWithBool: NO]
                 afterDelay: 0
                    inModes: animationModes()];
    }
}

@end

/* The animations */

@implementation CAAnimation

+ (instancetype) animation
{
  return AUTORELEASE([[self alloc] init]);
}

- (BOOL) _gsApplyTo: (CALayer *)presentation model: (CALayer *)model
               time: (double)time begin: (double)begin
          inherited: (CFTimeInterval)inherited
{
  return NO;
}

- (BOOL) _gsChangesContentOf: (CALayer *)layer
{
  return NO;
}

+ (id) defaultValueForKey: (NSString *)key
{
  return nil;
}

+ (BOOL) supportsSecureCoding
{
  return YES;
}

- (BOOL) shouldArchiveValueForKey: (NSString *)key
{
  return YES;
}

- (id) init
{
  if ((self = [super init]) != nil)
    {
      _speed = 1;
      _removedOnCompletion = YES;
      _fillMode = RETAIN(kCAFillModeRemoved);
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_fillMode);
  RELEASE(_timingFunction);
  RELEASE(_delegate);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAAnimation *copy = [[[self class] allocWithZone: zone] init];

  copy->_beginTime = _beginTime;
  copy->_duration = _duration;
  copy->_speed = _speed;
  copy->_timeOffset = _timeOffset;
  copy->_repeatCount = _repeatCount;
  copy->_repeatDuration = _repeatDuration;
  copy->_autoreverses = _autoreverses;
  ASSIGN(copy->_fillMode, _fillMode);
  ASSIGN(copy->_timingFunction, _timingFunction);
  ASSIGN(copy->_delegate, _delegate);
  copy->_removedOnCompletion = _removedOnCompletion;
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [coder encodeDouble: _beginTime forKey: @"beginTime"];
  [coder encodeDouble: _duration forKey: @"duration"];
  [coder encodeFloat: _speed forKey: @"speed"];
  [coder encodeDouble: _timeOffset forKey: @"timeOffset"];
  [coder encodeFloat: _repeatCount forKey: @"repeatCount"];
  [coder encodeDouble: _repeatDuration forKey: @"repeatDuration"];
  [coder encodeBool: _autoreverses forKey: @"autoreverses"];
  [coder encodeObject: _fillMode forKey: @"fillMode"];
  [coder encodeObject: _timingFunction forKey: @"timingFunction"];
  [coder encodeBool: _removedOnCompletion forKey: @"removedOnCompletion"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [self init]) != nil)
    {
      _beginTime = [coder decodeDoubleForKey: @"beginTime"];
      _duration = [coder decodeDoubleForKey: @"duration"];
      if ([coder containsValueForKey: @"speed"])
        {
          _speed = [coder decodeFloatForKey: @"speed"];
        }
      _timeOffset = [coder decodeDoubleForKey: @"timeOffset"];
      _repeatCount = [coder decodeFloatForKey: @"repeatCount"];
      _repeatDuration = [coder decodeDoubleForKey: @"repeatDuration"];
      _autoreverses = [coder decodeBoolForKey: @"autoreverses"];
      if ([coder containsValueForKey: @"fillMode"])
        {
          ASSIGN(_fillMode, [coder decodeObjectOfClass: [NSString class]
                                                forKey: @"fillMode"]);
        }
      ASSIGN(_timingFunction,
        [coder decodeObjectOfClass: [CAMediaTimingFunction class]
                            forKey: @"timingFunction"]);
      if ([coder containsValueForKey: @"removedOnCompletion"])
        {
          _removedOnCompletion
            = [coder decodeBoolForKey: @"removedOnCompletion"];
        }
    }
  return self;
}

- (void) runActionForKey: (NSString *)event
                  object: (id)anObject
               arguments: (NSDictionary *)dict
{
  if ([anObject isKindOfClass: [CALayer class]])
    {
      [(CALayer *)anObject addAnimation: self forKey: event];
    }
}

- (CFTimeInterval) beginTime { return _beginTime; }
- (void) setBeginTime: (CFTimeInterval)t { _beginTime = t; }
- (CFTimeInterval) duration { return _duration; }
- (void) setDuration: (CFTimeInterval)d { _duration = d; }
- (float) speed { return _speed; }
- (void) setSpeed: (float)s { _speed = s; }
- (CFTimeInterval) timeOffset { return _timeOffset; }
- (void) setTimeOffset: (CFTimeInterval)t { _timeOffset = t; }
- (float) repeatCount { return _repeatCount; }
- (void) setRepeatCount: (float)c { _repeatCount = c; }
- (CFTimeInterval) repeatDuration { return _repeatDuration; }
- (void) setRepeatDuration: (CFTimeInterval)d { _repeatDuration = d; }
- (BOOL) autoreverses { return _autoreverses; }
- (void) setAutoreverses: (BOOL)flag { _autoreverses = flag; }
- (CAMediaTimingFillMode) fillMode { return _fillMode; }
- (void) setFillMode: (CAMediaTimingFillMode)mode { ASSIGNCOPY(_fillMode, mode); }
- (CAMediaTimingFunction *) timingFunction { return _timingFunction; }
- (void) setTimingFunction: (CAMediaTimingFunction *)f { ASSIGN(_timingFunction, f); }
- (id<CAAnimationDelegate>) delegate { return _delegate; }
- (void) setDelegate: (id<CAAnimationDelegate>)d { ASSIGN(_delegate, (id)d); }
- (BOOL) isRemovedOnCompletion { return _removedOnCompletion; }
- (void) setRemovedOnCompletion: (BOOL)flag { _removedOnCompletion = flag; }

@end

@implementation CAPropertyAnimation

+ (instancetype) animationWithKeyPath: (NSString *)path
{
  CAPropertyAnimation *animation = [self animation];

  [animation setKeyPath: path];
  return animation;
}

- (void) dealloc
{
  RELEASE(_keyPath);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAPropertyAnimation *copy = [super copyWithZone: zone];

  ASSIGN(copy->_keyPath, _keyPath);
  copy->_additive = _additive;
  copy->_cumulative = _cumulative;
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _keyPath forKey: @"keyPath"];
  [coder encodeBool: _additive forKey: @"additive"];
  [coder encodeBool: _cumulative forKey: @"cumulative"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_keyPath, [coder decodeObjectOfClass: [NSString class]
                                           forKey: @"keyPath"]);
      _additive = [coder decodeBoolForKey: @"additive"];
      _cumulative = [coder decodeBoolForKey: @"cumulative"];
    }
  return self;
}

- (NSString *) keyPath { return _keyPath; }
- (void) setKeyPath: (NSString *)path { ASSIGNCOPY(_keyPath, path); }

- (BOOL) _gsChangesContentOf: (CALayer *)layer
{
  NSString *key = [[_keyPath componentsSeparatedByString: @"."] objectAtIndex: 0];

  return _keyPath != nil && ([key isEqualToString: @"contents"]
                             || [[layer class] needsDisplayForKey: key]);
}
- (BOOL) isAdditive { return _additive; }
- (void) setAdditive: (BOOL)flag { _additive = flag; }
- (BOOL) isCumulative { return _cumulative; }
- (void) setCumulative: (BOOL)flag { _cumulative = flag; }

@end

@implementation CABasicAnimation

- (void) dealloc
{
  RELEASE(_fromValue);
  RELEASE(_toValue);
  RELEASE(_byValue);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CABasicAnimation *copy = [super copyWithZone: zone];

  ASSIGN(copy->_fromValue, _fromValue);
  ASSIGN(copy->_toValue, _toValue);
  ASSIGN(copy->_byValue, _byValue);
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _fromValue forKey: @"fromValue"];
  [coder encodeObject: _toValue forKey: @"toValue"];
  [coder encodeObject: _byValue forKey: @"byValue"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_fromValue, [coder decodeObjectForKey: @"fromValue"]);
      ASSIGN(_toValue, [coder decodeObjectForKey: @"toValue"]);
      ASSIGN(_byValue, [coder decodeObjectForKey: @"byValue"]);
    }
  return self;
}

- (id) fromValue { return _fromValue; }
- (void) setFromValue: (id)value { ASSIGN(_fromValue, value); }
- (id) toValue { return _toValue; }
- (void) setToValue: (id)value { ASSIGN(_toValue, value); }
- (id) byValue { return _byValue; }
- (void) setByValue: (id)value { ASSIGN(_byValue, value); }

- (BOOL) _gsApplyTo: (CALayer *)presentation model: (CALayer *)model
               time: (double)time begin: (double)begin
          inherited: (CFTimeInterval)inherited
{
  NSString *path = [self keyPath];
  double progress;
  NSInteger pass;
  id current, from, to, value;

  if (path == nil
      || !animationProgress(self, time, begin, inherited, &progress, &pass))
    {
      return NO;
    }
  /* Missing ends are the layer's own value. */
  current = [model valueForKeyPath: path];
  if (_fromValue != nil && _toValue != nil)
    {
      from = _fromValue;
      to = _toValue;
    }
  else if (_fromValue != nil && _byValue != nil)
    {
      from = _fromValue;
      to = offsetObject(_fromValue, _byValue, 1);
    }
  else if (_toValue != nil && _byValue != nil)
    {
      from = offsetObject(_toValue, _byValue, -1);
      to = _toValue;
    }
  else if (_fromValue != nil)
    {
      from = _fromValue;
      to = current;
    }
  else if (_toValue != nil)
    {
      from = current;
      to = _toValue;
    }
  else if (_byValue != nil)
    {
      from = current;
      to = offsetObject(current, _byValue, 1);
    }
  else
    {
      return NO;
    }
  value = interpolate(from, to, progress);
  /* Each pass of a cumulative animation goes on from where the last one
     ended. */
  if ([self isCumulative] && pass > 0 && to != nil)
    {
      id moved = offsetObject(value, to, pass);

      if (moved != nil)
        {
          value = moved;
        }
    }
  if ([self isAdditive])
    {
      id sum = offsetObject([presentation valueForKeyPath: path], value, 1);

      if (sum != nil)
        {
          value = sum;
        }
    }
  [presentation setValue: value forKeyPath: path];
  return YES;
}

@end

@implementation CAAnimationGroup

- (void) dealloc
{
  RELEASE(_animations);
  [super dealloc];
}

- (id) copyWithZone: (NSZone *)zone
{
  CAAnimationGroup *copy = [super copyWithZone: zone];

  ASSIGN(copy->_animations, _animations);
  return copy;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  [super encodeWithCoder: coder];
  [coder encodeObject: _animations forKey: @"animations"];
}

- (id) initWithCoder: (NSCoder *)coder
{
  if ((self = [super initWithCoder: coder]) != nil)
    {
      ASSIGN(_animations, [coder decodeObjectForKey: @"animations"]);
    }
  return self;
}

- (NSArray *) animations { return _animations; }
- (void) setAnimations: (NSArray *)animations { ASSIGNCOPY(_animations, animations); }

/* The animations in a group run in the group's time, which its timing
   function shapes. */
- (BOOL) _gsApplyTo: (CALayer *)presentation model: (CALayer *)model
               time: (double)time begin: (double)begin
          inherited: (CFTimeInterval)inherited
{
  NSEnumerator *e = [_animations objectEnumerator];
  CAAnimation *animation;
  CFTimeInterval duration = [self duration] > 0 ? [self duration]
    : (inherited > 0 ? inherited : 0.25);
  double progress;
  NSInteger pass;
  BOOL applied = NO;

  if (!animationProgress(self, time, begin, inherited, &progress, &pass))
    {
      return NO;
    }
  while ((animation = [e nextObject]) != nil)
    {
      applied |= [animation _gsApplyTo: presentation model: model
                                  time: progress * duration begin: 0
                             inherited: duration];
    }
  return applied;
}

- (BOOL) _gsChangesContentOf: (CALayer *)layer
{
  NSEnumerator *e = [_animations objectEnumerator];
  CAAnimation *animation;

  while ((animation = [e nextObject]) != nil)
    {
      if ([animation _gsChangesContentOf: layer])
        {
          return YES;
        }
    }
  return NO;
}

@end
