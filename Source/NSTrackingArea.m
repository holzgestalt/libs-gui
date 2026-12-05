/* 
   NSTrackingArea.h

   Track mouse movements in and out of a rectangle on screen.

   Copyright (C) 2013 Free Software Foundation, Inc.

   Written by: Gregory Casamento <greg.casamento@gmail.com>
   Date: September 2013
   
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

#import <Foundation/NSDictionary.h>
#import "AppKit/NSTrackingArea.h"
#import "GNUstepGUI/GSTrackingRect.h"
#import "AppKit/NSApplication.h"
#import "AppKit/NSEvent.h"
#import "AppKit/NSWindow.h"
#import "NSViewPrivate.h"

@implementation NSTrackingArea 

- (id)initWithRect: (NSRect)rect
           options: (NSTrackingAreaOptions)options
             owner: (id)owner
          userInfo: (NSDictionary *)userInfo
{
  if ((self = [super init]) != nil)
    {
	BOOL flag = (BOOL)(options & NSTrackingAssumeInside);

	_userInfo = RETAIN(userInfo);
	_options = options;
	_trackingRect = [[GSTrackingRect alloc] initWithRect:rect
							 tag:0
						       owner:owner
						    userData:(void *)userInfo
						      inside:flag];
    }
  return self;
}

- (void) dealloc
{
  [_userInfo release];
  [_trackingRect release];
  [super dealloc];
}

- (NSTrackingAreaOptions) options
{
  return _options;
}

- (id) owner
{
  return [_trackingRect owner];
}

- (NSRect) rect
{
  return [_trackingRect rectangle];
}

- (NSDictionary *) userInfo
{
  return _userInfo;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  // [super encodeWithCoder:coder];
}

- (id) initWithCoder: (NSCoder *)coder
{
  //[super initWithCoder:coder];
  return self;
}

- (id) copyWithZone: (NSZone *)zone
{
  NSRect rect = [self rect];
  NSTrackingAreaOptions options = [self options];
  id owner = [self owner];
  id info = [self userInfo];
  NSTrackingArea *newArea = [[NSTrackingArea allocWithZone:zone]
				  initWithRect: rect
				       options: options
					 owner: owner
				      userInfo: info];

  return newArea;
}

@end

@implementation NSTrackingArea (GSPrivate)

- (BOOL) _isActiveInView: (NSView *)view
{
  NSWindow *window = [view window];

  if (_options & NSTrackingActiveAlways)
    {
      return YES;
    }
  if (_options & NSTrackingActiveInActiveApp)
    {
      return [NSApp isActive];
    }
  if (_options & NSTrackingActiveInKeyWindow)
    {
      return [window isKeyWindow];
    }
  if (_options & NSTrackingActiveWhenFirstResponder)
    {
      return [window isKeyWindow] && [window firstResponder] == view;
    }
  return NO;
}

- (BOOL) _containsPoint: (NSPoint)windowPoint inView: (NSView *)view
{
  NSRect rect = [view visibleRect];

  if (!(_options & NSTrackingInVisibleRect))
    {
      rect = NSIntersectionRect(rect, [self rect]);
    }
  return NSMouseInRect([view convertPoint: windowPoint fromView: nil], rect,
		       [view isFlipped]);
}

- (void) _startInView: (NSView *)view
{
  NSWindow *window = [view window];

  /* The first event is an exit if the mouse is already inside.  That is
   * where it was at the last event: the area may be added for the current
   * one, which can still enter it. */
  _trackingRect->flags.inside = (_options & NSTrackingAssumeInside)
    || (window != nil && [self _isActiveInView: view]
      && [self _containsPoint: window->_lastPoint inView: view]);
}

- (void) _sendType: (NSEventType)type forEvent: (NSEvent *)event
	  selector: (SEL)selector
{
  id owner = [self owner];

  if ([owner respondsToSelector: selector])
    {
      [owner performSelector: selector withObject:
	[NSEvent enterExitEventWithType: type
			       location: [event locationInWindow]
			  modifierFlags: [event modifierFlags]
			      timestamp: [event timestamp]
			   windowNumber: [event windowNumber]
				context: NULL
			    eventNumber: 0
			 trackingNumber: 0
			       userData: (void *)_userInfo]];
    }
}

- (void) _trackEvent: (NSEvent *)event inView: (NSView *)view
{
  NSEventType type = [event type];
  BOOL	      inside;

  if ((type == NSLeftMouseDragged || type == NSRightMouseDragged
    || type == NSOtherMouseDragged)
    && !(_options & NSTrackingEnabledDuringMouseDrag))
    {
      return;
    }

  /* The other events say that the mouse left the window. */
  inside = type != NSAppKitDefined && [self _isActiveInView: view]
    && [self _containsPoint: [event locationInWindow] inView: view];

  if (inside != _trackingRect->flags.inside)
    {
      _trackingRect->flags.inside = inside;
      if (_options & NSTrackingMouseEnteredAndExited)
	{
	  [self _sendType: inside ? NSMouseEntered : NSMouseExited
		 forEvent: event
		 selector: inside ? @selector(mouseEntered:)
		   : @selector(mouseExited:)];
	}
      if (inside && (_options & NSTrackingCursorUpdate))
	{
	  [self _sendType: NSCursorUpdate
		 forEvent: event
		 selector: @selector(cursorUpdate:)];
	}
    }

  if (inside && type == NSMouseMoved && (_options & NSTrackingMouseMoved))
    {
      id       owner = [self owner];
      NSWindow *window = [view window];

      /* A window that accepts these events already sent it to the view under
       * the mouse. */
      if ([owner respondsToSelector: @selector(mouseMoved:)]
	&& !([window acceptsMouseMovedEvents]
	  && [[[window contentView] superview]
	       hitTest: [event locationInWindow]] == owner))
	{
	  [owner mouseMoved: event];
	}
    }
}

@end
