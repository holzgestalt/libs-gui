/* NSSegmentedCell.m
 *
 * Copyright (C) 2007 Free Software Foundation, Inc.
 *
 * Author:	Gregory John Casamento <greg.casamento@gmail.com>
 * Date:	2007
 * 
 * This file is part of GNUstep.
 * 
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU Lesser General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 * 
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public License for more details.
 * 
 * You should have received a copy of the GNU Lesser General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110 
 * USA.
 */

#import <Foundation/NSArray.h>
#import <Foundation/NSEnumerator.h>
#import <Foundation/NSException.h>
#import "AppKit/NSColor.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSFont.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSMenu.h"
#import "AppKit/NSSegmentedCell.h"
#import "AppKit/NSStringDrawing.h"
#import "GNUstepGUI/GSTheme.h"

@interface NSSegmentItem : NSObject
{
  BOOL _selected;
  BOOL _enabled;
  NSInteger _tag;
  CGFloat _width;
  NSMenu *_menu;
  NSString *_label;
  NSString *_tool_tip;
  NSImage *_image;
  NSRect _frame;
  NSToolTipTag _toolTipTag; // Tooltip rectangle in the control view, 0 if none
  NSImageScaling _imageScaling;
}

- (BOOL) isSelected;
- (void) setSelected: (BOOL)flag;
- (BOOL) isEnabled;
- (void) setEnabled: (BOOL)flag;
- (NSMenu *) menu;
- (void) setMenu: (NSMenu *)menu;
- (NSString *) label;
- (void) setLabel: (NSString *)label;
- (NSString *) toolTip;
- (void) setToolTip: (NSString *)toolTip;
- (NSImage *) image;
- (void) setImage: (NSImage *)image;
- (NSInteger) tag;
- (void) setTag: (NSInteger)tag;
- (CGFloat) width;
- (void) setWidth: (CGFloat)width;
- (NSRect) frame;
- (void) setFrame: (NSRect)frame;
- (NSToolTipTag) toolTipTag;
- (void) setToolTipTag: (NSToolTipTag)tag;
- (NSImageScaling) imageScaling;
- (void) setImageScaling: (NSImageScaling)scaling;
@end

@implementation NSSegmentItem

- (id) init
{
  self = [super init];
  if (nil == self)
    return nil;

  _enabled = YES;
  _imageScaling = NSImageScaleNone;
 
  return self;
}

- (NSImageScaling) imageScaling
{
  return _imageScaling;
}

- (void) setImageScaling: (NSImageScaling)scaling
{
  _imageScaling = scaling;
}

- (void) dealloc
{
  TEST_RELEASE(_label);
  TEST_RELEASE(_image);
  TEST_RELEASE(_menu);
  TEST_RELEASE(_tool_tip);

  [super dealloc];
}

- (BOOL) isSelected
{
  return _selected;
}

- (void) setSelected: (BOOL)flag
{
  _selected = flag;
}

- (BOOL) isEnabled
{
  return _enabled;
}

- (void) setEnabled: (BOOL)flag
{
  _enabled = flag;
}

- (NSMenu *) menu
{
  return _menu;
}

- (void) setMenu: (NSMenu *)menu
{
  ASSIGN(_menu, menu);
}

- (NSString *) label
{
  return _label;
}

- (void) setLabel: (NSString *)label
{
  ASSIGN(_label, label);
}

- (NSString *) toolTip
{
  return _tool_tip;
}

- (void) setToolTip: (NSString *)toolTip
{
  ASSIGN(_tool_tip, toolTip);
}

- (NSImage *) image
{
  return _image;
}

- (void) setImage: (NSImage *)image
{
  ASSIGN(_image, image);
}

- (NSInteger) tag
{
  return _tag;
}

- (void) setTag: (NSInteger)tag
{
  _tag = tag;
}

- (CGFloat) width
{
  return _width;
}

- (void) setWidth: (CGFloat)width
{
  _width = width;
}

- (NSRect) frame
{
  return _frame;
}

- (void) setFrame: (NSRect)frame
{
  _frame = frame;
}

- (NSToolTipTag) toolTipTag
{
  return _toolTipTag;
}

- (void) setToolTipTag: (NSToolTipTag)tag
{
  _toolTipTag = tag;
}

- (void) encodeWithCoder:(NSCoder *) aCoder
{
  if ([aCoder allowsKeyedCoding])
    {
      if (_label != nil)
        [aCoder encodeObject: _label forKey: @"NSSegmentItemLabel"];
      if (_image != nil)
        [aCoder encodeObject: _image forKey: @"NSSegmentItemImage"];
      if (_menu != nil)
        [aCoder encodeObject: _menu forKey: @"NSSegmentItemMenu"];
      if (_enabled)
        [aCoder encodeBool: YES forKey: @"NSSegmentItemEnabled"];
      else
        [aCoder encodeBool: YES forKey: @"NSSegmentItemDisabled"];
      if (_selected)
        [aCoder encodeBool: YES forKey: @"NSSegmentItemSelected"];
      if (_width != 0.0)
        [aCoder encodeFloat: _width forKey: @"NSSegmentItemWidth"];
      if (_tag != 0)
        [aCoder encodeInt: _tag forKey: @"NSSegmentItemTag"];
      if (_imageScaling != NSImageScaleNone)
        [aCoder encodeInt: _imageScaling forKey: @"NSSegmentItemImageScaling"];
    }
  else
    {
      [aCoder encodeObject: _label];
      [aCoder encodeObject: _image];
      [aCoder encodeObject: _menu];
      [aCoder encodeValueOfObjCType: @encode(BOOL) at: &_enabled];
      [aCoder encodeValueOfObjCType: @encode(BOOL) at: &_selected];
      [aCoder encodeValueOfObjCType: @encode(CGFloat) at: &_width];
      [aCoder encodeValueOfObjCType: @encode(NSInteger) at: &_tag];
    }
}

- (id) initWithCoder: (NSCoder *)aDecoder
{
  if ([aDecoder allowsKeyedCoding])
    {
      if ([aDecoder containsValueForKey: @"NSSegmentItemLabel"])
        [self setLabel: [aDecoder decodeObjectForKey: @"NSSegmentItemLabel"]];
      if ([aDecoder containsValueForKey: @"NSSegmentItemImage"])
        [self setImage: [aDecoder decodeObjectForKey: @"NSSegmentItemImage"]];
      if ([aDecoder containsValueForKey: @"NSSegmentItemMenu"])
        [self setMenu: [aDecoder decodeObjectForKey: @"NSSegmentItemMenu"]];
      if ([aDecoder containsValueForKey: @"NSSegmentItemEnabled"])
          _enabled = [aDecoder decodeBoolForKey: @"NSSegmentItemEnabled"];
      else if ([aDecoder containsValueForKey: @"NSSegmentItemDisabled"])
          _enabled = ![aDecoder decodeBoolForKey: @"NSSegmentItemDisabled"];
      else
          _enabled = YES;
      if ([aDecoder containsValueForKey: @"NSSegmentItemSelected"])
        _selected = [aDecoder decodeBoolForKey: @"NSSegmentItemSelected"];
      if ([aDecoder containsValueForKey: @"NSSegmentItemWidth"])
        _width = [aDecoder decodeFloatForKey: @"NSSegmentItemWidth"];
      if ([aDecoder containsValueForKey: @"NSSegmentItemTag"])
	_tag = [aDecoder decodeIntForKey: @"NSSegmentItemTag"];
      /* The archive leaves out the default, NSImageScaleNone. */
      _imageScaling = NSImageScaleNone;
      if ([aDecoder containsValueForKey: @"NSSegmentItemImageScaling"])
	_imageScaling = [aDecoder decodeIntForKey: @"NSSegmentItemImageScaling"];
    }
  else
    {
      ASSIGN(_label,[aDecoder decodeObject]);
      ASSIGN(_image,[aDecoder decodeObject]);
      ASSIGN(_menu, [aDecoder decodeObject]);
      [aDecoder decodeValueOfObjCType: @encode(BOOL) at: &_enabled];
      [aDecoder decodeValueOfObjCType: @encode(BOOL) at: &_selected];
      [aDecoder decodeValueOfObjCType: @encode(CGFloat) at: &_width];
      [aDecoder decodeValueOfObjCType: @encode(NSInteger) at: &_tag];
    }

  return self;
}

@end

@interface NSSegmentedCell (Private)
- (void) _removeToolTipOfSegment: (NSSegmentItem *)segment;
@end

@implementation NSSegmentedCell 

- (id) init
{
  self = [super initTextCell: @""];
  if (!self)
    return nil;

  _segmentCellFlags._tracking_mode = NSSegmentSwitchTrackingSelectOne;
  _items = [[NSMutableArray alloc] initWithCapacity: 2];
  _selected_segment = -1;
  [self setAlignment: NSCenterTextAlignment];
 
  return self;
}

- (id) initImageCell: (NSImage*)anImage
{
  self = [super initImageCell: anImage];
  if (!self)
    return nil;
  
  _segmentCellFlags._tracking_mode = NSSegmentSwitchTrackingSelectOne;
  _items = [[NSMutableArray alloc] initWithCapacity: 2];
  _selected_segment = -1;
  [self setAlignment: NSCenterTextAlignment];
 
  return self;
}

- (id) initTextCell: (NSString*)aString
{
  self = [super initTextCell: aString];
  if (!self)
    return nil;
  
  _segmentCellFlags._tracking_mode = NSSegmentSwitchTrackingSelectOne;
  _items = [[NSMutableArray alloc] initWithCapacity: 2];
  _selected_segment = -1;
  [self setAlignment: NSCenterTextAlignment];
  
  return self;
}

- (id) copyWithZone: (NSZone *)zone
{
  NSSegmentedCell *c = (NSSegmentedCell *)[super copyWithZone: zone];
  
  if (c)
    {
      // FIXME: Need a deep copy here
      c->_items = [_items copyWithZone: zone];
    }
  
  return c;
}

- (void) dealloc
{
  TEST_RELEASE(_items);
  [super dealloc];
}

// Specifying number of segments...
- (void) setSegmentCount: (NSInteger)count
{
  NSInteger size;

  if ((count < 0) || (count > 2048))
    {
      [NSException raise: NSRangeException
                   format: @"Illegal segment count."];
    }
  
  size = [_items count];
  if (count < size)
    {
      NSInteger i;

      for (i = count; i < size; i++)
        {
          [self _removeToolTipOfSegment: [_items objectAtIndex: i]];
        }
      [_items removeObjectsInRange: NSMakeRange(count, size - count)];
    }
  _segmentCellFlags._recalcToolTips = 1;
  
  while (count-- > size)
    {
      NSSegmentItem *item = [[NSSegmentItem alloc] init];
      [_items addObject: item];
      RELEASE(item);
    }
}

- (NSInteger) segmentCount
{
  return [_items count];
}

// Specifying selected segment...
- (void) setSelectedSegment: (NSInteger)segment
{
  [self setSelected: YES forSegment: segment];
}

- (void) setSelected: (BOOL)flag forSegment: (NSInteger)seg
{
  NSSegmentItem *segment = [_items objectAtIndex: seg];
  NSSegmentItem *previous = nil;

  if (_selected_segment != -1)
    {
      previous = [_items objectAtIndex: _selected_segment];
      if(_segmentCellFlags._tracking_mode == NSSegmentSwitchTrackingSelectOne)
	{
	  [previous setSelected: NO];
	}
    }

  if ([segment isEnabled])
    {
      [segment setSelected: flag];
      if (flag)
        {
          _selected_segment = seg;
        }
      else if (seg == _selected_segment)
        {
          _selected_segment = -1;
        }
    }
}

- (NSInteger) selectedSegment
{
  return _selected_segment;
}

- (void) selectSegmentWithTag: (NSInteger)tag
{
  NSEnumerator *en = [_items objectEnumerator];
  id o = nil;
  NSInteger segment = 0;

  while ((o = [en nextObject]) != nil)
    {
      if([o tag] == tag)
        {
          break;
        }
      segment++;
    }
  
  [self setSelected: YES forSegment: segment];
}

- (void) makeNextSegmentKey
{
  NSInteger next;

  if (_selected_segment < [_items count])
    {
      next = _selected_segment + 1;
    }
  else
    {
      next = 0;
    }
  [self setSelected: NO forSegment: _selected_segment];
  [self setSelected: YES forSegment: next];
}

- (void) makePreviousSegmentKey
{
  NSInteger prev;

  if (_selected_segment > 0)
    {
      prev = _selected_segment - 1;
    }
  else
    {
      prev = 0;
    }
  [self setSelected: NO forSegment: _selected_segment];
  [self setSelected: YES forSegment: prev];
}


// Specify tracking mode...
- (void) setTrackingMode: (NSSegmentSwitchTracking)mode
{
  _segmentCellFlags._tracking_mode = mode;
}

- (NSSegmentSwitchTracking) trackingMode
{
  return _segmentCellFlags._tracking_mode;
}


// Working with individual segments...
/* As on macOS, a segment that doesn't exist is ignored by the setters, and
 * the getters return nothing for it. */
- (id) _itemForSegment: (NSInteger)seg
{
  if (seg >= 0 && seg < (NSInteger)[_items count])
    {
      return [_items objectAtIndex: seg];
    }
  return nil;
}

- (void) setWidth: (CGFloat)width forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  [segment setWidth: width];
}

- (CGFloat) widthForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment width];
}

- (void) setImage: (NSImage *)image forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  [segment setImage: image];
}

- (NSImage *) imageForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment image];
}

/* As on macOS, a segment that doesn't exist is ignored, and its scaling
 * is NSImageScaleNone. */
- (void) setImageScaling: (NSImageScaling)scaling forSegment: (NSInteger)seg
{
  if (seg >= 0 && seg < (NSInteger)[_items count])
    {
      [[_items objectAtIndex: seg] setImageScaling: scaling];
      if ([self controlView] != nil)
        {
          [[self controlView] setNeedsDisplay: YES];
        }
    }
}

- (NSImageScaling) imageScalingForSegment: (NSInteger)seg
{
  if (seg >= 0 && seg < (NSInteger)[_items count])
    {
      return [[_items objectAtIndex: seg] imageScaling];
    }
  return NSImageScaleNone;
}

- (void) setLabel: (NSString *)label forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  [segment setLabel: label];
}

- (NSString *) labelForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment label];
}

- (BOOL) isSelectedForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment isSelected];
}

- (void) setEnabled: (BOOL)flag forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment setEnabled: flag];
}

- (BOOL) isEnabledForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment isEnabled];
}

- (void) setMenu: (NSMenu *)menu forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment setMenu: menu];
}

- (NSMenu *) menuForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment menu];
}

- (void) setToolTip: (NSString *) toolTip forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];

  [segment setToolTip: toolTip];
  /* The tooltip rectangles are made when the segments are laid out,
   * in -drawInteriorWithFrame:inView:.
   */
  _segmentCellFlags._recalcToolTips = 1;
  [[self controlView] setNeedsDisplay: YES];
}

- (NSString *) toolTipForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment toolTip];
}

- (void) setTag: (NSInteger)tag forSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment setTag: tag];
}

- (NSInteger) tagForSegment: (NSInteger)seg
{
  id segment = [self _itemForSegment: seg];
  return [segment tag];
}

// Drawing custom content
/* The size an image of size is drawn at in a segment of size available,
 * for the image scaling scaling.
 */
static NSSize
scaledImageSize(NSSize size, NSSize available, NSImageScaling scaling)
{
  CGFloat	factor;

  if (size.width <= 0.0 || size.height <= 0.0)
    {
      return size;
    }
  switch (scaling)
    {
      case NSImageScaleAxesIndependently:
	return available;
      case NSImageScaleProportionallyDown:
	if (size.width <= available.width && size.height <= available.height)
	  {
	    return size;
	  }
	/* Fall through to scale it down. */
      case NSImageScaleProportionallyUpOrDown:
	factor = MIN(available.width / size.width,
	  available.height / size.height);
	return NSMakeSize(size.width * factor, size.height * factor);
      default:
	return size;
    }
}

- (void) drawSegment: (NSInteger)seg 
             inFrame: (NSRect)frame 
            withView: (NSView *)view
{
  id segment = [_items objectAtIndex: seg];
  NSString *label = [self labelForSegment: seg];
  NSImage *segmentImage = [self imageForSegment: seg];
  GSThemeControlState state = GSThemeNormalState;
  BOOL roundedLeft = NO;
  BOOL roundedRight = NO;

  [segment setFrame: frame];

  if ([segment isSelected])
    {
      state = GSThemeSelectedState;
    }

  if (seg == 0)
    {
      roundedLeft = YES;
    }

  if (seg == ([_items count] - 1))
    {
      roundedRight = YES;
    }

   [[GSTheme theme] drawSegmentedControlSegment: self
                                      withFrame: frame
                                         inView: [self controlView]
                                          style: [self segmentStyle]
                                          state: state
                                    roundedLeft: roundedLeft
                                   roundedRight: roundedRight];
   if (label)
     {
       NSDictionary	*attrs;
       NSSize		textSize;
       NSRect		textFrame;
       CGFloat		x_offset;

       attrs = [self _nonAutoreleasedTypingAttributes];
       textSize = [label sizeWithAttributes: attrs];
       RELEASE(attrs);
       textFrame = frame;
       x_offset = (frame.size.width - textSize.width) / 2;
       textFrame.origin.x += x_offset;
       textFrame.size.width -= x_offset;
       [self _drawText: label inFrame: textFrame];
     }

  if (segmentImage)
    {
      NSSize size = scaledImageSize([segmentImage size], frame.size,
        [segment imageScaling]);
      NSPoint position;
      NSRect destinationRect;
 
      position.x = MAX(NSMidX(frame) - (size.width/2.), 0.);
      position.y = MAX(NSMidY(frame) - (size.height/2.), 0.);
      destinationRect = NSMakeRect(position.x, position.y, size.width, size.height);

      if (nil != view)
        {
          destinationRect = [view centerScanRect: destinationRect];
        }

      if ([segmentImage isTemplate])
	{
	  if ([self isEnabledForSegment: seg])
	    {
	      [[NSColor controlTextColor] set];
	    }
	  else
	    {
	      [[NSColor disabledControlTextColor] set];
	    }
	}

      [segmentImage drawInRect: destinationRect
                      fromRect: NSZeroRect
                     operation: NSCompositeSourceOver
                      fraction: 1.0];
    }
}

- (void) _removeToolTipOfSegment: (NSSegmentItem *)segment
{
  if ([segment toolTipTag] > 0)
    {
      [[self controlView] removeToolTip: [segment toolTipTag]];
      [segment setToolTipTag: 0];
    }
}

/* Puts the segment's tooltip on the segment's frame in controlView.
 * Returns NO if it couldn't, because a tooltip is being shown.
 */
- (BOOL) _updateToolTipOfSegment: (NSSegmentItem *)segment
                          inView: (NSView *)controlView
{
  NSString *toolTip = [segment toolTip];

  [self _removeToolTipOfSegment: segment];
  if (controlView == nil || [toolTip length] == 0)
    {
      return YES;
    }
  [segment setToolTipTag: [controlView addToolTipRect: [segment frame]
                                                owner: toolTip
                                             userData: NULL]];
  if ([segment toolTipTag] <= 0)
    {
      [segment setToolTipTag: 0];
      return NO;
    }
  return YES;
}

- (void) drawInteriorWithFrame: (NSRect)cellFrame 
                        inView: (NSView*)controlView
{
  NSInteger i;
  NSUInteger count = [_items count];
  NSRect frame = cellFrame;
  NSRect controlFrame = [controlView frame];
  BOOL recalcToolTips = _segmentCellFlags._recalcToolTips;
  BOOL toolTipsDone = YES;

  for (i = 0; i < count;i++)
    {
      NSSegmentItem *segment = [_items objectAtIndex: i];

      frame.size.width = [segment width];
      if(frame.size.width == 0.0)
	{
	  frame.size.width = (controlFrame.size.width - frame.origin.x) / (count - i); 
	}

      if (recalcToolTips || !NSEqualRects(frame, [segment frame]))
        {
          [segment setFrame: frame];
          if (![self _updateToolTipOfSegment: segment inView: controlView])
            {
              toolTipsDone = NO;
            }
        }

      [self drawSegment: i inFrame: frame withView: controlView];
      frame.origin.x += frame.size.width;
      if (frame.origin.x >= cellFrame.size.width)
        break;
    }

  // Segments that don't fit get no tooltip.
  for (i++; i < count; i++)
    {
      [self _removeToolTipOfSegment: [_items objectAtIndex: i]];
    }
  _segmentCellFlags._recalcToolTips = toolTipsDone ? 0 : 1;
}

- (NSSize) cellSize
{
  NSDictionary *attributes = [self _nonAutoreleasedTypingAttributes];
  NSUInteger i, count = [_items count];
  const CGFloat hPadding = 6.0;
  const CGFloat vPadding = 4.0;
  const CGFloat imageTextGap = 3.0;
  NSSize size = NSMakeSize(0.0, 0.0);

  for (i = 0; i < count; i++)
    {
      NSSegmentItem *segment = [_items objectAtIndex: i];
      NSString *label = [segment label];
      NSImage *image = [segment image];
      CGFloat content = 0.0;
      CGFloat height = 0.0;
      CGFloat width;

      if (image != nil)
        {
          NSSize imageSize = [image size];

          content += imageSize.width;
          height = MAX(height, imageSize.height);
        }
      if (label != nil && [label length] > 0)
        {
          NSSize textSize = [label sizeWithAttributes: attributes];

          if (image != nil)
            content += imageTextGap;
          content += textSize.width;
          height = MAX(height, textSize.height);
        }

      width = [segment width];
      if (width <= 0.0)
        width = content + 2.0 * hPadding;
      size.width += width;
      size.height = MAX(size.height, height);
    }

  size.height += 2.0 * vPadding;
  RELEASE(attributes);
  return size;
}

// Setting the style of the segments
- (void) setSegmentStyle: (NSSegmentStyle)style
{
  _segmentCellFlags._style = style;
}

- (NSSegmentStyle) segmentStyle
{
  return _segmentCellFlags._style;
}

- (void) encodeWithCoder: (NSCoder*)aCoder
{
  [super encodeWithCoder: aCoder];

  if ([aCoder allowsKeyedCoding])
    {
      [aCoder encodeObject: _items forKey: @"NSSegmentImages"];
      if (_selected_segment != -1)
        [aCoder encodeInt: _selected_segment forKey: @"NSSelectedSegment"];
      [aCoder encodeInt: _segmentCellFlags._style forKey: @"NSSegmentStyle"];
    }
  else
    {
      int style;
      [aCoder encodeObject: _items];
      [aCoder encodeValueOfObjCType: @encode(NSInteger) at: &_selected_segment];
      style = _segmentCellFlags._style;
      [aCoder encodeValueOfObjCType: @encode(int) at: &style];
    }
}

- (id) initWithCoder: (NSCoder*)aDecoder
{
  self = [super initWithCoder: aDecoder];
  if (!self)
    return nil;

  if ([aDecoder allowsKeyedCoding])
    {
      NSUInteger i;

      _selected_segment = -1;
      _segmentCellFlags._tracking_mode = NSSegmentSwitchTrackingSelectOne;
      if ([aDecoder containsValueForKey: @"NSSegmentImages"])
        ASSIGN(_items, [aDecoder decodeObjectForKey: @"NSSegmentImages"]);
      else
	_items = [[NSMutableArray alloc] initWithCapacity: 2];

      for (i = 0; i < [_items count]; i++)
	{
	  if ([self isSelectedForSegment: i])
	    _selected_segment = i;
	}

      if ([aDecoder containsValueForKey: @"NSSelectedSegment"])
        {
          _selected_segment = [aDecoder decodeIntForKey: @"NSSelectedSegment"];
          if (_selected_segment != -1)
            [self setSelectedSegment: _selected_segment];
        }

      _segmentCellFlags._style = [aDecoder decodeIntForKey: @"NSSegmentStyle"];
    }
  else
    {
      int style;

      _segmentCellFlags._tracking_mode = NSSegmentSwitchTrackingSelectOne;
      ASSIGN(_items,[aDecoder decodeObject]);
      [aDecoder decodeValueOfObjCType: @encode(NSInteger) at: &_selected_segment];
      if (_selected_segment != -1)
	[self setSelectedSegment: _selected_segment];
      [aDecoder decodeValueOfObjCType: @encode(int) at: &style];
      _segmentCellFlags._style = style;
    }
  return self;
}

- (BOOL) startTrackingAt: (NSPoint)startPoint inView: (NSView*)controlView
{
  return YES;
}

- (BOOL) continueTracking: (NSPoint)lastPoint
                       at: (NSPoint)currentPoint
                   inView: (NSView*)controlView
{
  return YES;
}

- (void) stopTracking: (NSPoint)lastPoint
		   at: (NSPoint)stopPoint
	       inView: (NSView*)controlView
	    mouseIsUp: (BOOL)flag
{
  NSInteger count = [self segmentCount];
  NSInteger i = 0;

  [super stopTracking: lastPoint
	 at: stopPoint
	 inView: controlView
	 mouseIsUp: (BOOL)flag];

  for (i = 0; i < count; i++)
    {
      id segment = [_items objectAtIndex: i];
      NSRect frame = [segment frame];
      if(NSPointInRect(lastPoint,frame))
	{
	  if (_segmentCellFlags._tracking_mode == NSSegmentSwitchTrackingSelectAny)
	    [self setSelected: ![self isSelectedForSegment: i] forSegment: i];
	  else
	    [self setSelectedSegment: i];
	  break;
	}
    }
}
@end
