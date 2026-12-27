/** <title>NSAccessibilityProtocols</title>

    <abstract>Protocol definitions for accessibility support in AppKit</abstract>

    This header defines the formal protocols that objects must implement to
    participate in the accessibility system. These protocols enable assistive
    technologies such as screen readers, voice control software, and other
    accessibility tools to interact with AppKit user interface elements.

    The accessibility protocols defined here provide:
    * Standard methods for exposing UI element properties and state
    * Actions that can be performed on accessible elements
    * Hierarchical navigation between accessibility elements
    * Text access and manipulation capabilities
    * Value and selection state reporting

    By implementing these protocols, custom views and controls can be made
    accessible to users with disabilities. The protocols follow the
    accessibility guidelines established by Apple's accessibility framework
    and provide compatibility with system accessibility services.

    Key protocols include element identification, action handling, value
    access, and hierarchical navigation support for complex UI structures.

    Copyright (C) 2020 Free Software Foundation, Inc.

    By: Gregory John Casamento
    Date: Sun Apr 19 09:56:39 EDT 2020

    This file is part of the GNUstep Library.

    This library is free software; you can redistribute it and/or
    modify it under the terms of the GNU Lesser General Public
    License as published by the Free Software Foundation; either
    version 2.1 of the License, or (at your option) any later version.

    This library is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
    Lesser General Public License for more details.

    You should have received a copy of the GNU Lesser General Public
    License along with this library; if not, write to the Free
    Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
    Boston, MA 02110 USA.
*/

#ifndef _NSAccessibilityProtocols_h_GNUSTEP_GUI_INCLUDE
#define _NSAccessibilityProtocols_h_GNUSTEP_GUI_INCLUDE

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSRange.h>
#import <AppKit/NSAccessibilityConstants.h>

@class NSArray;
@class NSAttributedString;
@class NSData;
@class NSString;
@class NSURL;

#if OS_API_VERSION(MAC_OS_X_VERSION_10_10, GS_API_LATEST)

#if	defined(__cplusplus)
extern "C" {
#endif

@protocol NSAccessibilityElement <NSObject>
- (NSRect)accessibilityFrame;
- (NSString *)accessibilityIdentifier;
- (id)accessibilityParent;
- (BOOL)isAccessibilityFocused;
@end

@protocol NSAccessibilityButton <NSAccessibilityElement>
- (NSString *)accessibilityLabel;
- (BOOL)accessibilityPerformPress;
@end

@protocol NSAccessibilitySwitch <NSAccessibilityButton>
- (BOOL) accessibilityPerformDecrement;
- (BOOL) accessibilityPerformIncrement;
- (NSString *) accessibilityValue;
@end

@protocol NSAccessibilityLoadingToken
@end

@protocol NSAccessibilityGroup <NSAccessibilityElement>
@end

@protocol NSAccessibilityRadioButton <NSAccessibilityButton>
@end

@protocol NSAccessibilityCheckBox <NSAccessibilityButton>
@end

@protocol NSAccessibilityStaticText <NSAccessibilityElement>
@end

@protocol NSAccessibilityNavigableStaticText <NSAccessibilityStaticText>
@end

@protocol NSAccessibilityProgressIndicator <NSAccessibilityGroup>
@end

@protocol NSAccessibilityStepper <NSAccessibilityElement>
@end

@protocol NSAccessibilitySlider <NSAccessibilityElement>
@end

@protocol NSAccessibilityImage <NSAccessibilityElement>
@end

@protocol NSAccessibilityContainsTransientUI <NSAccessibilityElement>
@end

@protocol NSAccessibilityRow;

@protocol NSAccessibilityTable <NSAccessibilityGroup>
@end

@protocol NSAccessibilityOutline <NSAccessibilityTable>
@end

@protocol NSAccessibilityList <NSAccessibilityTable>
@end

@protocol NSAccessibilityRow <NSAccessibilityGroup>
@end

@protocol NSAccessibilityLayoutArea <NSAccessibilityGroup>
@end

@protocol NSAccessibilityLayoutItem <NSAccessibilityGroup>
@end

@protocol NSAccessibilityElementLoading <NSObject>
@end

@protocol NSAccessibility <NSObject>
#if GS_PROTOCOLS_HAVE_OPTIONAL
@optional
#endif
/** Whether assistive applications see the receiver. */
@property (assign, getter=isAccessibilityElement) BOOL accessibilityElement;

@property (assign) NSRect accessibilityFrame;
@property (assign, getter=isAccessibilityFocused) BOOL accessibilityFocused;
@property (assign) NSPoint accessibilityActivationPoint;
@property (retain) id accessibilityTopLevelUIElement;
@property (retain) NSURL *accessibilityURL;
@property (retain) id accessibilityValue;
@property (copy) NSString *accessibilityValueDescription;
@property (copy) NSArray *accessibilityVisibleChildren;
@property (copy) NSAccessibilitySubrole accessibilitySubrole;
@property (copy) NSString *accessibilityTitle;
@property (retain) id accessibilityTitleUIElement;
@property (copy) NSArray *accessibilityNextContents;
@property (assign) NSAccessibilityOrientation accessibilityOrientation;
@property (retain) id accessibilityOverflowButton;
@property (retain) id accessibilityParent;
@property (copy) NSString *accessibilityPlaceholderValue;
@property (copy) NSArray *accessibilityPreviousContents;
@property (copy) NSAccessibilityRole accessibilityRole;
@property (copy) NSString *accessibilityRoleDescription;
@property (retain) id accessibilitySearchButton;
@property (retain) id accessibilitySearchMenu;
@property (assign, getter=isAccessibilitySelected) BOOL accessibilitySelected;
@property (copy) NSArray *accessibilitySelectedChildren;
@property (copy) NSArray *accessibilityServesAsTitleForUIElements;
@property (retain) id accessibilityShownMenu;
@property (retain) id accessibilityMinValue;
@property (retain) id accessibilityMaxValue;
@property (copy) NSArray *accessibilityLinkedUIElements;
@property (retain) id accessibilityWindow;
@property (copy) NSString *accessibilityIdentifier;
@property (copy) NSString *accessibilityHelp;
@property (copy) NSString *accessibilityFilename;
@property (assign, getter=isAccessibilityExpanded) BOOL accessibilityExpanded;
@property (assign, getter=isAccessibilityEdited) BOOL accessibilityEdited;
@property (assign, getter=isAccessibilityEnabled) BOOL accessibilityEnabled;
@property (copy) NSArray *accessibilityChildren;
@property (copy) NSArray *accessibilityChildrenInNavigationOrder;
@property (retain) id accessibilityClearButton;
@property (retain) id accessibilityCancelButton;
@property (assign, getter=isAccessibilityProtectedContent) BOOL accessibilityProtectedContent;
@property (copy) NSArray *accessibilityContents;
@property (copy) NSString *accessibilityLabel;
@property (assign, getter=isAccessibilityAlternateUIVisible) BOOL accessibilityAlternateUIVisible;
@property (copy) NSArray *accessibilitySharedFocusElements;
@property (assign, getter=isAccessibilityRequired) BOOL accessibilityRequired;
@property (copy) NSArray *accessibilityCustomRotors;
@property (copy) NSArray *accessibilityCustomActions;
@property (retain) id accessibilityApplicationFocusedUIElement;
@property (retain) id accessibilityMainWindow;
@property (assign, getter=isAccessibilityHidden) BOOL accessibilityHidden;
@property (assign, getter=isAccessibilityFrontmost) BOOL accessibilityFrontmost;
@property (retain) id accessibilityFocusedWindow;
@property (copy) NSArray *accessibilityWindows;
@property (retain) id accessibilityExtrasMenuBar;
@property (retain) id accessibilityMenuBar;
@property (copy) NSArray *accessibilityColumnTitles;
@property (assign, getter=isAccessibilityOrderedByRow) BOOL accessibilityOrderedByRow;
@property (assign) NSAccessibilityUnits accessibilityHorizontalUnits;
@property (assign) NSAccessibilityUnits accessibilityVerticalUnits;
@property (copy) NSString *accessibilityHorizontalUnitDescription;
@property (copy) NSString *accessibilityVerticalUnitDescription;
@property (copy) NSArray *accessibilityHandles;
@property (retain) id accessibilityWarningValue;
@property (retain) id accessibilityCriticalValue;
@property (assign, getter=isAccessibilityDisclosed) BOOL accessibilityDisclosed;
@property (retain) id accessibilityDisclosedByRow;
@property (retain) id accessibilityDisclosedRows;
@property (assign) NSInteger accessibilityDisclosureLevel;
@property (copy) NSArray *accessibilityMarkerUIElements;
@property (retain) id accessibilityMarkerValues;
@property (retain) id accessibilityMarkerGroupUIElement;
@property (assign) NSAccessibilityUnits accessibilityUnits;
@property (copy) NSString *accessibilityUnitDescription;
@property (assign) NSAccessibilityRulerMarkerType accessibilityRulerMarkerType;
@property (copy) NSString *accessibilityMarkerTypeDescription;
@property (retain) id accessibilityHorizontalScrollBar;
@property (retain) id accessibilityVerticalScrollBar;
@property (copy) NSArray *accessibilityAllowedValues;
@property (copy) NSArray *accessibilityLabelUIElements;
@property (assign) float accessibilityLabelValue;
@property (copy) NSArray *accessibilitySplitters;
@property (retain) id accessibilityDecrementButton;
@property (retain) id accessibilityIncrementButton;
@property (copy) NSArray *accessibilityTabs;
@property (retain) id accessibilityHeader;
@property (assign) NSInteger accessibilityColumnCount;
@property (assign) NSInteger accessibilityRowCount;
@property (assign) NSInteger accessibilityIndex;
@property (copy) NSArray *accessibilityColumns;
@property (copy) NSArray *accessibilityRows;
@property (copy) NSArray *accessibilityVisibleRows;
@property (copy) NSArray *accessibilitySelectedRows;
@property (copy) NSArray *accessibilityVisibleColumns;
@property (copy) NSArray *accessibilitySelectedColumns;
@property (assign) NSAccessibilitySortDirection accessibilitySortDirection;
@property (copy) NSArray *accessibilityRowHeaderUIElements;
@property (copy) NSArray *accessibilitySelectedCells;
@property (copy) NSArray *accessibilityVisibleCells;
@property (copy) NSArray *accessibilityColumnHeaderUIElements;
@property (assign) NSRange accessibilityRowIndexRange;
@property (assign) NSRange accessibilityColumnIndexRange;
@property (assign) NSInteger accessibilityInsertionPointLineNumber;
@property (copy) NSArray *accessibilitySharedTextUIElements;
@property (assign) NSRange accessibilitySharedCharacterRange;
@property (assign) NSRange accessibilityVisibleCharacterRange;
@property (assign) NSInteger accessibilityNumberOfCharacters;
@property (copy) NSString *accessibilitySelectedText;
@property (assign) NSRange accessibilitySelectedTextRange;
@property (copy) NSArray *accessibilitySelectedTextRanges;
@property (retain) id accessibilityToolbarButton;
@property (assign, getter=isAccessibilityModal) BOOL accessibilityModal;
@property (retain) id accessibilityProxy;
@property (assign, getter=isAccessibilityMain) BOOL accessibilityMain;
@property (retain) id accessibilityFullScreenButton;
@property (retain) id accessibilityGrowArea;
@property (copy) NSString *accessibilityDocument;
@property (retain) id accessibilityDefaultButton;
@property (retain) id accessibilityCloseButton;
@property (retain) id accessibilityZoomButton;
@property (retain) id accessibilityMinimizeButton;
@property (assign, getter=isAccessibilityMinimized) BOOL accessibilityMinimized;

/* Actions.  Each returns whether it was performed. */
- (BOOL) accessibilityPerformCancel;
- (BOOL) accessibilityPerformConfirm;
- (BOOL) accessibilityPerformDecrement;
- (BOOL) accessibilityPerformDelete;
- (BOOL) accessibilityPerformIncrement;
- (BOOL) accessibilityPerformPick;
- (BOOL) accessibilityPerformPress;
- (BOOL) accessibilityPerformRaise;
- (BOOL) accessibilityPerformShowAlternateUI;
- (BOOL) accessibilityPerformShowDefaultUI;
- (BOOL) accessibilityPerformShowMenu;
- (BOOL) isAccessibilitySelectorAllowed: (SEL)selector;

/* Parameterized attributes. */
- (id) accessibilityCellForColumn: (NSInteger)column row: (NSInteger)row;
- (NSInteger) accessibilityLineForIndex: (NSInteger)index;
- (NSRange) accessibilityRangeForLine: (NSInteger)line;
- (NSString *) accessibilityStringForRange: (NSRange)range;
- (NSRange) accessibilityRangeForPosition: (NSPoint)point;
- (NSRange) accessibilityRangeForIndex: (NSInteger)index;
- (NSRect) accessibilityFrameForRange: (NSRange)range;
- (NSData *) accessibilityRTFForRange: (NSRange)range;
- (NSRange) accessibilityStyleRangeForIndex: (NSInteger)index;
- (NSAttributedString *) accessibilityAttributedStringForRange: (NSRange)range;
- (NSPoint) accessibilityLayoutPointForScreenPoint: (NSPoint)point;
- (NSSize) accessibilityLayoutSizeForScreenSize: (NSSize)size;
- (NSPoint) accessibilityScreenPointForLayoutPoint: (NSPoint)point;
- (NSSize) accessibilityScreenSizeForLayoutSize: (NSSize)size;
@end

#if	defined(__cplusplus)
}
#endif

#endif	/* GS_API_MACOSX */

#endif	/* _NSAccessibilityProtocols_h_GNUSTEP_GUI_INCLUDE */

