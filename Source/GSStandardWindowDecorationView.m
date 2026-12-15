/** <title>GSStandardWindowDecorationView</title>

   Copyright (C) 2004 Free Software Foundation, Inc.

   Author: Alexander Malmberg <alexander@malmberg.org>
   Date: 2004-03-24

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

#import <Foundation/NSException.h>
#import <Foundation/NSNotification.h>

#import "AppKit/NSApplication.h"
#import "AppKit/NSAttributedString.h"
#import "AppKit/NSButton.h"
#import "AppKit/NSColor.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSFont.h"
#import "AppKit/NSGraphics.h"
#import "AppKit/NSImage.h"
#import "AppKit/NSParagraphStyle.h"
#import "AppKit/NSScreen.h"
#import "AppKit/NSStringDrawing.h"
#import "AppKit/NSWindow.h"
#import "AppKit/PSOperators.h"
#import "GNUstepGUI/GSDisplayServer.h"
#import "GNUstepGUI/GSTheme.h"

#import "NSWindowPrivate.h"

@interface GSStandardWindowDecorationView (GSTheme)
- (void) _themeDidActivate: (NSNotification*)notification;
@end

@interface GSStandardWindowDecorationView ()
- (BOOL) _usesTransparentTitleBar;
- (void) _drawTitleBarInRect: (NSRect)rect;
@end

@interface GSTitleBarOverlay : NSView
@end

@implementation GSTitleBarOverlay

- (NSView *) hitTest: (NSPoint)point
{
  GSStandardWindowDecorationView *decoration = (id)[self superview];

  return [decoration _usesTransparentTitleBar] ? nil : [super hitTest: point];
}

- (void) drawRect: (NSRect)rect
{
  GSStandardWindowDecorationView *decoration = (id)[self superview];

  [decoration _drawTitleBarInRect: rect];
}

@end

static BOOL
GSCanDrawFullSizeContentView(void)
{
  return [[GSTheme theme] supportsFullSizeContentView]
    && ![GSCurrentServer() handlesWindowDecorations];
}

static BOOL
GSUsesFullSizeContentView(NSUInteger style)
{
  NSUInteger fullSizeTitled = NSTitledWindowMask | NSFullSizeContentViewWindowMask;

  return (style & fullSizeTitled) == fullSizeTitled && GSCanDrawFullSizeContentView();
}

@implementation GSStandardWindowDecorationView

+ (void) offsets: (float *)l : (float *)r : (float *)t : (float *)b
    forStyleMask: (NSUInteger)style
{
  GSTheme *theme = [GSTheme theme];

  if (style
    & (NSTitledWindowMask | NSClosableWindowMask
      | NSMiniaturizableWindowMask | NSResizableWindowMask))
    {
      *l = *r = *t = *b = 1.0;
    }
  else
    {
      *l = *r = *t = *b = 0.0;
    }

  if (GSUsesFullSizeContentView(style))
    {
      *t = 0.0;
    }
  else if (style
    & (NSTitledWindowMask | NSClosableWindowMask | NSMiniaturizableWindowMask))
    {
      *t = [[NSScreen mainScreen] userSpaceScaleFactor] * [theme titlebarHeight];
    }
  if (style & NSResizableWindowMask)
    {
      *b = [theme resizebarHeight];
    }
}

+ (CGFloat) minFrameWidthWithTitle: (NSString *)aTitle
		       styleMask: (NSUInteger)aStyle
{
  float l, r, t, b, width;

  [self offsets: &l : &r : &t : &b forStyleMask: aStyle];

  width = l + r;

  if (aStyle & NSTitledWindowMask)
    {
      width += [aTitle sizeWithAttributes: nil].width;
    }
  return width;
}

- (NSUInteger) _layoutStyleMask
{
  return [window styleMask] & ~NSFullSizeContentViewWindowMask;
}

- (NSRect) _contentViewFrameForLayoutRect: (NSRect)rect
{
  if (titleBarOverlay != nil)
    {
      rect.size.height = NSMaxY([self bounds]) - NSMinY(rect);
    }
  return rect;
}

- (NSRect) _contentLayoutRect
{
  if (titleBarOverlay != nil && [[window contentView] superview] == self)
    {
      NSRect frame = [window frame];
      NSRect rect;

      frame.origin = NSZeroPoint;
      rect = [super contentRectForFrameRect: frame
                                  styleMask: [self _layoutStyleMask]];
      return [self convertRect: rect toView: nil];
    }
  return [super _contentLayoutRect];
}

- (NSRect) contentRectForFrameRect: (NSRect)rect styleMask: (NSUInteger)style
{
  if (GSUsesFullSizeContentView(style))
    {
      return [[self class] contentRectForFrameRect: rect styleMask: style];
    }
  return [super contentRectForFrameRect: rect styleMask: style];
}

- (NSRect) frameRectForContentRect: (NSRect)rect styleMask: (NSUInteger)style
{
  if (GSUsesFullSizeContentView(style))
    {
      return [[self class] frameRectForContentRect: rect styleMask: style];
    }
  return [super frameRectForContentRect: rect styleMask: style];
}

- (void) updateRects
{
  GSTheme *theme = [GSTheme theme];

  if (hasTitleBar)
    {
      CGFloat titleHeight = [theme titlebarHeight];

      titleBarRect = NSMakeRect(0.0, [self bounds].size.height - titleHeight,
	[self bounds].size.width, titleHeight);
      [titleBarOverlay setFrame: titleBarRect];
      [titleBarOverlay setBoundsOrigin: titleBarRect.origin];
    }
  if (hasResizeBar)
    {
      resizeBarRect = NSMakeRect(0.0, 0.0, [self bounds].size.width, [theme resizebarHeight]);
    }
  if (hasCloseButton)
    {
      NSRect closeButtonFrame = [[GSTheme theme] closeButtonFrameForBounds: [self bounds]];
      [closeButton setFrame: closeButtonFrame];
    }
  else
    {
        closeButtonRect = NSZeroRect;
    }

  if (hasMiniaturizeButton)
    {
      NSRect miniaturizeButtonFrame = [[GSTheme theme] miniaturizeButtonFrameForBounds: [self bounds]];
      [miniaturizeButton setFrame: miniaturizeButtonFrame];
    }
  else
    {
        miniaturizeButtonRect = NSZeroRect;
    }

}

- (id) initWithFrame: (NSRect)frame
	      window: (NSWindow *)w
{
  NSUInteger styleMask;

  self = [super initWithFrame: frame window: w];
  if (!self) return nil;

  styleMask = [w styleMask];
  if (GSUsesFullSizeContentView(styleMask))
    {
      titleBarOverlay = [[GSTitleBarOverlay alloc] initWithFrame: NSZeroRect];
      [self addSubview: titleBarOverlay];
      RELEASE(titleBarOverlay);
    }
  if (styleMask
    & (NSTitledWindowMask | NSClosableWindowMask | NSMiniaturizableWindowMask))
    {
      hasTitleBar = YES;
    }
  if (styleMask & NSTitledWindowMask)
    {
      isTitled = YES;
    }
  if (styleMask & NSClosableWindowMask)
    {
      hasCloseButton = YES;

      closeButton = [NSWindow standardWindowButton: NSWindowCloseButton 
                              forStyleMask: styleMask];
      [closeButton setTarget: window];
      [self addSubview: closeButton];
    }
  if (styleMask & NSMiniaturizableWindowMask)
    {
      hasMiniaturizeButton = YES;

      miniaturizeButton = [NSWindow standardWindowButton: NSWindowMiniaturizeButton 
                              forStyleMask: styleMask];
      [miniaturizeButton setTarget: window];
      [self addSubview: miniaturizeButton];
    }
  if (styleMask & NSResizableWindowMask)
    {
      hasResizeBar = YES;
    }
  [self updateRects];

  [[NSNotificationCenter defaultCenter]
    addObserver: self
    selector: @selector(_themeDidActivate:)
    name: GSThemeDidActivateNotification
    object: nil];
  return self;
}

- (void) dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver: self];
  [super dealloc];
}

- (NSString *) _windowTitleForDisplay
{
  return [window titleVisibility] == NSWindowTitleHidden ? @"" : [window title];
}

- (void) _drawWindowBorderInRect: (NSRect)rect
{
  [[GSTheme theme] drawWindowBorder: rect
                   withFrame: [self bounds]
                   forStyleMask: [window styleMask]
                   state: inputState
                   andTitle: [self _windowTitleForDisplay]];
}

- (BOOL) _usesTransparentTitleBar
{
  return hasTitleBar && [window titlebarAppearsTransparent]
    && GSCanDrawFullSizeContentView();
}

- (void) _drawTitleBarInRect: (NSRect)rect
{
  if ([self _usesTransparentTitleBar])
    {
      NSString *title = [self _windowTitleForDisplay];
      NSMutableParagraphStyle *paragraphStyle;
      NSDictionary *attributes;
      NSRect textRect;

      if (!isTitled || [title length] == 0)
        return;

      paragraphStyle = AUTORELEASE([[NSMutableParagraphStyle alloc] init]);
      [paragraphStyle setAlignment: NSCenterTextAlignment];
      [paragraphStyle setLineBreakMode: NSLineBreakByTruncatingTail];
      attributes = @{ NSFontAttributeName: [NSFont titleBarFontOfSize: 0],
        NSForegroundColorAttributeName: [NSColor windowFrameTextColor],
        NSParagraphStyleAttributeName: paragraphStyle };

      /* Leave room for the titlebar buttons and center the title. */
      CGFloat margin = 4.0;
      for (NSView *button in [self subviews])
        {
          if (button == closeButton || button == miniaturizeButton)
            {
              NSRect frame = [button frame];
              CGFloat inset = NSMidX(frame) < NSMidX(titleBarRect)
                ? NSMaxX(frame) : NSMaxX(titleBarRect) - NSMinX(frame);
              margin = MAX(margin, inset + 4.0);
            }
        }
      textRect = NSInsetRect(titleBarRect, margin, 0.0);
      if (NSWidth(textRect) > 0.0)
        {
          CGFloat height = [title sizeWithAttributes: attributes].height;
          textRect.origin.y = NSMidY(titleBarRect) - height / 2.0;
          textRect.size.height = height;
          [title drawInRect: textRect withAttributes: attributes];
        }
    }
  else
    {
      [self _drawWindowBorderInRect: rect];
    }
}

- (void) drawRect: (NSRect)rect
{
  BOOL transparentTitleBar = [self _usesTransparentTitleBar];

  if (titleBarOverlay != nil || transparentTitleBar)
    {
      NSRect borderRect = [self bounds];

      borderRect.size.height -= NSHeight(titleBarRect);
      borderRect = NSIntersectionRect(rect, borderRect);
      if (!NSIsEmptyRect(borderRect))
        {
          [NSGraphicsContext saveGraphicsState];
          NSRectClip(borderRect);
          [self _drawWindowBorderInRect: borderRect];
          [NSGraphicsContext restoreGraphicsState];
        }
    }
  else
    {
      [self _drawWindowBorderInRect: rect];
    }

  [super drawRect: rect];

  if (transparentTitleBar && titleBarOverlay == nil
      && NSIntersectsRect(rect, titleBarRect))
    {
      [[GSTheme theme] drawWindowBackground: titleBarRect view: self];
      [self _drawTitleBarInRect: rect];
    }
}

- (void) setTitle: (NSString *)newTitle
{
  if (isTitled)
    [self setNeedsDisplayInRect: titleBarRect];
  [super setTitle: newTitle];
}

- (void) setInputState: (int)state
{
  NSAssert(state >= 0 && state <= 2, @"Invalid state!");
  [super setInputState: state];
  if (hasTitleBar)
    [self setNeedsDisplayInRect: titleBarRect];
}

- (void) setDocumentEdited: (BOOL)flag
{
  if (flag)
    {
      [closeButton setImage: [NSImage imageNamed: @"common_CloseBroken"]];
      [closeButton setAlternateImage:
	[NSImage imageNamed: @"common_CloseBrokenH"]];
    }
  else
    {
      [closeButton setImage: [NSImage imageNamed: @"common_Close"]];
      [closeButton setAlternateImage:
	[NSImage imageNamed: @"common_CloseH"]];
    }
  [super setDocumentEdited: flag];
}

- (NSPoint) mouseLocationOnScreenOutsideOfEventStream
{
  int screen = [[window screen] screenNumber];
  return [GSServerForWindow(window) mouseLocationOnScreen: screen
						   window: NULL];
}

- (void) moveWindowStartingWithEvent: (NSEvent *)event
{
  NSUInteger mask = NSLeftMouseDraggedMask | NSLeftMouseUpMask;
  NSEvent *currentEvent = event;
  NSDate *distantPast = [NSDate distantPast];
  NSPoint delta, point;

  delta = [event locationInWindow];

  [window _captureMouse: nil];
  do
    {
      while (currentEvent && [currentEvent type] != NSLeftMouseUp)
	{
	  currentEvent = [_window nextEventMatchingMask: mask
			   untilDate: distantPast
			   inMode: NSEventTrackingRunLoopMode
			   dequeue: YES];
	}

      point = [self mouseLocationOnScreenOutsideOfEventStream];
      [window setFrameOrigin: NSMakePoint(point.x - delta.x,
					  point.y - delta.y)];

      if (currentEvent && [currentEvent type] == NSLeftMouseUp)
	break;

      currentEvent = [_window nextEventMatchingMask: mask
			untilDate: [NSDate distantFuture]
			inMode: NSEventTrackingRunLoopMode
			dequeue: YES];
    } while ([currentEvent type] != NSLeftMouseUp);
  [window _releaseMouse: nil];
}


static NSRect
calc_new_frame(NSRect frame, NSPoint point, NSPoint firstPoint,
  GSResizeEdgeMode mode, NSSize minSize, NSSize maxSize)
{
  NSRect newFrame = frame;
  newFrame.origin.y = point.y - firstPoint.y;
  newFrame.size.height = NSMaxY(frame) - newFrame.origin.y;
  if (newFrame.size.height < minSize.height)
    {
      newFrame.size.height = minSize.height;
      newFrame.origin.y = NSMaxY(frame) - newFrame.size.height;
    }

  if (mode == GSResizeEdgeBottomLeftMode)
    {
      newFrame.origin.x = point.x - firstPoint.x;
      newFrame.size.width = NSMaxX(frame) - newFrame.origin.x;

      if (newFrame.size.width < minSize.width)
	{
	  newFrame.size.width = minSize.width;
	  newFrame.origin.x = NSMaxX(frame) - newFrame.size.width;
	}
    }
  else if (mode == GSResizeEdgeBottomRightMode)
    {
      newFrame.size.width = point.x - frame.origin.x + frame.size.width
			    - firstPoint.x;

      if (newFrame.size.width < minSize.width)
	{
	  newFrame.size.width = minSize.width;
	  newFrame.origin.x = frame.origin.x;
	}
    }
  return newFrame;
}

- (void) resizeWindowStartingWithEvent: (NSEvent *)event
{
  NSUInteger mask = NSLeftMouseDraggedMask | NSLeftMouseUpMask | NSPeriodicMask;
  NSEvent *currentEvent = event;
  NSDate *distantPast = [NSDate distantPast];
  NSDate *distantFuture = [NSDate distantFuture];
  NSPoint firstPoint = [event locationInWindow];
  NSPoint point;
  NSRect newFrame, frame;
  NSSize minSize, maxSize;
  int num = 0;
  GSResizeEdgeMode mode = [self resizeModeForPoint: firstPoint];

  frame = [window frame];
  minSize = [window minSize];
  maxSize = [window maxSize];

  [window _captureMouse: nil];
  [NSEvent startPeriodicEventsAfterDelay: 0.1 withPeriod: 0.1];
  do
    {
      while (currentEvent && [currentEvent type] != NSLeftMouseUp)
	{
	  currentEvent = [_window nextEventMatchingMask: mask
			   untilDate: distantPast
			   inMode: NSEventTrackingRunLoopMode
			   dequeue: YES];
	}

      point = [self mouseLocationOnScreenOutsideOfEventStream];
      newFrame
	= calc_new_frame(frame, point, firstPoint, mode, minSize, maxSize);

      if (currentEvent && [currentEvent type] == NSLeftMouseUp)
	break;

      num++;
      if (num == 5)
	{
	  [window setFrame: newFrame  display: YES];
	  num = 0;
	}

      currentEvent = [_window nextEventMatchingMask: mask
			untilDate: distantFuture
			inMode: NSEventTrackingRunLoopMode
			dequeue: YES];
    } while ([currentEvent type] != NSLeftMouseUp);
  [NSEvent stopPeriodicEvents];
  [window _releaseMouse: nil];

  [window setFrame: newFrame  display: YES];
}

- (BOOL) acceptsFirstMouse: (NSEvent*)theEvent
{
  return YES;
}

- (BOOL) pointInContentRect:(NSPoint)point
{
    return NSPointInRect(point, contentRect);
}

- (BOOL) pointInTitleBarRect:(NSPoint)point
{
  return NSPointInRect(point, titleBarRect);
}

- (BOOL) pointInResizeBarRect:(NSPoint)point
{
    return NSPointInRect(point, resizeBarRect);
}

- (GSResizeEdgeMode) resizeModeForPoint:(NSPoint)point
{
  GSResizeEdgeMode mode;
  float resizebarNotchWidth = [[GSTheme theme] resizebarNotchWidth];

  if (resizeBarRect.size.width < resizebarNotchWidth * 2
      && point.x < resizeBarRect.size.width / 2)
    mode = GSResizeEdgeBottomLeftMode;
  else if (point.x > resizeBarRect.size.width - resizebarNotchWidth - 1)
    mode = GSResizeEdgeBottomRightMode;
  else if (point.x < resizebarNotchWidth - 1)
    mode = GSResizeEdgeBottomLeftMode;
  else
    mode = GSResizeEdgeBottomMode;

  return mode;
}


- (void) mouseDown: (NSEvent *)event
{
  NSPoint p = [self convertPoint: [event locationInWindow] fromView: nil];

  if ([self pointInContentRect:p])
    {
      [super mouseDown: event];
      return;
    }

  if ([self pointInTitleBarRect:p])
    {
      [self moveWindowStartingWithEvent: event];
      return;
    }

  if ([self pointInResizeBarRect:p])
    {
      [self resizeWindowStartingWithEvent: event];
      return;
    }

  [super mouseDown: event];
}

- (void) setFrame: (NSRect)frameRect
{
  [super setFrame: frameRect];
  [self updateRects];
}

@end

@implementation GSStandardWindowDecorationView (GSTheme)

- (void) _themeDidActivate: (NSNotification*)notification
{
  [self updateRects];
  [self setNeedsDisplay: YES];
}

@end
