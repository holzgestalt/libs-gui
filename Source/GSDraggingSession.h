/* NSDraggingSession's methods for NSView.

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library; see NSDraggingSession.m
   for the license.
*/

#import "AppKit/NSDraggingSession.h"

@class NSEvent, NSImage;

@interface NSDraggingSession (GSPrivate)
- (id) _initWithItems: (NSArray *)items
                 view: (NSView *)view
               source: (id)source;
/** Writes the items to the drag pasteboard and runs the drag. */
- (void) _beginWithEvent: (NSEvent *)event;
/** Runs the drag of what the drag pasteboard has, showing image at origin
 * in the view. */
- (void) _dragImage: (NSImage *)image
                 at: (NSPoint)origin
              event: (NSEvent *)event;
@end
