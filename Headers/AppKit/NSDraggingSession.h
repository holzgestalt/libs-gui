/* -*-objc-*-
   NSDraggingSession.h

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

#ifndef _GNUstep_H_NSDraggingSession
#define _GNUstep_H_NSDraggingSession
#import <AppKit/AppKitDefines.h>
#import <AppKit/NSDragging.h>

#if OS_API_VERSION(MAC_OS_X_VERSION_10_7, GS_API_LATEST)

@class NSArray, NSDictionary, NSImage, NSMutableArray, NSPasteboard, NSView;

typedef NS_ENUM(NSInteger, NSDraggingFormation)
{
  NSDraggingFormationDefault = 0,
  NSDraggingFormationNone,
  NSDraggingFormationPile,
  NSDraggingFormationList,
  NSDraggingFormationStack
};

/** A drag of NSDraggingItems from a view.  The session writes the items to
 * the drag pasteboard, shows their images and reports the drag to its
 * source, an NSDraggingSource.
 *
 * As with -[NSView dragImage:at:offset:event:pasteboard:source:slideBack:],
 * GNUstep runs the drag before -[NSView
 * beginDraggingSessionWithItems:event:source:] returns, so the source has
 * heard that the drag ended by the time it gets the session. */
APPKIT_EXPORT_CLASS
@interface NSDraggingSession : NSObject
{
@private
  NSArray *_items;
  id _source;
  NSView *_view;
  NSPasteboard *_pasteboard;
  NSDraggingFormation _formation;
  BOOL _animates;
  NSInteger _leaderIndex;
  NSPoint _location;
}

@property NSDraggingFormation draggingFormation;
@property BOOL animatesToStartingPositionsOnCancelOrFail;
@property NSInteger draggingLeaderIndex;
@property (readonly) NSPasteboard *draggingPasteboard;
@property (readonly) NSInteger draggingSequenceNumber;
/** Where the drag is, in screen coordinates. */
@property (readonly) NSPoint draggingLocation;

- (NSDraggingFormation) draggingFormation;
- (void) setDraggingFormation: (NSDraggingFormation)formation;
- (BOOL) animatesToStartingPositionsOnCancelOrFail;
- (void) setAnimatesToStartingPositionsOnCancelOrFail: (BOOL)flag;
- (NSInteger) draggingLeaderIndex;
- (void) setDraggingLeaderIndex: (NSInteger)index;
- (NSPasteboard *) draggingPasteboard;
- (NSInteger) draggingSequenceNumber;
- (NSPoint) draggingLocation;

/** Calls block with the session's items whose objects are of one of
 * classes, in the coordinates of view. */
- (void) enumerateDraggingItemsWithOptions: (NSDraggingItemEnumerationOptions)options
                                   forView: (NSView *)view
                                   classes: (NSArray *)classes
                             searchOptions: (NSDictionary *)searchOptions
                                usingBlock: (GSDraggingItemEnumerationBlock)block;
@end

#endif
#endif /* _GNUstep_H_NSDraggingSession */
