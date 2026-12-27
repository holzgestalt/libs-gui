/* NSSegmentedControl.h
 *
 * Copyright (C) 2007 Free Software Foundation, Inc.
 *
 * Author:	Gregory John Casamento <greg_casamento@yahoo.com>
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

#ifndef _GNUstep_H_NSSegmentedControl
#define _GNUstep_H_NSSegmentedControl

#import <AppKit/NSControl.h>
#import <AppKit/NSCell.h>

#if OS_API_VERSION(GS_API_MACOSX, GS_API_LATEST)
typedef enum _NSSegmentStyle {
  NSSegmentStyleAutomatic = 0,
  NSSegmentStyleRounded = 1,
  NSSegmentStyleTexturedRounded = 2,
  NSSegmentStyleRoundRect = 3,
  NSSegmentStyleTexturedSquare = 4,
  NSSegmentStyleCapsule = 5,
  NSSegmentStyleSmallSquare = 6,
  NSSegmentStyleSeparated = 8
} NSSegmentStyle;
#endif

// tracking types...
typedef enum {
  NSSegmentSwitchTrackingSelectOne = 0,
  NSSegmentSwitchTrackingSelectAny = 1,
  NSSegmentSwitchTrackingMomentary = 2
} NSSegmentSwitchTracking;

APPKIT_EXPORT_CLASS
@interface NSSegmentedControl : NSControl

#if OS_API_VERSION(MAC_OS_X_VERSION_10_12, GS_API_LATEST)
// Creating Segmented Controls
+ (instancetype) segmentedControlWithLabels: (NSArray *)labels
                               trackingMode: (NSSegmentSwitchTracking)trackingMode
                                     target: (id)target
                                     action: (SEL)action;
+ (instancetype) segmentedControlWithImages: (NSArray *)images
                               trackingMode: (NSSegmentSwitchTracking)trackingMode
                                     target: (id)target
                                     action: (SEL)action;
#endif

// Specifying number of segments...
- (void) setSegmentCount: (NSInteger)count;
- (NSInteger) segmentCount; 

// Specifying selected segment...
- (void) setSelectedSegment: (NSInteger)segment;
- (NSInteger) selectedSegment;
#if OS_API_VERSION(MAC_OS_X_VERSION_10_12, GS_API_LATEST)
/** Returns the selected segment, or -1 if none is selected. */
- (NSInteger) indexOfSelectedItem;
#endif
- (void) selectSegmentWithTag: (NSInteger)tag;

// Specifying tracking mode...
- (void) setTrackingMode: (NSSegmentSwitchTracking)mode;
- (NSSegmentSwitchTracking) trackingMode;

// Working with individual segments...
- (void) setWidth: (CGFloat)width forSegment: (NSInteger)segment;
- (CGFloat) widthForSegment: (NSInteger)segment;
- (void) setImage: (NSImage *)image forSegment: (NSInteger)segment;
- (NSImage *) imageForSegment: (NSInteger)segment;
#if OS_API_VERSION(MAC_OS_X_VERSION_10_5, GS_API_LATEST)
/** Sets how the segment's image is scaled to fit it.  The default is
 * NSImageScaleNone; a segment that doesn't exist is ignored. */
- (void) setImageScaling: (NSImageScaling)scaling
	      forSegment: (NSInteger)segment;
/** Returns how the segment's image is scaled to fit it. */
- (NSImageScaling) imageScalingForSegment: (NSInteger)segment;
#endif
- (void) setLabel: (NSString *)label forSegment: (NSInteger)segment;
- (NSString *) labelForSegment: (NSInteger)segment;
- (void) setMenu: (NSMenu *)menu forSegment: (NSInteger)segment;
- (NSMenu *) menuForSegment: (NSInteger)segment;
- (void) setSelected: (BOOL)flag forSegment: (NSInteger)segment;
- (BOOL) isSelectedForSegment: (NSInteger)segment;
- (void) setEnabled: (BOOL)flag forSegment: (NSInteger)segment;
- (BOOL) isEnabledForSegment: (NSInteger)segment;
#if OS_API_VERSION(MAC_OS_X_VERSION_10_5, GS_API_LATEST)
- (void) setToolTip: (NSString *)toolTip forSegment: (NSInteger)segment;
- (NSString *) toolTipForSegment: (NSInteger)segment;
#endif
#if OS_API_VERSION(MAC_OS_X_VERSION_10_13, GS_API_LATEST)
- (void) setTag: (NSInteger)tag forSegment: (NSInteger)segment;
- (NSInteger) tagForSegment: (NSInteger)segment;
#endif

// Setting the style of the segments
#if OS_API_VERSION(GS_API_MACOSX, GS_API_LATEST)
- (void)setSegmentStyle:(NSSegmentStyle)style;
- (NSSegmentStyle)segmentStyle;
#endif

@end
#endif
