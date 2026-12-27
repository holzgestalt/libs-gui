/*
   NSDraggingSession.m

   A drag that a view started with -beginDraggingSessionWithItems:event:source:.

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

#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import "AppKit/NSDraggingSession.h"
#import "AppKit/NSDraggingItem.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSPasteboard.h"
#import "AppKit/NSView.h"
#import "AppKit/NSWindow.h"
#import "GSDraggingSession.h"

static NSInteger sequenceNumber = 0;

@implementation NSDraggingSession

- (id) _initWithItems: (NSArray *)items
                 view: (NSView *)view
               source: (id)source
{
  if ((self = [super init]) != nil)
    {
      ASSIGNCOPY(_items, items);
      _view = view;
      _source = source;
      _animates = YES;
      ASSIGN(_pasteboard, [NSPasteboard pasteboardWithName: NSDragPboard]);
      sequenceNumber++;
    }
  return self;
}

- (void) dealloc
{
  RELEASE(_items);
  RELEASE(_pasteboard);
  [super dealloc];
}

- (NSDraggingFormation) draggingFormation
{
  return _formation;
}

- (void) setDraggingFormation: (NSDraggingFormation)formation
{
  _formation = formation;
}

- (BOOL) animatesToStartingPositionsOnCancelOrFail
{
  return _animates;
}

- (void) setAnimatesToStartingPositionsOnCancelOrFail: (BOOL)flag
{
  _animates = flag;
}

- (NSInteger) draggingLeaderIndex
{
  return _leaderIndex;
}

- (void) setDraggingLeaderIndex: (NSInteger)index
{
  _leaderIndex = index;
}

- (NSPasteboard *) draggingPasteboard
{
  return _pasteboard;
}

- (NSInteger) draggingSequenceNumber
{
  return sequenceNumber;
}

- (NSPoint) draggingLocation
{
  return _location;
}

- (void) enumerateDraggingItemsWithOptions: (NSDraggingItemEnumerationOptions)options
                                   forView: (NSView *)view
                                   classes: (NSArray *)classes
                             searchOptions: (NSDictionary *)searchOptions
                                usingBlock: (GSDraggingItemEnumerationBlock)block
{
  NSInteger index = 0;
  BOOL stop = NO;

  if (block == NULL)
    {
      return;
    }
  for (NSDraggingItem *item in _items)
    {
      BOOL wanted = ([classes count] == 0);
      NSRect frame;

      for (Class c in classes)
        {
          if ([[item item] isKindOfClass: c])
            {
              wanted = YES;
              break;
            }
        }
      if (wanted)
        {
          frame = [item draggingFrame];
          if (view != nil && view != _view
            && [view window] == [_view window])
            {
              [item setDraggingFrame: [view convertRect: frame
                                               fromView: _view]];
            }
          CALL_BLOCK(block, item, index, &stop);
          [item setDraggingFrame: frame];
          if (stop)
            {
              break;
            }
        }
      index++;
    }
}

/* The image the drag shows: the items' images, where the items are in the
   view.  Sets origin to where its lower left corner is in the view. */
- (NSImage *) _imageWithOrigin: (NSPoint *)origin
{
  NSRect bounds = NSZeroRect;
  NSImage *image;
  BOOL flipped = [_view isFlipped];

  for (NSDraggingItem *item in _items)
    {
      bounds = NSUnionRect(bounds, [item draggingFrame]);
    }
  if (NSIsEmptyRect(bounds))
    {
      bounds.size = NSMakeSize(1, 1);
    }
  *origin = NSMakePoint(NSMinX(bounds),
    flipped ? NSMaxY(bounds) : NSMinY(bounds));

  image = AUTORELEASE([[NSImage alloc] initWithSize: bounds.size]);
  [image lockFocus];
  for (NSDraggingItem *item in _items)
    {
      NSRect frame = [item draggingFrame];
      CGFloat x = NSMinX(frame) - NSMinX(bounds);
      CGFloat y = flipped ? NSMaxY(bounds) - NSMaxY(frame)
        : NSMinY(frame) - NSMinY(bounds);

      for (NSDraggingImageComponent *component in [item imageComponents])
        {
          NSRect r = [component frame];
          id contents = [component contents];

          if (![contents isKindOfClass: [NSImage class]])
            {
              continue;
            }
          r.origin.x += x;
          r.origin.y = flipped
            ? y + NSHeight(frame) - NSMaxY(r) : y + NSMinY(r);
          [(NSImage *)contents drawInRect: r
                                 fromRect: NSZeroRect
                                operation: NSCompositeSourceOver
                                 fraction: 1.0];
        }
    }
  [image unlockFocus];
  return image;
}

- (void) _beginWithEvent: (NSEvent *)event
{
  NSMutableArray *objects = [NSMutableArray arrayWithCapacity: [_items count]];
  NSPoint origin;
  NSImage *image;

  for (NSDraggingItem *item in _items)
    {
      if ([item item] != nil)
        {
          [objects addObject: [item item]];
        }
    }
  [_pasteboard clearContents];
  [_pasteboard writeObjects: objects];
  image = [self _imageWithOrigin: &origin];
  [self _dragImage: image at: origin event: event];
}

- (void) _dragImage: (NSImage *)image
                 at: (NSPoint)origin
              event: (NSEvent *)event
{
  RETAIN(self);
  [_view dragImage: image
                at: origin
            offset: NSZeroSize
             event: event
        pasteboard: _pasteboard
            source: self
         slideBack: _animates];
  AUTORELEASE(self);
}

/* The drag view talks to the session as the drag's source; the session
   tells its source in NSDraggingSource's terms. */
- (NSDragOperation) draggingSourceOperationMaskForLocal: (BOOL)isLocal
{
  NSDraggingContext context = isLocal ? NSDraggingContextWithinApplication
    : NSDraggingContextOutsideApplication;

  if ([_source respondsToSelector:
    @selector(draggingSession:sourceOperationMaskForDraggingContext:)])
    {
      return [_source draggingSession: self
        sourceOperationMaskForDraggingContext: context];
    }
  if ([_source respondsToSelector:
    @selector(draggingSourceOperationMaskForLocal:)])
    {
      return [_source draggingSourceOperationMaskForLocal: isLocal];
    }
  return NSDragOperationCopy;
}

- (BOOL) ignoreModifierKeysWhileDragging
{
  if ([_source respondsToSelector:
    @selector(ignoreModifierKeysForDraggingSession:)])
    {
      return [_source ignoreModifierKeysForDraggingSession: self];
    }
  return NO;
}

- (void) draggedImage: (NSImage *)image beganAt: (NSPoint)screenPoint
{
  _location = screenPoint;
  if ([_source respondsToSelector:
    @selector(draggingSession:willBeginAtPoint:)])
    {
      [_source draggingSession: self willBeginAtPoint: screenPoint];
    }
}

- (void) draggedImage: (NSImage *)image movedTo: (NSPoint)screenPoint
{
  _location = screenPoint;
  if ([_source respondsToSelector:
    @selector(draggingSession:movedToPoint:)])
    {
      [_source draggingSession: self movedToPoint: screenPoint];
    }
}

- (void) draggedImage: (NSImage *)image
              endedAt: (NSPoint)screenPoint
            operation: (NSDragOperation)operation
{
  _location = screenPoint;
  if ([_source respondsToSelector:
    @selector(draggingSession:endedAtPoint:operation:)])
    {
      [_source draggingSession: self
                  endedAtPoint: screenPoint
                     operation: operation];
    }
}

- (NSArray *) namesOfPromisedFilesDroppedAtDestination: (NSURL *)destination
{
  if ([_source respondsToSelector:
    @selector(namesOfPromisedFilesDroppedAtDestination:)])
    {
      return [_source namesOfPromisedFilesDroppedAtDestination: destination];
    }
  return nil;
}

@end
