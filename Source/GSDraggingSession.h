/* NSDraggingSession's methods for NSView.

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library; see NSDraggingSession.m
   for the license.
*/

#import "AppKit/NSDraggingSession.h"

@class NSEvent;

@interface NSDraggingSession (GSPrivate)
- (id) _initWithItems: (NSArray *)items
                 view: (NSView *)view
               source: (id)source;
/** Runs the drag. */
- (void) _beginWithEvent: (NSEvent *)event;
@end
